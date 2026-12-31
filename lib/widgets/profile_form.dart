import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../models/user_profile.dart';
import '../utils/app_theme.dart';
import '../utils/number_input.dart';
import 'calculator.dart';

class ProfileForm extends StatefulWidget {
  final UserProfile? initial;
  final String buttonLabel;
  final ValueChanged<UserProfile> onSave;

  const ProfileForm({
    super.key,
    this.initial,
    required this.buttonLabel,
    required this.onSave,
  });

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _age = _number(widget.initial?.age);
  late final _height = _number(widget.initial?.heightCm);
  late final _weight = _number(widget.initial?.weightKg);
  late Gender? _gender = widget.initial?.gender;

  TextEditingController _number(num? value) => TextEditingController(
    text: value == null ? '' : formatNumber(value, decimals: 1),
  );

  @override
  void dispose() {
    for (final c in [_name, _age, _height, _weight]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Every number is optional, but one that is typed has to be readable.
  bool get _readable =>
      (_age.text.trim().isEmpty || (parseWholeNumber(_age.text) ?? 0) > 0) &&
      [
        _height,
        _weight,
      ].every((c) => c.text.trim().isEmpty || positive(c) != null);

  void _submit() => widget.onSave(
    UserProfile(
      name: _name.text.trim().isEmpty ? null : _name.text.trim(),
      gender: _gender,
      age: parseWholeNumber(_age.text),
      heightCm: positive(_height),
      weightKg: positive(_weight),
      onboardingSeen: true,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    void changed() => setState(() {});
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _name,
          decoration: InputDecoration(labelText: l.profileName),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        Text(l.gender, style: const TextStyle(color: AppColors.textSecondary)),
        const SizedBox(height: 8),
        GenderChoice(
          value: _gender,
          onChanged: (gender) => setState(() => _gender = gender),
        ),
        const SizedBox(height: 4),
        NumberField(
          controller: _age,
          label: l.profileAge,
          whole: true,
          onChanged: changed,
        ),
        NumberField(
          controller: _height,
          label: l.profileHeight,
          onChanged: changed,
        ),
        NumberField(
          controller: _weight,
          label: l.profileWeight,
          onChanged: changed,
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _readable ? _submit : null,
          child: Text(widget.buttonLabel),
        ),
      ],
    );
  }
}
