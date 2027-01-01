import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/ai/action_registry.dart';
import 'package:habit_game/ai/actions.dart';
import 'package:habit_game/ai/mcp_server.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  final server = McpServerService.instance;
  late String baseUrl;
  late String token;
  final client = HttpClient();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    server.attachRegistry(
      ActionRegistry(
        buildActions(),
        ActionContext(
          sideEffects: false,
          clock: () => DateTime(2027, 1, 1, 12),
        ),
      ),
    );
    token = server.regenerateToken();
    await server.start(preferredPort: 0);
    baseUrl = 'http://127.0.0.1:${server.port}/mcp';
  });

  tearDownAll(() async {
    client.close();
    await server.stop();
    await DatabaseService.resetForTesting();
  });

  Future<(int, String)> post(Object payload, {bool auth = true}) async {
    final req = await client.postUrl(Uri.parse(baseUrl));
    req.headers.contentType = ContentType.json;
    if (auth) req.headers.set('authorization', 'Bearer $token');
    req.write(jsonEncode(payload));
    final res = await req.close();
    final body = await utf8.decoder.bind(res).join();
    return (res.statusCode, body);
  }

  test('rejects requests without a bearer token', () async {
    final (status, _) = await post({'jsonrpc': '2.0', 'id': 1, 'method': 'ping'}, auth: false);
    expect(status, 401);
  });

  test('rejects a wrong token', () async {
    final req = await client.postUrl(Uri.parse(baseUrl));
    req.headers.set('authorization', 'Bearer wrong');
    req.write(jsonEncode({'jsonrpc': '2.0', 'id': 1, 'method': 'ping'}));
    final res = await req.close();
    expect(res.statusCode, 401);
    await res.drain();
  });

  test('initialize negotiates the protocol version', () async {
    final (status, body) = await post({
      'jsonrpc': '2.0',
      'id': 1,
      'method': 'initialize',
      'params': {
        'protocolVersion': '2025-03-26',
        'capabilities': {},
        'clientInfo': {'name': 'test', 'version': '0'},
      },
    });
    expect(status, 200);
    final result = (jsonDecode(body) as Map)['result'] as Map;
    expect(result['protocolVersion'], '2025-03-26');
    expect((result['serverInfo'] as Map)['name'], 'Refit');
    expect((result['capabilities'] as Map).containsKey('tools'), true);
  });

  test('unknown client version falls back to ours', () async {
    final (_, body) = await post({
      'jsonrpc': '2.0',
      'id': 1,
      'method': 'initialize',
      'params': {'protocolVersion': '1999-01-01'},
    });
    final result = (jsonDecode(body) as Map)['result'] as Map;
    expect(result['protocolVersion'], serverProtocolVersion);
  });

  test('notifications get 202 with no body', () async {
    final (status, body) = await post({
      'jsonrpc': '2.0',
      'method': 'notifications/initialized',
    });
    expect(status, 202);
    expect(body, '');
  });

  test('tools/list exposes the action surface', () async {
    final (_, body) = await post({'jsonrpc': '2.0', 'id': 2, 'method': 'tools/list'});
    final tools = (jsonDecode(body) as Map)['result']['tools'] as List;
    final names = tools.map((t) => t['name']);
    expect(names, containsAll(['add_habit', 'add_water', 'get_today_overview']));
  });

  test('tools/call round-trips a write and a read', () async {
    Future<Map<String, dynamic>> callTool(
      String name, [
      Map<String, dynamic> args = const {},
    ]) async {
      final (_, body) = await post({
        'jsonrpc': '2.0',
        'id': 3,
        'method': 'tools/call',
        'params': {'name': name, 'arguments': args},
      });
      return (jsonDecode(body) as Map)['result'] as Map<String, dynamic>;
    }

    final write = await callTool('add_habit', {'name': 'MCP gym'});
    expect(write['isError'], false);
    final structured = write['structuredContent'] as Map<String, dynamic>;
    expect(structured['name'], 'MCP gym');

    final read = await callTool('list_habits');
    final names = ((read['structuredContent'] as Map)['habits'] as List)
        .map((h) => h['name']);
    expect(names, contains('MCP gym'));

    final water = await callTool('add_water', {'amount_ml': 750});
    expect((water['structuredContent'] as Map)['total_ml'], 750);
  });

  test('validation errors surface as isError with a code', () async {
    final (_, body) = await post({
      'jsonrpc': '2.0',
      'id': 4,
      'method': 'tools/call',
      'params': {'name': 'add_water', 'arguments': {'amount_ml': -5}},
    });
    final result = (jsonDecode(body) as Map)['result'] as Map<String, dynamic>;
    expect(result['isError'], true);
    final text = (result['content'] as List).first['text'] as String;
    expect((jsonDecode(text) as Map)['code'], 'VALIDATION_ERROR');
  });

  test('unknown method is a JSON-RPC error', () async {
    final (_, body) = await post({'jsonrpc': '2.0', 'id': 5, 'method': 'x/y'});
    final error = (jsonDecode(body) as Map)['error'] as Map;
    expect(error['code'], -32601);
  });

  test('malformed JSON is a parse error', () async {
    final req = await client.postUrl(Uri.parse(baseUrl));
    req.headers.set('authorization', 'Bearer $token');
    req.write('{not json');
    final res = await req.close();
    final body = await utf8.decoder.bind(res).join();
    expect((jsonDecode(body) as Map)['error']['code'], -32700);
  });

  test('GET and unknown paths are rejected', () async {
    final getReq = await client.getUrl(Uri.parse(baseUrl));
    getReq.headers.set('authorization', 'Bearer $token');
    final getRes = await getReq.close();
    expect(getRes.statusCode, 405);
    await getRes.drain();

    final other = await client.postUrl(
      Uri.parse('http://127.0.0.1:${server.port}/other'),
    );
    other.headers.set('authorization', 'Bearer $token');
    other.write('{}');
    final otherRes = await other.close();
    expect(otherRes.statusCode, 404);
    await otherRes.drain();
  });

  test('batched requests return batched results', () async {
    final (_, body) = await post([
      {'jsonrpc': '2.0', 'id': 10, 'method': 'ping'},
      {'jsonrpc': '2.0', 'id': 11, 'method': 'ping'},
    ]);
    final results = jsonDecode(body) as List;
    expect(results.length, 2);
  });
}
