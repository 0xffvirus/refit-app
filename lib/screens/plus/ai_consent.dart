import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../l10n/app_localizations.dart';
import '../../services/plus_service.dart';
import '../../services/refit_ai.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import 'plus_screen.dart';

/// Asks once, before anything leaves the phone, whether that is fine.
Future<bool> agreedToSend(
  BuildContext context, {
  required String what,
  required String explanation,
}) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool('ai_consent_$what') ?? false) return true;
  if (!context.mounted) return false;
  final l = AppLocalizations.of(context);
  final agreed = await showSheet<bool>(
    context,
    Builder(
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 20),
            child: Text(
              explanation,
              style: const TextStyle(fontSize: 19, height: 1.35),
            ),
          ),
          BigButton(l.agree, onPressed: () => Navigator.pop(sheet, true)),
          const SizedBox(height: 6),
          BigButton(
            l.cancel,
            quiet: true,
            onPressed: () => Navigator.pop(sheet, false),
          ),
        ],
      ),
    ),
    title: l.aiConsentTitle,
    world: World.calm,
  );
  if (agreed == true) await prefs.setBool('ai_consent_$what', true);
  return agreed == true;
}

String aiProblemText(AppLocalizations l, AiProblem problem) =>
    switch (problem) {
      AiProblem.limit => l.aiLimit(PlusService.instance.isActive),
      AiProblem.busy => l.aiBusy,
      AiProblem.failed => l.aiFailed,
    };

/// Says what went wrong, and shows Plus once the free uses are gone.
void showAiProblem(BuildContext context, AiProblem problem) {
  showMessage(context, aiProblemText(AppLocalizations.of(context), problem));
  if (problem == AiProblem.limit && !PlusService.instance.isActive) {
    open(context, const PlusScreen());
  }
}
