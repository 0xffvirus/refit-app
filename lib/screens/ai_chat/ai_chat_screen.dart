import 'package:flutter/material.dart';

import '../../ai/ai_runtime.dart';
import '../../ai/ai_settings.dart';
import '../../ai/chat_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/app_theme.dart';
import '../../widgets/entrance.dart';
import '../../widgets/radial_reveal.dart';
import 'action_card.dart';

/// The center tab: a conversation with the app's built-in assistant. Every
/// tool the model calls is rendered inline as a card, so the user sees the
/// harness working, not just prose.
class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key, this.reveal = false});

  /// Flips false → true the first time the user opens this tab, firing the
  /// radial reveal.
  final bool reveal;

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _keyInput = TextEditingController();
  bool? _hasKey;

  ChatController get _chat => AiRuntime.instance.chat;

  @override
  void initState() {
    super.initState();
    _chat.onChanged = _onChatChanged;
    _loadKeyState();
  }

  @override
  void dispose() {
    if (_chat.onChanged == _onChatChanged) _chat.onChanged = null;
    _input.dispose();
    _scroll.dispose();
    _keyInput.dispose();
    super.dispose();
  }

  Future<void> _loadKeyState() async {
    final key = await AiSettings.instance.getAnthropicKey();
    if (mounted) setState(() => _hasKey = key != null && key.isNotEmpty);
  }

  void _onChatChanged() {
    if (!mounted) return;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty) return;
    _input.clear();
    final l = AppLocalizations.of(context);
    await _chat.send(text, isArabic: l.isArabic);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return RadialReveal(
      play: widget.reveal,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              _header(l),
              Expanded(child: _body(l)),
              if (_hasKey == true) ...[
                if (_chat.lastError != null && !_chat.running)
                  _errorBanner(l),
                _inputBar(l),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(AppLocalizations l) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.accentDim,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.auto_awesome,
              color: AppColors.accent,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l.aiTitle,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          if (_chat.messages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined, size: 20),
              color: AppColors.textSecondary,
              tooltip: l.aiClearChat,
              onPressed: _chat.running ? null : _chat.clear,
            ),
        ],
      ),
    );
  }

  Widget _body(AppLocalizations l) {
    if (_hasKey == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_hasKey == false) {
      return _keyEntry(l);
    }
    if (_chat.messages.isEmpty && !_chat.running) {
      return _emptyState(l);
    }
    return _messageList(l);
  }

  // ── Key entry ──

  Widget _keyEntry(AppLocalizations l) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 32),
          const Icon(Icons.key_outlined, size: 48, color: AppColors.accent),
          const SizedBox(height: 16),
          Text(
            l.aiNoKeyTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            l.aiNoKeyBody,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _keyInput,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: l.aiKeyFieldLabel,
              prefixIcon: const Icon(Icons.vpn_key_outlined, size: 18),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              final key = _keyInput.text.trim();
              if (key.isEmpty) return;
              await AiSettings.instance.setAnthropicKey(key);
              _keyInput.clear();
              setState(() => _hasKey = true);
            },
            child: Text(l.aiSaveKey),
          ),
        ],
      ),
    );
  }

  // ── Empty state + suggestions ──

  Widget _emptyState(AppLocalizations l) {
    final suggestions = [l.aiSuggestion1, l.aiSuggestion2, l.aiSuggestion3];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 40),
          Entrance(
            child: const Icon(
              Icons.auto_awesome,
              size: 44,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 16),
          Entrance(
            index: 1,
            child: Text(
              l.aiEmptyTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 8),
          Entrance(
            index: 2,
            child: Text(
              l.aiEmptyBody,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 24),
          for (var i = 0; i < suggestions.length; i++)
            Entrance(
              index: 3 + i,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _SuggestionChip(
                  label: suggestions[i],
                  onTap: () => _send(suggestions[i]),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Messages ──

  Widget _messageList(AppLocalizations l) {
    final running = _chat.running;
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: _chat.messages.length + (running ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _chat.messages.length) {
          return _streamingBubble(l);
        }
        final m = _chat.messages[index];
        return Entrance(
          index: 0,
          child: m.isUser ? _userBubble(m) : _assistantBlock(m),
        );
      },
    );
  }

  Widget _userBubble(ChatMessage m) {
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: AppColors.accentDim,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
        ),
        child: Text(m.text, style: const TextStyle(fontSize: 14, height: 1.4)),
      ),
    );
  }

  Widget _assistantBlock(ChatMessage m) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        constraints: const BoxConstraints(maxWidth: 340),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (m.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(
                  m.text,
                  style: const TextStyle(fontSize: 14, height: 1.45),
                ),
              ),
            for (var i = 0; i < m.executions.length; i++)
              Entrance(
                index: i,
                child: ActionCard(execution: m.executions[i]),
              ),
          ],
        ),
      ),
    );
  }

  Widget _streamingBubble(AppLocalizations l) {
    final text = _chat.streamingText;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        constraints: const BoxConstraints(maxWidth: 340),
        child: text.isEmpty
            ? const _ShimmerLines()
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(
                  text,
                  style: const TextStyle(fontSize: 14, height: 1.45),
                ),
              ),
      ),
    );
  }

  // ── Input ──

  Widget _errorBanner(AppLocalizations l) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off, size: 16, color: AppColors.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${l.aiErrorBanner}: ${_chat.lastError}',
              style: const TextStyle(fontSize: 12, color: AppColors.error),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _inputBar(AppLocalizations l) {
    final running = _chat.running;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _input,
              enabled: !running,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: running ? null : _send,
              decoration: InputDecoration(
                hintText: l.aiHint,
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(
                    color: AppColors.border,
                    width: 0.5,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(
                    color: AppColors.border,
                    width: 0.5,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppColors.accent),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: running ? AppColors.surfaceLight : AppColors.accent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: running ? null : () => _send(_input.text),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: running
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.textSecondary,
                        ),
                      )
                    : const Icon(
                        Icons.arrow_upward,
                        color: AppColors.background,
                        size: 20,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border, width: 0.5),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.bolt,
                size: 16,
                color: AppColors.accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 13)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shimmer skeleton shown while the model is working (tool calls in
/// flight) — a moving highlight, never a pulsing "thinking" dot.
class _ShimmerLines extends StatefulWidget {
  const _ShimmerLines();

  @override
  State<_ShimmerLines> createState() => _ShimmerLinesState();
}

class _ShimmerLinesState extends State<_ShimmerLines>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!MediaQuery.of(context).disableAnimations) _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _line(width: 220, shift: _controller.value),
            const SizedBox(height: 8),
            _line(width: 150, shift: _controller.value),
          ],
        );
      },
    );
  }

  Widget _line({required double width, required double shift}) {
    return Container(
      width: width,
      height: 14,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(7),
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: const [
            AppColors.surface,
            AppColors.surfaceLight,
            AppColors.surface,
          ],
          stops: [
            (shift - 0.3).clamp(0.0, 1.0),
            shift.clamp(0.0, 1.0),
            (shift + 0.3).clamp(0.0, 1.0),
          ],
        ),
      ),
    );
  }
}
