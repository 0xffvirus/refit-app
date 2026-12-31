import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../l10n/app_localizations.dart';
import '../../services/refit_ai.dart';
import '../../utils/app_theme.dart';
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
    final photo = _photo;
    final empty = photo == null && _text.text.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.describeMeal, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 16),
        TextField(
          controller: _text,
          enabled: !_busy,
          minLines: 2,
          maxLines: 4,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: l.describeMealHint,
            hintMaxLines: 2,
            counterText: '',
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        if (photo != null)
          Stack(
            alignment: AlignmentDirectional.topEnd,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  photo,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.background,
                    foregroundColor: AppColors.textPrimary,
                  ),
                  icon: const Icon(Icons.close, size: 20),
                  tooltip: l.delete,
                  onPressed: _busy ? null : () => setState(() => _photo = null),
                ),
              ),
            ],
          )
        else
          Row(
            children: [
              Expanded(
                child: SoftButton(
                  l.takePhoto,
                  icon: Icons.photo_camera_outlined,
                  onPressed: _busy ? null : () => _pick(ImageSource.camera),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SoftButton(
                  l.choosePhoto,
                  icon: Icons.photo_outlined,
                  onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                ),
              ),
            ],
          ),
        if (_problem != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              _problem!,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
        const SizedBox(height: 16),
        SizedBox(
          height: 8,
          child: _busy
              ? const Center(child: LinearProgressIndicator(minHeight: 2))
              : null,
        ),
        FilledButton(
          onPressed: _busy || empty ? null : _estimate,
          child: Text(l.estimate),
        ),
      ],
    );
  }
}
