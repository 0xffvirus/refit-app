import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// One content block of an assistant message: either text or a tool call.
class AssistantBlock {
  final String? text;
  final String? toolId;
  final String? toolName;
  final Map<String, dynamic>? toolInput;

  AssistantBlock.text(this.text)
    : toolId = null,
      toolName = null,
      toolInput = null;
  AssistantBlock.toolUse(this.toolId, this.toolName, this.toolInput)
    : text = null;

  bool get isToolUse => toolId != null;
}

/// Events emitted while a reply streams in.
sealed class ChatStreamEvent {}

class TextDelta extends ChatStreamEvent {
  final String text;
  TextDelta(this.text);
}

/// The assistant finished — the assembled blocks plus why it stopped
/// (`end_turn` or `tool_use`).
class TurnComplete extends ChatStreamEvent {
  final List<AssistantBlock> blocks;
  final String stopReason;
  TurnComplete(this.blocks, this.stopReason);
}

class StreamFailure extends ChatStreamEvent {
  final String message;
  final int? statusCode;
  StreamFailure(this.message, {this.statusCode});
}

/// Minimal streaming client for the Anthropic Messages API with tool use.
/// Direct device→api.anthropic.com (BYOK); a future server proxy only needs
/// to reimplement this one class.
class AnthropicClient {
  final String apiKey;
  final http.Client _http;
  final String baseUrl;

  AnthropicClient(this.apiKey, {http.Client? httpClient, String? baseUrl})
    : _http = httpClient ?? http.Client(),
      baseUrl = baseUrl ?? 'https://api.anthropic.com';

  /// Converts our tool surface into Anthropic tool definitions.
  static List<Map<String, dynamic>> anthropicTools(
    List<Map<String, dynamic>> mcpTools,
  ) {
    return [
      for (final t in mcpTools)
        {
          'name': t['name'],
          'description': t['description'],
          'input_schema': t['inputSchema'],
        },
    ];
  }

  /// Streams one assistant turn. [messages] uses Anthropic's wire format:
  /// `{role, content}` where content is a string or a list of blocks.
  Stream<ChatStreamEvent> streamTurn({
    required String model,
    required String system,
    required List<Map<String, dynamic>> messages,
    required List<Map<String, dynamic>> tools,
    int maxTokens = 2048,
  }) async* {
    final request = http.Request('POST', Uri.parse('$baseUrl/v1/messages'));
    request.headers.addAll({
      'content-type': 'application/json',
      'x-api-key': apiKey,
      'anthropic-version': '2023-06-01',
    });
    request.body = jsonEncode({
      'model': model,
      'max_tokens': maxTokens,
      'stream': true,
      'system': system,
      'messages': messages,
      if (tools.isNotEmpty) 'tools': tools,
    });

    final http.StreamedResponse response;
    try {
      response = await _http.send(request);
    } catch (e) {
      yield StreamFailure('Network error: $e');
      return;
    }

    if (response.statusCode != 200) {
      final body = await response.stream.bytesToString();
      String detail = body;
      try {
        final decoded = jsonDecode(body) as Map<String, dynamic>;
        detail = (decoded['error'] as Map?)?['message'] as String? ?? body;
      } catch (_) {}
      yield StreamFailure(detail, statusCode: response.statusCode);
      return;
    }

    // SSE parse: lines "event: x" and "data: {json}" (possibly chunked).
    final blocks = <AssistantBlock>[];
    var stopReason = 'end_turn';

    // Per open content block assembly state.
    var currentType = '';
    var textBuffer = StringBuffer();
    var jsonBuffer = StringBuffer();
    var blockId = '';
    var blockName = '';

    void closeBlock() {
      if (currentType == 'text') {
        final text = textBuffer.toString();
        if (text.isNotEmpty) blocks.add(AssistantBlock.text(text));
      } else if (currentType == 'tool_use') {
        Map<String, dynamic> input = {};
        final raw = jsonBuffer.toString();
        if (raw.isNotEmpty) {
          try {
            final decoded = jsonDecode(raw);
            if (decoded is Map<String, dynamic>) input = decoded;
          } catch (_) {}
        }
        blocks.add(AssistantBlock.toolUse(blockId, blockName, input));
      }
      currentType = '';
      textBuffer = StringBuffer();
      jsonBuffer = StringBuffer();
    }

    await for (final event in _sseEvents(response.stream)) {
      final type = event['type'] as String?;
      switch (type) {
        case 'content_block_start':
          closeBlock();
          final block = event['content_block'] as Map<String, dynamic>? ?? {};
          currentType = block['type'] as String? ?? '';
          if (currentType == 'tool_use') {
            blockId = block['id'] as String? ?? '';
            blockName = block['name'] as String? ?? '';
          }
        case 'content_block_delta':
          final delta = event['delta'] as Map<String, dynamic>? ?? {};
          if (delta['type'] == 'text_delta') {
            final text = delta['text'] as String? ?? '';
            textBuffer.write(text);
            if (text.isNotEmpty) yield TextDelta(text);
          } else if (delta['type'] == 'input_json_delta') {
            jsonBuffer.write(delta['partial_json'] as String? ?? '');
          }
        case 'content_block_stop':
          closeBlock();
        case 'message_delta':
          final delta = event['delta'] as Map<String, dynamic>? ?? {};
          stopReason = delta['stop_reason'] as String? ?? stopReason;
        case 'message_stop':
          break;
        case 'error':
          final error = event['error'] as Map<String, dynamic>? ?? {};
          yield StreamFailure(error['message'] as String? ?? 'stream error');
          return;
      }
    }
    closeBlock();
    yield TurnComplete(blocks, stopReason);
  }

  /// Yields decoded SSE `data:` payloads as JSON maps.
  Stream<Map<String, dynamic>> _sseEvents(Stream<List<int>> byteStream) async* {
    final lines = utf8.decoder.bind(byteStream).transform(const LineSplitter());
    final dataLines = <String>[];
    await for (final line in lines) {
      if (line.isEmpty) {
        if (dataLines.isNotEmpty) {
          final data = dataLines.join('\n');
          dataLines.clear();
          if (data == '[DONE]') continue;
          try {
            final decoded = jsonDecode(data);
            if (decoded is Map<String, dynamic>) yield decoded;
          } catch (_) {}
        }
        continue;
      }
      if (line.startsWith('data:')) {
        dataLines.add(line.substring(5).trimLeft());
      }
    }
    if (dataLines.isNotEmpty) {
      try {
        final decoded = jsonDecode(dataLines.join('\n'));
        if (decoded is Map<String, dynamic>) yield decoded;
      } catch (_) {}
    }
  }
}
