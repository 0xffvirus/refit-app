import '../providers/habit_provider.dart';
import '../providers/fitness_provider.dart';
import '../providers/water_provider.dart';
import 'action_registry.dart';
import 'actions.dart';
import 'ai_settings.dart';
import 'chat_controller.dart';
import 'mcp_server.dart';

/// Wires the app's live providers into the shared action registry and owns
/// the chat controller and MCP server lifecycle. The registry and chat exist
/// from the start (screens may build before the first frame); [attach] fills
/// in the live providers afterwards. Both agent front-ends (MCP + in-app
/// chat) share the one registry, so their behavior can never drift.
class AiRuntime {
  AiRuntime._() {
    final context = ActionContext(sideEffects: true);
    registry = ActionRegistry(buildActions(), context);
    chat = ChatController(registry: registry);
    McpServerService.instance.attachRegistry(registry);
  }
  static final AiRuntime instance = AiRuntime._();

  late final ActionRegistry registry;
  late final ChatController chat;
  bool _attached = false;

  void attach({
    required HabitProvider habitProvider,
    required FitnessProvider fitnessProvider,
    required WaterProvider waterProvider,
  }) {
    if (_attached) return;
    registry.context
      ..habitProvider = habitProvider
      ..fitnessProvider = fitnessProvider
      ..waterProvider = waterProvider;
    _attached = true;
  }

  /// Starts the embedded MCP server if the user enabled it in settings.
  Future<void> startMcpIfEnabled() async {
    final settings = AiSettings.instance;
    if (await settings.getMcpEnabled()) {
      await McpServerService.instance.start();
    }
  }
}
