import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../l10n/app_localizations.dart';
import '../../models/user_profile.dart';
import '../../services/database_service.dart';
import '../../utils/units.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../../widgets/wheel.dart';
import '../recipes/recipe_bits.dart';
import '../workout/workout_bits.dart';

/// What the calculators start from. All of it may stay empty.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  UserProfile? _profile;

  @override
  void initState() {
    super.initState();
    DatabaseService().fetchUserProfile().then((profile) {
      if (mounted) setState(() => _profile = profile);
    });
  }

  Future<void> _save(UserProfile profile) async {
    setState(() => _profile = profile);
    await DatabaseService().updateUserProfile(profile);
  }

  Future<void> _name(AppLocalizations l, UserProfile you) async {
    final name = await askText(
      context,
      title: l.name,
      label: l.name,
      value: you.name ?? '',
    );
    if (name != null) await _save(you.copyWith(name: name));
  }

  Future<void> _age(AppLocalizations l, UserProfile you) async {
    final age = await askWheel(
      context,
      title: l.calcInput('age'),
      unit: l.yearUnit,
      min: 10,
      max: 100,
      step: 1,
      value: you.age?.toDouble() ?? 30,
    );
    if (age != null) await _save(you.copyWith(age: age.round()));
  }

  Future<void> _height(AppLocalizations l, UserProfile you) async {
    final shown = await askWheel(
      context,
      title: l.calcInput('height'),
      unit: l.cm,
      min: usUnits ? 39 : 100,
      max: usUnits ? 90 : 230,
      step: 1,
      every: usUnits ? 12 : 10,
      value: lengthShown(you.heightCm ?? 170),
      say: usUnits ? (inches) => l.height(lengthStored(inches)) : null,
    );
    if (shown != null) {
      await _save(you.copyWith(heightCm: lengthStored(shown)));
    }
  }

  Future<void> _clear(AppLocalizations l, UserProfile you) async {
    await _save(UserProfile(onboardingSeen: you.onboardingSeen));
    if (!mounted) return;
    showMessage(context, l.cleared, onUndo: () => _save(you));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final you = _profile;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: InWorld(
          World.night,
          child: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                Row(
                  children: [
                    TopIcon(
                      'back',
                      MaterialLocalizations.of(context).backButtonTooltip,
                      () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 4),
                    TopTitle(l.you),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 8, 6, 20),
                  child: Text(
                    l.youNote,
                    style: const TextStyle(fontSize: 20, height: 1.3),
                  ),
                ),
                if (you != null) ...[
                  Panel.rows(
                    children: [
                      ItemRow(
                        title: l.name,
                        value: you.name ?? l.notSaid,
                        onTap: () => _name(l, you),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                        child: Row(
                          children: [
                            for (final (i, gender)
                                in Gender.values.indexed) ...[
                              if (i > 0) const SizedBox(width: 6),
                              Expanded(
                                child: Choice(
                                  label: l.genderLabels[i],
                                  selected: you.gender == gender,
                                  onTap: () =>
                                      _save(you.copyWith(gender: gender)),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      ItemRow(
                        title: l.calcInput('age'),
                        value: you.age == null
                            ? l.notSaid
                            : '${you.age} ${l.yearUnit}',
                        onTap: () => _age(l, you),
                      ),
                      ItemRow(
                        title: l.calcInput('height'),
                        value: you.heightCm == null
                            ? l.notSaid
                            : l.height(you.heightCm!),
                        onTap: () => _height(l, you),
                      ),
                    ],
                  ),
                  if (!you.isEmpty) ...[
                    const SizedBox(height: 16),
                    BigButton(
                      l.clearAll,
                      quiet: true,
                      small: true,
                      onPressed: () => _clear(l, you),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
