import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/ai/action_registry.dart';
import 'package:habit_game/ai/actions.dart';
import 'package:habit_game/ai/anthropic_client.dart';
import 'package:habit_game/ai/ai_settings.dart';
import 'package:habit_game/ai/chat_controller.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// A scripted client: each entry is one assistant turn, emitted as events.
class FakeClient extends AnthropicClient {
  final List<List<AssistantBlock>> turns;
  final List<List<Map<String, dynamic>>> receivedMessages = [];
  int calls = 0;
  bool failNext;

  FakeClient(this.turns, {this.failNext = false}) : super('fake');

  @override
  Stream<ChatStreamEvent> streamTurn({
    required String model,
    required String system,
    required List<Map<String, dynamic>> messages,
    required List<Map<String, dynamic>> tools,
    int maxTokens = 2048,
  }) async* {
    // Snapshot: the controller mutates the same list between iterations.
    receivedMessages.add(List.of(messages));
    if (failNext) {
      failNext = false;
      yield StreamFailure('bad key', statusCode: 401);
      return;
    }
    final blocks = turns[calls++];
    for (final b in blocks) {
      if (!b.isToolUse) yield TextDelta(b.text ?? '');
    }
    final hasTool = blocks.any((b) => b.isToolUse);
    yield TurnComplete(blocks, hasTool ? 'tool_use' : 'end_turn');
  }
}

void main() {
  final fixedNow = DateTime(2027, 1, 1, 12);
  late ActionRegistry registry;
  late AiSettings settings;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    settings = AiSettings.inMemory();
    await settings.setAnthropicKey('test-key');
    registry = ActionRegistry(
      buildActions(),
      ActionContext(sideEffects: false, clock: () => fixedNow),
    );
  });

  tearDown(() async {
    await DatabaseService.resetForTesting();
  });

  ChatController controller(FakeClient client) => ChatController(
    registry: registry,
    settings: settings,
    clientFactory: (_) => client,
  );

  test('full loop: user text → tool execution → card → final answer', () async {
    final client = FakeClient([
      [AssistantBlock.toolUse('t1', 'add_habit', {'name': 'Gym'})],
      [
        AssistantBlock.toolUse('t2', 'set_habit_completion', {
          'habit': 'Gym',
          'completed': true,
        }),
      ],
      [AssistantBlock.text('Done — Gym logged for today.')],
    ]);
    final c = controller(client);
    await c.send('I went to the gym', isArabic: false);

    expect(c.messages.length, 2);
    final assistant = c.messages.last;
    expect(assistant.text, 'Done — Gym logged for today.');
    expect(assistant.executions.length, 2);
    expect(assistant.executions[0].tool, 'add_habit');
    expect(assistant.executions[0].cardType, 'habit');
    expect(assistant.executions[1].result?['completed'], true);
    expect(client.calls, 3);

    // The habit really exists in the database.
    final habits = await registry.call('list_habits', {});
    final names = (habits['habits'] as List).map((h) => h['name']);
    expect(names, contains('Gym'));

    // History persisted.
    final stored = await settings.getChatHistory();
    expect(stored.length, 2);
    expect(stored.last['executions'].length, 2);
  });

  test('tool errors are recorded on cards and fed back', () async {
    final client = FakeClient([
      [AssistantBlock.toolUse('t1', 'add_water', {'amount_ml': 99999})],
      [AssistantBlock.text('That amount is too large.')],
    ]);
    final c = controller(client);
    await c.send('drink lots', isArabic: false);

    final assistant = c.messages.last;
    expect(assistant.executions.single.isError, true);
    expect(assistant.executions.single.errorCode, 'VALIDATION_ERROR');
    expect(assistant.text, 'That amount is too large.');

    // The error payload went back on the wire as a tool_result.
    final secondCallMessages = client.receivedMessages[1];
    final lastUser = secondCallMessages.last;
    expect(lastUser['role'], 'user');
    final blocks = lastUser['content'] as List;
    expect(blocks.first['type'], 'tool_result');
    expect(blocks.first['is_error'], true);
  });

  test('missing API key short-circuits', () async {
    final noKeySettings = AiSettings.inMemory();
    final client = FakeClient([]);
    final c = ChatController(
      registry: registry,
      settings: noKeySettings,
      clientFactory: (_) => client,
    );
    await c.send('hello', isArabic: false);
    expect(c.lastError, 'no_api_key');
    expect(c.messages.isEmpty, true);
    expect(client.calls, 0);
  });

  test('stream failure drops the empty assistant message', () async {
    final client = FakeClient([], failNext: true);
    final c = controller(client);
    await c.send('hello', isArabic: false);
    expect(c.lastError, 'bad key');
    expect(c.messages.length, 1); // only the user message remains
    expect(c.running, false);
  });

  test('streaming text accumulates then clears', () async {
    final client = FakeClient([
      [AssistantBlock.text('All logged.')],
    ]);
    final c = controller(client);
    final seen = <String>[];
    c.onChanged = () => seen.add(c.streamingText);
    await c.send('note', isArabic: false);
    expect(seen, contains('All logged.'));
    expect(c.streamingText, '');
    expect(c.messages.last.text, 'All logged.');
  });

  test('loop cap protects the key', () async {
    final client = FakeClient([
      for (var i = 0; i < 20; i++)
        [AssistantBlock.toolUse('t$i', 'list_habits', {})],
    ]);
    final c = controller(client);
    await c.send('loop forever', isArabic: false);
    expect(client.calls, ChatController.maxIterations);
    expect(c.running, false);
  });
}
