import 'dart:math';
import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../models/user_profile.dart';
import '../../services/database_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/number_input.dart';
import '../../widgets/calculator.dart';
import '../../widgets/ui.dart';

class BodyFatScreen extends StatefulWidget {
  const BodyFatScreen({super.key});

  @override
  State<BodyFatScreen> createState() => _BodyFatScreenState();
}

class _BodyFatScreenState extends State<BodyFatScreen> {
  final _height = TextEditingController();
  final _neck = TextEditingController();
  final _waist = TextEditingController();
  final _hip = TextEditingController();
  Gender _gender = Gender.male;

  bool get _male => _gender == Gender.male;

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
    for (final c in [_height, _neck, _waist, _hip]) {
      c.dispose();
    }
    super.dispose();
  }

  /// US Navy method, in centimetres.
  double? get _bodyFat {
    final height = positive(_height);
    final neck = positive(_neck);
    final waist = positive(_waist);
    final hip = _male ? 0.0 : positive(_hip);
    if (height == null || neck == null || waist == null || hip == null) {
      return null;
    }
    if (waist <= neck) return null;
    double log10(double x) => log(x) / ln10;
    final density = _male
        ? 1.0324 - 0.19077 * log10(waist - neck) + 0.15456 * log10(height)
        : 1.29579 -
              0.35004 * log10(waist + hip - neck) +
              0.22100 * log10(height);
    return (495 / density - 450).clamp(1, 60);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fat = _bodyFat;
    // Where each category after the first one starts.
    final starts = _male ? [6, 14, 18, 25] : [14, 21, 25, 32];
    final ranges = _male
        ? ['2–5%', '6–13%', '14–17%', '18–24%', '≥ 25%']
        : ['10–13%', '14–20%', '21–24%', '25–31%', '≥ 32%'];
    final categories = [
      for (final (i, (label, color)) in [
        (l.essentialFat, AppColors.info),
        (_male ? l.athlete : l.athleteFemale, AppColors.success),
        (l.fitnessCategory, AppColors.success),
        (l.averageCategory, AppColors.warning),
        (l.obeseCategory, AppColors.error),
      ].indexed)
        (label: label, range: ranges[i], color: color),
    ];
    final active = fat == null ? 0 : starts.where((s) => fat >= s).length;
    void changed() => setState(() {});

    return CalculatorPage(
      title: l.bodyFatTitle,
      children: [
        GenderChoice(
          value: _gender,
          onChanged: (gender) => setState(() => _gender = gender),
        ),
        NumberField(
          controller: _height,
          label: l.heightField,
          unit: l.cm,
          onChanged: changed,
        ),
        NumberField(
          controller: _neck,
          label: l.neckCircumference,
          unit: l.cm,
          helper: l.neckMeasure,
          onChanged: changed,
        ),
        NumberField(
          controller: _waist,
          label: l.waistCircumference,
          unit: l.cm,
          helper: _male ? l.waistMeasureMale : l.waistMeasureFemale,
          valid: (waist) => waist > (positive(_neck) ?? 0),
          onChanged: changed,
        ),
        if (!_male)
          NumberField(
            controller: _hip,
            label: l.hipCircumference,
            unit: l.cm,
            helper: l.hipMeasure,
            onChanged: changed,
          ),
        if (fat != null) ...[
          ResultPanel(
            label: l.estimatedBodyFat,
            value: '${fat.toStringAsFixed(1)}%',
            note: categories[active].label,
            noteColor: categories[active].color,
          ),
          SectionLabel(l.categories),
          CategoryList(categories: categories, active: active),
        ],
        CalculatorNotes(
          notes: [l.measurementTip, l.bodyFatDisclaimer, l.medicalDisclaimer],
          sources: l.bodyFatSources,
          link: (
            label: 'ncbi.nlm.nih.gov',
            url: 'https://www.ncbi.nlm.nih.gov/books/NBK235939/',
          ),
        ),
      ],
    );
  }
}
