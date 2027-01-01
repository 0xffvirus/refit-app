import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../ai/ai_settings.dart';
import '../../ai/mcp_server.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/app_theme.dart';
import '../../widgets/tile_card.dart';

/// Settings block for the AI assistant (Anthropic key + model) and the
/// embedded MCP server (enable toggle, URL/token with copy, regenerate).
class AiSettingsSection extends StatefulWidget {
  const AiSettingsSection({super.key});

  @override
  State<AiSettingsSection> createState() => _AiSettingsSectionState();
}

class _AiSettingsSectionState extends State<AiSettingsSection> {
  static const _models = {
    'claude-sonnet-4-5': 'Sonnet 4.5',
    'claude-haiku-4-5': 'Haiku 4.5',
    'claude-opus-4-5': 'Opus 4.5',
  };

  bool? _hasKey;
  String _model = AiSettings.defaultModel;
  bool _mcpEnabled = false;
  bool _mcpBusy = false;
  String? _url;
  String? _token;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final settings = AiSettings.instance;
    final server = McpServerService.instance;
    final key = await settings.getAnthropicKey();
    final model = await settings.getModel();
    final enabled = await settings.getMcpEnabled() && server.isRunning;
    String? url;
    String? token;
    if (enabled) {
      token = server.token ?? await settings.getMcpToken();
      url = await _serverUrl(server.port ?? await settings.getMcpPort());
    }
    if (!mounted) return;
    setState(() {
      _hasKey = key != null && key.isNotEmpty;
      _model = model;
      _mcpEnabled = enabled;
      _url = url;
      _token = token;
    });
  }

  Future<String?> _serverUrl(int port) async {
    try {
      final interfaces = await NetworkInterface.list();
      for (final interface in interfaces) {
        for (final address in interface.addresses) {
          if (address.type == InternetAddressType.IPv4 &&
              !address.isLoopback) {
            return 'http://${address.address}:$port/mcp';
          }
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.mcpCopied), duration: const Duration(seconds: 1)),
    );
  }

  // ── API key ──

  Future<void> _editKey() async {
    final l = AppLocalizations.of(context);
    final controller = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.aiApiKeyTitle),
        content: TextField(
          controller: controller,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          autofocus: true,
          decoration: InputDecoration(labelText: l.aiKeyFieldLabel),
        ),
        actions: [
          if (_hasKey == true)
            TextButton(
              onPressed: () async {
                await AiSettings.instance.clearAnthropicKey();
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext, true);
                }
                setState(() => _hasKey = false);
              },
              child: Text(
                l.aiRemoveKey,
                style: const TextStyle(color: AppColors.error),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () async {
              final key = controller.text.trim();
              if (key.isEmpty) return;
              await AiSettings.instance.setAnthropicKey(key);
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            },
            child: Text(l.save),
          ),
        ],
      ),
    );
    if (saved == true && _hasKey != true) {
      final key = await AiSettings.instance.getAnthropicKey();
      if (mounted) setState(() => _hasKey = key != null && key.isNotEmpty);
    }
  }

  // ── Model ──

  Future<void> _pickModel() async {
    final l = AppLocalizations.of(context);
    final picked = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(l.aiModelTitle),
        children: [
          for (final entry in _models.entries)
            RadioListTile<String>(
              value: entry.key,
              groupValue: _model,
              title: Text(entry.value),
              subtitle: Text(
                entry.key,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textTertiary,
                ),
              ),
              onChanged: (value) => Navigator.pop(dialogContext, value),
            ),
        ],
      ),
    );
    if (picked != null) {
      await AiSettings.instance.setModel(picked);
      if (mounted) setState(() => _model = picked);
    }
  }

  // ── MCP server ──

  Future<void> _toggleMcp(bool enabled) async {
    if (_mcpBusy) return;
    final settings = AiSettings.instance;
    final server = McpServerService.instance;
    setState(() => _mcpBusy = true);
    try {
      if (enabled) {
        var token = await settings.getMcpToken();
        if (token == null) {
          token = server.regenerateToken();
          await settings.setMcpToken(token);
        } else {
          server.adoptToken(token);
        }
        final port = await settings.getMcpPort();
        await server.start(preferredPort: port);
        await settings.setMcpPort(server.port ?? port);
        await settings.setMcpEnabled(true);
        final url = await _serverUrl(server.port ?? port);
        if (mounted) {
          setState(() {
            _mcpEnabled = true;
            _token = token;
            _url = url;
          });
        }
      } else {
        await server.stop();
        await settings.setMcpEnabled(false);
        if (mounted) {
          setState(() {
            _mcpEnabled = false;
            _url = null;
          });
        }
      }
    } catch (_) {
      if (mounted) setState(() => _mcpEnabled = server.isRunning);
    } finally {
      if (mounted) setState(() => _mcpBusy = false);
    }
  }

  Future<void> _regenerateToken() async {
    final settings = AiSettings.instance;
    final server = McpServerService.instance;
    final token = server.regenerateToken();
    await settings.setMcpToken(token);
    if (mounted) setState(() => _token = token);
  }

  // ── Build ──

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.aiSettingsSection,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 10),
        TileCard(
          child: ListTile(
            leading: _iconBox(Icons.key_outlined, AppColors.accent),
            title: _tileTitle(l.aiApiKeyTitle),
            subtitle: _tileSubtitle(
              _hasKey == null
                  ? ''
                  : _hasKey!
                  ? l.aiApiKeySet
                  : l.aiApiKeyMissing,
            ),
            trailing: const Icon(
              Icons.edit_outlined,
              color: AppColors.textTertiary,
              size: 20,
            ),
            onTap: _editKey,
          ),
        ),
        const SizedBox(height: 8),
        TileCard(
          child: ListTile(
            leading: _iconBox(Icons.psychology_outlined, AppColors.info),
            title: _tileTitle(l.aiModelTitle),
            subtitle: _tileSubtitle(_models[_model] ?? _model),
            trailing: const Icon(
              Icons.chevron_left,
              color: AppColors.textTertiary,
            ),
            onTap: _pickModel,
          ),
        ),
        const SizedBox(height: 8),
        TileCard(
          child: SwitchListTile(
            secondary: _iconBox(Icons.hub_outlined, AppColors.mood),
            title: _tileTitle(l.mcpEnableTitle),
            subtitle: _tileSubtitle(
              _mcpEnabled ? l.mcpServerRunning : l.mcpEnableSubtitleOff,
            ),
            value: _mcpEnabled,
            onChanged: _mcpBusy ? null : _toggleMcp,
          ),
        ),
        if (_mcpEnabled) ...[
          const SizedBox(height: 8),
          TileCard(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _copyRow(l.mcpUrlTitle, _url ?? l.mcpServerStarting),
                  const SizedBox(height: 12),
                  _copyRow(l.mcpTokenTitle, _token ?? ''),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 14,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l.mcpTokenWarning,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: _regenerateToken,
                      icon: const Icon(Icons.refresh, size: 16),
                      label: Text(l.mcpRegenerateToken),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _copyRow(String label, String value) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              SelectableText(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontFamily: 'monospace',
                  color: AppColors.accent,
                ),
                maxLines: 1,
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.copy, size: 18),
          color: AppColors.textSecondary,
          visualDensity: VisualDensity.compact,
          onPressed: value.isEmpty ? null : () => _copy(value),
        ),
      ],
    );
  }

  Widget _iconBox(IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 20, color: color),
    );
  }

  Widget _tileTitle(String text) => Text(
    text,
    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
  );

  Widget _tileSubtitle(String text) => Text(
    text,
    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
  );
}
