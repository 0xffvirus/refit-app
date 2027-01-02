import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/fitness_week.dart';
import '../../providers/fitness_provider.dart';
import '../../widgets/ui.dart';

class AssessmentTab extends StatefulWidget {
  final FitnessWeek week;

  const AssessmentTab({super.key, required this.week});

  @override
  State<AssessmentTab> createState() => _AssessmentTabState();
}

class _AssessmentTabState extends State<AssessmentTab> {
  bool _sleepCommitted = false;
  bool _caloriesCommitted = false;
  String _progress = 'no_progress';
  String _fatigue = 'low';
  bool _fluidsCommitted = false;
  bool _stepsCommitted = false;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      final assessment = context.read<FitnessProvider>().assessment;
      if (assessment != null) {
        _sleepCommitted = assessment.sleepCommitted;
        _caloriesCommitted = assessment.caloriesCommitted;
        _progress = assessment.progress;
        _fatigue = assessment.fatigue;
        _fluidsCommitted = assessment.fluidsCommitted;
        _stepsCommitted = assessment.stepsCommitted;
      }
      _loaded = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Panel.rows(
          children: [
            _toggle(l.sleepCommitment, _sleepCommitted, (v) {
              setState(() => _sleepCommitted = v);
            }),
            _toggle(l.calorieNeeds, _caloriesCommitted, (v) {
              setState(() => _caloriesCommitted = v);
            }),
            _toggle(l.fluids, _fluidsCommitted, (v) {
              setState(() => _fluidsCommitted = v);
            }),
            _toggle(l.stepsLabel, _stepsCommitted, (v) {
              setState(() => _stepsCommitted = v);
            }),
          ],
        ),
        SectionLabel(l.progress),
        _options(
          {
            'no_progress': l.noProgress,
            'slight': l.slightProgress,
            'normal': l.normalProgress,
            'historic': l.historicProgress,
          },
          _progress,
          (v) => _progress = v,
        ),
        SectionLabel(l.fatigue),
        _options(
          {'low': l.low, 'medium': l.medium, 'high': l.high},
          _fatigue,
          (v) => _fatigue = v,
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: _saveAssessment, child: Text(l.saveAssessment)),
      ],
    );
  }

  Widget _toggle(String label, bool value, ValueChanged<bool> onChanged) =>
      MergeSemantics(
        child: ItemRow(
          title: label,
          onTap: () => onChanged(!value),
          trailing: Switch(value: value, onChanged: onChanged),
        ),
      );

  Widget _options(
    Map<String, String> options,
    String value,
    void Function(String) onPick,
  ) => Row(
    children: [
      for (final (i, MapEntry(:key, value: label))
          in options.entries.indexed) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
          child: Choice(
            label: label,
            selected: value == key,
            onTap: () => setState(() => onPick(key)),
          ),
        ),
      ],
    ],
  );

  void _saveAssessment() {
    final l = AppLocalizations.of(context);
    context.read<FitnessProvider>().saveAssessment(
      weekId: widget.week.id,
      sleepCommitted: _sleepCommitted,
      caloriesCommitted: _caloriesCommitted,
      progress: _progress,
      fatigue: _fatigue,
      fluidsCommitted: _fluidsCommitted,
      stepsCommitted: _stepsCommitted,
    );

    showMessage(context, l.assessmentSaved);
  }
}
