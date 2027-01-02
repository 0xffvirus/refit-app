import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../models/user_profile.dart';
import '../../services/database_service.dart';
import '../../utils/number_input.dart';
import '../../widgets/calculator.dart';
import '../../widgets/ui.dart';

class IdealWeightScreen extends StatefulWidget {
  const IdealWeightScreen({super.key});

  @override
  State<IdealWeightScreen> createState() => _IdealWeightScreenState();
}

class _IdealWeightScreenState extends State<IdealWeightScreen> {
  final _height = TextEditingController();
  final _wrist = TextEditingController();
  Gender _gender = Gender.male;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    final profile = await DatabaseService().fetchUserProfile();
    if (!mounted) return;
    setState(() {
      if (_height.text.isEmpty && profile.heightCm != null) {
        _height.text = formatNumber(profile.heightCm!, decimals: 1);
      }
      _gender = profile.gender ?? _gender;
    });
  }

  @override
  void dispose() {
    _height.dispose();
    _wrist.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final height = positive(_height);
    final male = _gender == Gender.male;
    // Bone frame from the wrist: small, medium or large.
    final wrist = positive(_wrist);
    final frame = switch (wrist) {
      null => null,
      final w when w < (male ? 16.5 : 14) => 'small',
      final w when w <= (male ? 19 : 16) => 'medium',
      _ => 'large',
    };
    final factor = switch (frame) {
      'small' => 0.9,
      'large' => 1.1,
      _ => 1.0,
    };

    return CalculatorPage(
      title: l.idealWeightTitle,
      children: [
        GenderChoice(
          value: _gender,
          onChanged: (gender) => setState(() => _gender = gender),
        ),
        NumberField(
          controller: _height,
          label: l.heightField,
          unit: l.cm,
          onChanged: () => setState(() {}),
        ),
        NumberField(
          controller: _wrist,
          label: l.wristCircumference,
          unit: l.cm,
          helper: l.wristHint,
          onChanged: () => setState(() {}),
        ),
        if (height != null) ..._result(l, height, male, factor, frame),
        CalculatorNotes(
          notes: [l.idealWeightDisclaimer, l.medicalDisclaimer],
          sources: l.idealWeightSources,
          link: (
            label: 'who.int',
            url:
                'https://www.who.int/news-room/fact-sheets/detail/obesity-and-overweight',
          ),
        ),
      ],
    );
  }

  List<Widget> _result(
    AppLocalizations l,
    double height,
    bool male,
    double factor,
    String? frame,
  ) {
    final overFiveFeet = height / 2.54 - 60;
    final formulas = {
      for (final MapEntry(key: name, value: (base, perInch))
          in (male
                  ? const {
                      'Devine': (50.0, 2.3),
                      'Robinson': (52.0, 1.9),
                      'Miller': (56.2, 1.41),
                      'Hamwi': (48.0, 2.7),
                    }
                  : const {
                      'Devine': (45.5, 2.3),
                      'Robinson': (49.0, 1.7),
                      'Miller': (53.1, 1.36),
                      'Hamwi': (45.5, 2.2),
                    })
              .entries)
        name: (base + perInch * overFiveFeet) * factor,
    };
    final average = formulas.values.reduce((a, b) => a + b) / formulas.length;
    if (average <= 0) return const []; // far too short a height
    final metres = height / 100;
    String kg(double value) => '${value.toStringAsFixed(1)} ${l.kg}';

    return [
      ResultPanel(
        label: l.estimatedIdealWeight,
        value: average.toStringAsFixed(1),
        unit: l.kg,
        note: frame == null ? null : l.frameAdjusted(l.frameSizeLabels[frame]!),
      ),
      const SizedBox(height: 16),
      Panel.rows(
        children: [
          ItemRow(
            title: l.healthyRange,
            value:
                '${(18.5 * metres * metres).toStringAsFixed(0)}–'
                '${(24.9 * metres * metres).toStringAsFixed(0)} ${l.kg}',
          ),
        ],
      ),
      SectionLabel(l.formulaBreakdown),
      Panel.rows(
        children: [
          for (final MapEntry(key: name, :value) in formulas.entries)
            ItemRow(title: name, value: kg(value)),
        ],
      ),
    ];
  }
}
