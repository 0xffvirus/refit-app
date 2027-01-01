import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'action_registry.dart';

/// MCP protocol versions this server speaks; the client's requested version
/// is echoed when supported, otherwise we answer with the newest we know.
const supportedProtocolVersions = ['2025-06-18', '2025-03-26', '2024-11-05'];
const serverProtocolVersion = '2025-06-18';

/// An MCP server embedded in the app, exposed over streamable HTTP so agents
/// like Claude Code or Codex can drive the app: `POST /mcp` carrying JSON-RPC
/// 2.0 messages, answered as plain `application/json`.
///
/// Every request needs `Authorization: Bearer <token>`; the token is generated
/// when the user enables the server and shown once in Settings. Off by default.
class McpServerService {
  McpServerService._();
  static final McpServerService instance = McpServerService._();

  HttpServer? _server;
  ActionRegistry? _registry;

  String? _token;
  int? _port;

  bool get isRunning => _server != null;
  int? get port => _port;
  String? get token => _token;

  /// The actions the server exposes. Attached once the app's providers exist.
  void attachRegistry(ActionRegistry registry) {
    _registry = registry;
  }

  /// Generates a fresh pairing token. Called when the user enables the
  /// server; regenerating invalidates previously paired agents.
  String regenerateToken() {
    final rnd = Random.secure();
    _token = List.generate(
      32,
      (_) => rnd.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return _token!;
  }

  void adoptToken(String token) {
    _token = token;
  }

  /// Binds on [preferredPort] (or the next free one, up to 10 tries).
  /// Pass port 0 in tests for an ephemeral port.
  Future<void> start({int preferredPort = 8787}) async {
    if (_server != null) return;
    Object? lastError;
    for (var i = 0; i < 10; i++) {
      final candidate = preferredPort == 0 ? 0 : preferredPort + i;
      try {
        final server = await HttpServer.bind(
          InternetAddress.anyIPv4,
          candidate,
        );
        _server = server;
        _port = server.port;
        unawaited(_serve(server));
        return;
      } catch (e) {
        lastError = e;
      }
    }
    throw ActionException(
      'INTERNAL',
      'Could not bind the MCP server: $lastError',
    );
  }

  Future<void> stop() async {
    final server = _server;
    _server = null;
    _port = null;
    if (server != null) await server.close(force: true);
  }

  Future<void> _serve(HttpServer server) async {
    try {
      await for (final request in server) {
        unawaited(_handle(request));
      }
    } catch (_) {
      // Server closed mid-iteration.
    }
  }

  Future<void> _handle(HttpRequest request) async {
    try {
      await _route(request);
    } catch (_) {
      if (request.response.headers.contentType == null) {
        request.response.statusCode = HttpStatus.internalServerError;
      }
      await request.response.close();
    }
  }

  Future<void> _route(HttpRequest request) async {
    final response = request.response;

    if (request.uri.path != '/mcp') {
      response.statusCode = HttpStatus.notFound;
      await response.close();
      return;
    }
    if (request.method == 'GET') {
      // SSE streaming endpoint is optional in streamable HTTP; we don't stream.
      response.statusCode = HttpStatus.methodNotAllowed;
      await response.close();
      return;
    }
    if (request.method != 'POST') {
      response.statusCode = HttpStatus.methodNotAllowed;
      await response.close();
      return;
    }

    final auth = request.headers.value('authorization');
    if (_token == null || auth != 'Bearer $_token') {
      response.statusCode = HttpStatus.unauthorized;
      response.headers.contentType = ContentType.json;
      response.write(jsonEncode({'error': 'missing or invalid bearer token'}));
      await response.close();
      return;
    }

    final body = await utf8.decoder.bind(request).join();
    Object? payload;
    try {
      payload = jsonDecode(body);
    } catch (_) {
      await _respondRpc(
        response,
        _rpcError(null, -32700, 'Parse error'),
      );
      return;
    }

    // Notifications (no id) get a bare 202, whether single or batched.
    final messages = payload is List ? payload : [payload];
    final isNotificationOnly = messages.every(
      (m) => m is Map<String, dynamic> && !m.containsKey('id'),
    );
    if (isNotificationOnly) {
      response.statusCode = HttpStatus.accepted;
      await response.close();
      return;
    }

    if (payload is List) {
      final results = [
        for (final m in messages)
          if (m is Map<String, dynamic>) await _dispatch(m),
      ];
      await _respondRpc(response, results);
    } else if (payload is Map<String, dynamic>) {
      await _respondRpc(response, await _dispatch(payload));
    } else {
      await _respondRpc(response, _rpcError(null, -32600, 'Invalid request'));
    }
  }

  Future<void> _respondRpc(HttpResponse response, Object payload) async {
    response.statusCode = HttpStatus.ok;
    response.headers.contentType = ContentType.json;
    response.write(jsonEncode(payload));
    await response.close();
  }

  Map<String, dynamic> _rpcError(Object? id, int code, String message) => {
    'jsonrpc': '2.0',
    'id': id,
    'error': {'code': code, 'message': message},
  };

  Map<String, dynamic> _rpcResult(Object? id, Object result) => {
    'jsonrpc': '2.0',
    'id': id,
    'result': result,
  };

  Future<Map<String, dynamic>> _dispatch(Map<String, dynamic> message) async {
    final id = message['id'];
    final method = message['method'] as String?;
    final params = message['params'];

    switch (method) {
      case 'initialize':
        final requested = params is Map<String, dynamic>
            ? params['protocolVersion'] as String?
            : null;
        return _rpcResult(id, {
          'protocolVersion': supportedProtocolVersions.contains(requested)
              ? requested
              : serverProtocolVersion,
          'capabilities': {
            'tools': {'listChanged': false},
          },
          'serverInfo': {'name': 'Refit', 'version': '1.0.0'},
          'instructions':
              'Full control of the user\'s habit, fitness, water and profile '
              'data. Dates are YYYY-MM-DD, defaulting to today. Habits are '
              'addressable by name. Prefer set_habit_completion (explicit) '
              'over blind toggling. Writes are immediate and visible in the app.',
        });
      case 'ping':
        return _rpcResult(id, {});
      case 'tools/list':
        return _rpcResult(id, {'tools': _registry?.mcpTools() ?? []});
      case 'resources/list':
        return _rpcResult(id, {'resources': []});
      case 'prompts/list':
        return _rpcResult(id, {'prompts': []});
      case 'tools/call':
        return _rpcResult(id, await _callTool(params));
      default:
        return _rpcError(id, -32601, 'Method not found: $method');
    }
  }

  Future<Map<String, dynamic>> _callTool(Object? params) async {
    if (params is! Map<String, dynamic>) {
      return _toolError('VALIDATION_ERROR', 'tools/call params must be an object');
    }
    final name = params['name'] as String?;
    final arguments = params['arguments'];
    if (name == null) {
      return _toolError('VALIDATION_ERROR', 'tools/call requires "name"');
    }
    final registry = _registry;
    if (registry == null) {
      return _toolError('INTERNAL', 'Server not attached to the app yet');
    }
    final args = arguments is Map<String, dynamic>
        ? arguments
        : <String, dynamic>{};
    try {
      final result = await registry.call(name, args);
      return {
        'content': [
          {'type': 'text', 'text': jsonEncode(result)},
        ],
        'structuredContent': result,
        'isError': false,
      };
    } on ActionException catch (e) {
      return _toolError(e.code, e.message);
    }
  }

  Map<String, dynamic> _toolError(String code, String message) => {
    'content': [
      {
        'type': 'text',
        'text': jsonEncode({'code': code, 'message': message}),
      },
    ],
    'isError': true,
  };
}
