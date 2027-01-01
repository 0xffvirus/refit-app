import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/ai/anthropic_client.dart';
import 'package:http/http.dart' as http;

class _FakeHttp extends http.BaseClient {
  final int statusCode;
  final String body;
  http.BaseRequest? lastRequest;

  _FakeHttp(this.statusCode, this.body);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    lastRequest = request;
    // Emit the body in small chunks to exercise reassembly.
    final bytes = utf8.encode(body);
    final chunks = <List<int>>[];
    for (var i = 0; i < bytes.length; i += 17) {
      chunks.add(bytes.sublist(i, i + 17 > bytes.length ? null : i + 17));
    }
    return http.StreamedResponse(
      Stream.fromIterable(chunks),
      statusCode,
      request: request,
    );
  }
}

String sse(List<Map<String, dynamic>> events) =>
    events.map((e) => 'data: ${jsonEncode(e)}\n\n').join();

void main() {
  group('AnthropicClient SSE', () {
    test('assembles a text reply and reports end_turn', () async {
      final client = AnthropicClient(
        'k',
        httpClient: _FakeHttp(
          200,
          sse([
            {
              'type': 'content_block_start',
              'index': 0,
              'content_block': {'type': 'text', 'text': ''},
            },
            {
              'type': 'content_block_delta',
              'index': 0,
              'delta': {'type': 'text_delta', 'text': 'Logged '},
            },
            {
              'type': 'content_block_delta',
              'index': 0,
              'delta': {'type': 'text_delta', 'text': 'everything.'},
            },
            {'type': 'content_block_stop', 'index': 0},
            {
              'type': 'message_delta',
              'delta': {'stop_reason': 'end_turn'},
            },
            {'type': 'message_stop'},
          ]),
        ),
      );

      final events = await client
          .streamTurn(model: 'm', system: 's', messages: const [], tools: const [])
          .toList();

      final deltas = events.whereType<TextDelta>().map((d) => d.text).join();
      expect(deltas, 'Logged everything.');
      final done = events.whereType<TurnComplete>().single;
      expect(done.stopReason, 'end_turn');
      expect(done.blocks.single.text, 'Logged everything.');
      expect(done.blocks.single.isToolUse, false);
    });

    test('assembles tool use from chunked partial JSON', () async {
      final client = AnthropicClient(
        'k',
        httpClient: _FakeHttp(
          200,
          sse([
            {
              'type': 'content_block_start',
              'index': 0,
              'content_block': {
                'type': 'tool_use',
                'id': 'toolu_1',
                'name': 'add_water',
              },
            },
            {
              'type': 'content_block_delta',
              'index': 0,
              'delta': {'type': 'input_json_delta', 'partial_json': '{"amount'},
            },
            {
              'type': 'content_block_delta',
              'index': 0,
              'delta': {'type': 'input_json_delta', 'partial_json': '_ml": 500}'},
            },
            {'type': 'content_block_stop', 'index': 0},
            {
              'type': 'message_delta',
              'delta': {'stop_reason': 'tool_use'},
            },
            {'type': 'message_stop'},
          ]),
        ),
      );

      final events = await client
          .streamTurn(model: 'm', system: 's', messages: const [], tools: const [])
          .toList();

      final done = events.whereType<TurnComplete>().single;
      expect(done.stopReason, 'tool_use');
      final block = done.blocks.single;
      expect(block.isToolUse, true);
      expect(block.toolId, 'toolu_1');
      expect(block.toolName, 'add_water');
      expect(block.toolInput, {'amount_ml': 500});
    });

    test('non-200 surfaces the API error message', () async {
      final client = AnthropicClient(
        'k',
        httpClient: _FakeHttp(
          401,
          jsonEncode({
            'type': 'error',
            'error': {'type': 'authentication_error', 'message': 'invalid x-api-key'},
          }),
        ),
      );
      final events = await client
          .streamTurn(model: 'm', system: 's', messages: const [], tools: const [])
          .toList();
      final failure = events.whereType<StreamFailure>().single;
      expect(failure.message, 'invalid x-api-key');
      expect(failure.statusCode, 401);
    });

    test('mid-stream error event terminates the turn', () async {
      final client = AnthropicClient(
        'k',
        httpClient: _FakeHttp(
          200,
          sse([
            {
              'type': 'error',
              'error': {'type': 'overloaded_error', 'message': 'Overloaded'},
            },
          ]),
        ),
      );
      final events = await client
          .streamTurn(model: 'm', system: 's', messages: const [], tools: const [])
          .toList();
      final failure = events.whereType<StreamFailure>().single;
      expect(failure.message, 'Overloaded');
      expect(events.whereType<TurnComplete>(), isEmpty);
    });

    test('sends key, version and tool definitions on the wire', () async {
      final fake = _FakeHttp(200, sse([{'type': 'message_stop'}]));
      final client = AnthropicClient('secret-key', httpClient: fake);
      await client
          .streamTurn(
            model: 'claude-sonnet-4-5',
            system: 's',
            messages: const [
              {'role': 'user', 'content': 'hi'},
            ],
            tools: AnthropicClient.anthropicTools([
              {
                'name': 'add_water',
                'description': 'd',
                'inputSchema': {'type': 'object'},
              },
            ]),
          )
          .toList();

      final request = fake.lastRequest!;
      expect(request.headers['x-api-key'], 'secret-key');
      expect(request.headers['anthropic-version'], '2023-06-01');
      final sent = jsonDecode((request as http.Request).body);
      expect(sent['stream'], true);
      expect(sent['tools'].single['input_schema'], {'type': 'object'});
      expect(sent['tools'].single.containsKey('inputSchema'), false);
    });
  });
}
