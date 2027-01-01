import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../services/refit_ai.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../plus/ai_consent.dart';

/// Estimates a meal from a photo, a sentence or both. Returns the estimate.
class DescribeMealSheet extends StatefulWidget {
  const DescribeMealSheet({super.key});

  @override
  State<DescribeMealSheet> createState() => _DescribeMealSheetState();
}

class _DescribeMealSheetState extends State<DescribeMealSheet> {
  final _text = TextEditingController();
  Uint8List? _photo;
  bool _busy = false;
  String? _problem;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final l = AppLocalizations.of(context);
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 768,
        maxHeight: 768,
        requestFullMetadata: false,
      );
      if (file == null) return;
      final photo = await _asPng(await file.readAsBytes());
      if (mounted) {
        setState(() {
          _photo = photo;
          _problem = null;
        });
      }
    } catch (_) {
      // No permission, or a file that isn't a picture.
      if (mounted) setState(() => _problem = l.photoFailed);
    }
  }

  /// Drawn again, so that where and when it was taken stay on the phone.
  static Future<Uint8List> _asPng(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final image = (await codec.getNextFrame()).image;
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    codec.dispose();
    return png!.buffer.asUint8List();
  }

  Future<void> _estimate() async {
    final l = AppLocalizations.of(context);
    if (!await agreedToSend(
      context,
      what: 'meal',
      explanation: l.aiConsentBody,
    )) {
      return;
    }
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      final food = await RefitAi().estimateMeal(
        text: _text.text.trim(),
        photo: _photo,
        arabic: l.isArabic,
      );
      if (!mounted) return;
      if (food != null) return Navigator.pop(context, food);
      setState(() => _problem = l.aiNoFood);
    } on AiException catch (e) {
      if (!mounted) return;
      if (e.problem != AiProblem.limit) {
        setState(() => _problem = aiProblemText(l, e.problem));
      } else {
        // The sheet would cover the message and the way to Plus.
        final navigator = Navigator.of(context);
        navigator.pop();
        showAiProblem(navigator.context, e.problem);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final world = World.of(context);
    final photo = _photo;
    final empty = photo == null && _text.text.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: world.raised,
            borderRadius: BorderRadius.circular(26),
          ),
          child: TextField(
            controller: _text,
            enabled: !_busy,
            minLines: 2,
            maxLines: 4,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            style: TextStyle(fontSize: 22, height: 1.3, color: world.ink),
            cursorColor: world.ink,
            decoration: InputDecoration(
              hintText: l.describeMealHint,
              hintMaxLines: 3,
              hintStyle: TextStyle(color: world.quiet),
              counterText: '',
              filled: false,
              isCollapsed: true,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(height: 3),
        if (photo != null)
          Stack(
            alignment: AlignmentDirectional.topEnd,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Image.memory(
                  photo,
                  height: 220,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Pressable(
                  label: l.delete,
                  radius: 18,
                  onTap: _busy ? null : () => setState(() => _photo = null),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: world.ink,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Center(
                      child: AppIcon('close', size: 24, color: world.field),
                    ),
                  ),
                ),
              ),
            ],
          )
        else
          Row(
            children: [
              for (final (i, (label, source)) in [
                (l.takePhoto, ImageSource.camera),
                (l.choosePhoto, ImageSource.gallery),
              ].indexed) ...[
                if (i > 0) const SizedBox(width: 3),
                Expanded(
                  child: BigButton(
                    label,
                    small: true,
                    quiet: true,
                    onPressed: _busy ? null : () => _pick(source),
                  ),
                ),
              ],
            ],
          ),
        if (_problem != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _problem!,
                style: const TextStyle(fontSize: 18, height: 1.3),
              ),
            ),
          ),
        const SizedBox(height: 20),
        AnimatedOpacity(
          opacity: empty ? 0.45 : 1,
          duration: const Duration(milliseconds: 160),
          child: BigButton(
            _busy ? l.oneMoment : l.estimate,
            onPressed: _busy || empty ? null : _estimate,
          ),
        ),
      ],
    );
  }
}
