import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../l10n/app_localizations.dart';
import '../../services/plus_service.dart';
import '../../services/refit_ai.dart';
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
  final agreed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l.aiConsentTitle),
      content: Text(explanation),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(l.agree),
        ),
      ],
    ),
  );
  if (agreed == true) await prefs.setBool('ai_consent_$what', true);
  return agreed == true;
}

String aiProblemText(AppLocalizations l, AiProblem problem) =>
    switch (problem) {
      AiProblem.limit => l.aiLimit,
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
