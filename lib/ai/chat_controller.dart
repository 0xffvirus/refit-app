import 'dart:convert';

import 'action_registry.dart';
import 'anthropic_client.dart';
import 'ai_settings.dart';

/// One executed tool call, shown in the chat as a card.
class ToolExecution {
  final String tool;
  final Map<String, dynamic> args;
  Map<String, dynamic>? result;
  String? errorCode;
  String? errorMessage;
  final String cardType;

  ToolExecution({
    required this.tool,
    required this.args,
    required this.cardType,
    this.result,
    this.errorCode,
    this.errorMessage,
  });

  bool get isError => errorCode != null;

  Map<String, dynamic> toJson() => {
    'tool': tool,
    'args': args,
    'card_type': cardType,
    if (result != null) 'result': result,
    if (errorCode != null) 'error_code': errorCode,
    if (errorMessage != null) 'error_message': errorMessage,
  };

  factory ToolExecution.fromJson(Map<String, dynamic> json) => ToolExecution(
    tool: json['tool'] as String,
    args: (json['args'] as Map?)?.cast<String, dynamic>() ?? {},
    cardType: json['card_type'] as String? ?? 'generic',
    result: (json['result'] as Map?)?.cast<String, dynamic>(),
    errorCode: json['error_code'] as String?,
    errorMessage: json['error_message'] as String?,
  );
}

/// A chat message. Assistant messages may carry executed-tool cards.
class ChatMessage {
  final String role; // 'user' | 'assistant'
  String text;
  final List<ToolExecution> executions;

  ChatMessage({
    required this.role,
    required this.text,
    List<ToolExecution>? executions,
  }) : executions = executions ?? [];

  bool get isUser => role == 'user';

  Map<String, dynamic> toJson() => {
    'role': role,
    'text': text,
    'executions': [for (final e in executions) e.toJson()],
  };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    role: json['role'] as String,
    text: json['text'] as String? ?? '',
    executions: [
      for (final e in (json['executions'] as List? ?? const []))
        ToolExecution.fromJson((e as Map).cast<String, dynamic>()),
    ],
  );
}

/// Drives a conversation: streams the model, executes the tool calls it asks
/// for against the app's action registry, feeds results back, and repeats
/// until the model answers. Hard-capped so a looping model can't burn the
/// user's key.
class ChatController {
  final ActionRegistry registry;
  final AiSettings settings;
  final AnthropicClient Function(String apiKey) clientFactory;

  final List<ChatMessage> messages = [];

  /// Live stream state the UI listens to.
  String streamingText = '';
  bool running = false;
  String? lastError;

  /// Number of model round-trips allowed per user message.
  static const maxIterations = 8;

  void Function()? onChanged;

  ChatController({
    required this.registry,
    AiSettings? settings,
    AnthropicClient Function(String apiKey)? clientFactory,
  }) : settings = settings ?? AiSettings.instance,
       clientFactory = clientFactory ?? ((key) => AnthropicClient(key));

  Future<void> restoreHistory() async {
    final stored = await settings.getChatHistory();
    messages.addAll(stored.map(ChatMessage.fromJson));
  }

  Future<void> clear() async {
    messages.clear();
    await settings.clearChatHistory();
    onChanged?.call();
  }

  String _systemPrompt(bool isArabic, DateTime now) {
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return '''
You are Refit's built-in assistant. Refit is an offline habit, fitness and water tracker. Today is $today.

You control the app through tools — the same tools external agents use. Rules:
- Act, don't ask. When the user says they did something, log it immediately with the right tool(s).
- One message can need several tools (e.g. "gym done, 500ml water, 82.5kg" → set_habit_completion + add_water + log_weight). Call them all.
- Habits are referenced by name. If you're unsure which habit or what exists, call list_habits or get_today_overview first.
- Dates are YYYY-MM-DD and default to today. A fitness week auto-creates when you log nutrition/weight/steps for a day no week covers.
- Never invent data. If something wasn't said or can't be read, don't claim it.
- Keep replies short: confirm what was logged in one or two lines. Numbers and names, no essays.
- Reply in the user's language${isArabic ? ' — the app is currently Arabic, so answer in Arabic unless the user writes English' : ' — the app is currently English, so answer in English unless the user writes Arabic'}.
- When a tool errors, say what went wrong plainly and fix it if you can.''';
  }

  /// Sends [text] and runs the agentic loop to completion. [isArabic] steers
  /// the reply language. Streaming chunks arrive via [onChanged] after
  /// updating [streamingText].
  Future<void> send(String text, {required bool isArabic}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || running) return;

    final key = await settings.getAnthropicKey();
    if (key == null || key.isEmpty) {
      lastError = 'no_api_key';
      onChanged?.call();
      return;
    }

    running = true;
    lastError = null;
    streamingText = '';
    messages.add(ChatMessage(role: 'user', text: trimmed));
    final assistant = ChatMessage(role: 'assistant', text: '');
    messages.add(assistant);
    onChanged?.call();

    final client = clientFactory(key);
    final model = await settings.getModel();
    final tools = AnthropicClient.anthropicTools(registry.mcpTools());

    // Anthropic wire history: user text and assistant block sequences,
    // tool results as user messages.
    final wire = <Map<String, dynamic>>[];
    for (final m in messages.sublist(0, messages.length - 1)) {
      if (m.isUser) {
        wire.add({'role': 'user', 'content': m.text});
      } else {
        wire.add(_assistantWireMessage(m));
      }
    }

    try {
      var iterations = 0;
      while (iterations < maxIterations) {
        iterations++;
        final blocks = <AssistantBlock>[];
        var stopReason = 'end_turn';
        streamingText = '';

        await for (final event in client.streamTurn(
          model: model,
          system: _systemPrompt(isArabic, registry.context.clock()),
          messages: wire,
          tools: tools,
        )) {
          switch (event) {
            case TextDelta():
              streamingText += event.text;
              onChanged?.call();
            case TurnComplete():
              blocks.addAll(event.blocks);
              stopReason = event.stopReason;
            case StreamFailure():
              throw _ChatFailure(event.message, statusCode: event.statusCode);
          }
        }

        final turnText = blocks
            .where((b) => !b.isToolUse)
            .map((b) => b.text ?? '')
            .join();
        final toolUses = blocks.where((b) => b.isToolUse).toList();

        // Record this assistant turn on the wire.
        wire.add({
          'role': 'assistant',
          'content': [
            for (final b in blocks)
              if (b.isToolUse)
                {
                  'type': 'tool_use',
                  'id': b.toolId,
                  'name': b.toolName,
                  'input': b.toolInput ?? {},
                }
              else
                {'type': 'text', 'text': b.text ?? ''},
          ],
        });

        if (stopReason != 'tool_use' || toolUses.isEmpty) {
          assistant.text = turnText;
          streamingText = '';
          break;
        }

        // Execute every requested tool and feed results back.
        final results = <Map<String, dynamic>>[];
        for (final use in toolUses) {
          final action = registry.find(use.toolName ?? '');
          final execution = ToolExecution(
            tool: use.toolName ?? '',
            args: use.toolInput ?? {},
            cardType: action?.cardType ?? 'generic',
          );
          Map<String, dynamic> payload;
          try {
            final result = await registry.call(
              use.toolName ?? '',
              use.toolInput ?? {},
            );
            execution.result = result;
            payload = result;
          } on ActionException catch (e) {
            execution.errorCode = e.code;
            execution.errorMessage = e.message;
            payload = e.toJson();
          }
          assistant.executions.add(execution);
          results.add({
            'type': 'tool_result',
            'tool_use_id': use.toolId,
            'content': jsonEncode(payload),
            if (execution.isError) 'is_error': true,
          });
          onChanged?.call();
        }
        wire.add({'role': 'user', 'content': results});
      }

      if (iterations >= maxIterations && assistant.text.isEmpty) {
        assistant.text = streamingText;
      }
    } on _ChatFailure catch (e) {
      lastError = e.message;
      if (assistant.text.isEmpty && assistant.executions.isEmpty) {
        messages.remove(assistant);
      }
    } catch (e) {
      lastError = e.toString();
      if (assistant.text.isEmpty && assistant.executions.isEmpty) {
        messages.remove(assistant);
      }
    } finally {
      running = false;
      streamingText = '';
      await settings.saveChatHistory([
        for (final m in messages) m.toJson(),
      ]);
      onChanged?.call();
    }
  }

  /// Rebuilds an assistant turn from persisted messages for the wire:
  /// text plus synthetic tool-use/result pairs can't round-trip through our
  /// storage, so prior turns become plain text with a compact log of what
  /// was executed.
  Map<String, dynamic> _assistantWireMessage(ChatMessage m) {
    final parts = <String>[m.text];
    for (final e in m.executions) {
      parts.add(
        e.isError
            ? '[${e.tool} failed: ${e.errorMessage}]'
            : '[${e.tool} → ${jsonEncode(e.result)}]',
      );
    }
    return {'role': 'assistant', 'content': parts.join('\n')};
  }
}

class _ChatFailure implements Exception {
  final String message;
  final int? statusCode;
  _ChatFailure(this.message, {this.statusCode});
}
