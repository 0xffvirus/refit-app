import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tiny abstraction over secure storage so tests can substitute memory.
abstract class SecureStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureStore implements SecureStore {
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _storage.read(key: key);
  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);
  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Persistence for everything AI-related: the Anthropic key (secure storage,
/// never in backups or logs), the model choice, chat history, and the MCP
/// server toggle/token/port (shared preferences).
class AiSettings {
  AiSettings._(this._secure);
  static final AiSettings instance = AiSettings._(FlutterSecureStore());

  /// In-memory variant for tests.
  factory AiSettings.inMemory() => AiSettings._(_MemorySecureStore());

  static const _keyMcpEnabled = 'mcp_enabled';
  static const _keyMcpToken = 'mcp_token';
  static const _keyMcpPort = 'mcp_port';
  static const _keyModel = 'ai_model';
  static const _keyChatHistory = 'ai_chat_history';
  static const _keyAnthropic = 'anthropic_api_key';

  static const defaultModel = 'claude-sonnet-4-5';
  static const defaultPort = 8787;

  final SecureStore _secure;

  // ── Anthropic key (secure storage) ──

  Future<String?> getAnthropicKey() => _secure.read(_keyAnthropic);

  Future<void> setAnthropicKey(String key) =>
      _secure.write(_keyAnthropic, key.trim());

  Future<void> clearAnthropicKey() => _secure.delete(_keyAnthropic);

  // ── Model ──

  Future<String> getModel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyModel) ?? defaultModel;
  }

  Future<void> setModel(String model) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyModel, model.trim());
  }

  // ── MCP server ──

  Future<bool> getMcpEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyMcpEnabled) ?? false;
  }

  Future<void> setMcpEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyMcpEnabled, enabled);
  }

  Future<String?> getMcpToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyMcpToken);
  }

  Future<void> setMcpToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyMcpToken, token);
  }

  Future<int> getMcpPort() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyMcpPort) ?? defaultPort;
  }

  Future<void> setMcpPort(int port) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyMcpPort, port);
  }

  // ── Chat history (last 100 messages, JSON) ──

  Future<List<Map<String, dynamic>>> getChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyChatHistory);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<Map<String, dynamic>>().toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> saveChatHistory(List<Map<String, dynamic>> messages) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = messages.length > 100
        ? messages.sublist(messages.length - 100)
        : messages;
    await prefs.setString(_keyChatHistory, jsonEncode(trimmed));
  }

  Future<void> clearChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyChatHistory);
  }
}

class _MemorySecureStore implements SecureStore {
  final _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];
  @override
  Future<void> write(String key, String value) async => _values[key] = value;
  @override
  Future<void> delete(String key) async => _values.remove(key);
}
