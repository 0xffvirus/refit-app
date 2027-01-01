import 'package:flutter/material.dart';

import '../../ai/chat_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/app_theme.dart';

/// Renders one executed tool call as a compact inline card. The card type
/// comes from the action definition; unknown types fall back to key-value
/// rows so every action is visible even without a bespoke renderer.
class ActionCard extends StatelessWidget {
  const ActionCard({super.key, required this.execution});

  final ToolExecution execution;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final content = execution.isError
        ? _errorContent(l)
        : _successContent(l, execution.cardType, execution.result ?? {});
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: execution.isError ? AppColors.error : AppColors.border,
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          content,
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              execution.tool,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textTertiary,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorContent(AppLocalizations l) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.error_outline, color: AppColors.error, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            execution.errorMessage ?? l.aiActionFailed,
            style: const TextStyle(color: AppColors.error, fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _successContent(
    AppLocalizations l,
    String cardType,
    Map<String, dynamic> r,
  ) {
    switch (cardType) {
      case 'habit':
        return _habitCard(l, r);
      case 'habits':
        return _habitsCard(l, r);
      case 'water':
        return _waterCard(l, r);
      case 'weight':
        return _statCard(
          icon: Icons.monitor_weight_outlined,
          value: '${_num(r['weight_kg'])} ${l.kg}',
          subtitle: r['date'] as String? ?? '',
        );
      case 'steps':
        return _stepsCard(l, r);
      case 'nutrition':
        return _nutritionCard(l, r);
      case 'mood':
        return _moodCard(l, r);
      case 'week':
        return _weekCard(l, r);
      case 'weeks':
        return _weeksCard(l, r);
      case 'overview':
        return _overviewCard(l, r);
      case 'profile':
        return _profileCard(l, r);
      default:
        return _genericCard(l, r);
    }
  }

  // ── Shared bits ──

  Widget _titleRow(IconData icon, String title, {Color color = AppColors.accent}) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required IconData icon,
    required String value,
    required String subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titleRow(icon, value),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }

  Widget _progress(
    double pct, {
    bool reached = false,
    Color color = AppColors.accent,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: pct.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: value,
          minHeight: 6,
          backgroundColor: AppColors.border,
          valueColor: AlwaysStoppedAnimation(color),
        ),
      ),
    );
  }

  static String _num(Object? v) {
    if (v == null) return '—';
    final d = (v as num).toDouble();
    return d == d.roundToDouble()
        ? d.round().toString()
        : d.toStringAsFixed(1);
  }

  // ── Type renderers ──

  Widget _habitCard(AppLocalizations l, Map<String, dynamic> r) {
    final completed = r['completed'] as bool?;
    final streak = r['streak'] as int? ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titleRow(
          completed == null
              ? Icons.add_circle_outline
              : completed
              ? Icons.check_circle
              : Icons.radio_button_unchecked,
          r['name'] as String? ?? '',
          color: completed == false ? AppColors.textSecondary : AppColors.accent,
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(
              Icons.local_fire_department,
              size: 16,
              color: AppColors.accent,
            ),
            const SizedBox(width: 4),
            Text(
              '$streak ${l.aiStreakDays}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            if (completed != null) ...[
              const SizedBox(width: 10),
              Text(
                completed ? l.completed : l.remaining,
                style: TextStyle(
                  fontSize: 12,
                  color: completed ? AppColors.accent : AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _habitsCard(AppLocalizations l, Map<String, dynamic> r) {
    final habits = (r['habits'] as List?) ?? const [];
    final order = (r['order'] as List?)?.cast<String>();
    if (order != null) {
      return _titleRow(Icons.reorder, order.join(' · '));
    }
    final shown = habits.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titleRow(Icons.checklist, l.habits),
        const SizedBox(height: 6),
        for (final h in shown)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${h['name']}',
                    style: const TextStyle(fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(
                  Icons.local_fire_department,
                  size: 14,
                  color: AppColors.accent,
                ),
                Text(
                  ' ${h['streak'] ?? 0}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        if (habits.length > shown.length)
          Text(
            '+${habits.length - shown.length}',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textTertiary,
            ),
          ),
      ],
    );
  }

  Widget _waterCard(AppLocalizations l, Map<String, dynamic> r) {
    if (r['goal_ml'] != null && r['amount_ml'] == null && r['total_ml'] == null) {
      return _statCard(
        icon: Icons.water_drop_outlined,
        value: '${r['goal_ml']} ${l.ml}',
        subtitle: l.aiWaterGoalSet,
      );
    }
    final amount = r['amount_ml'] as int?;
    final total = (r['total_ml'] as int?) ?? 0;
    final goal = (r['goal_ml'] as int?) ?? 1;
    final reached = r['goal_reached'] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titleRow(
          Icons.water_drop,
          amount != null
              ? '+$amount ${l.ml}'
              : '$total / $goal ${l.ml}',
          color: AppColors.water,
        ),
        const SizedBox(height: 8),
        _progress(total / goal, reached: reached, color: AppColors.water),
        const SizedBox(height: 4),
        Text(
          '$total / $goal ${l.ml}${reached ? ' · ${l.completed}' : ''}',
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _stepsCard(AppLocalizations l, Map<String, dynamic> r) {
    if (r['steps'] == null) {
      return _statCard(
        icon: Icons.directions_walk,
        value: '${r['goal'] ?? '—'}',
        subtitle: l.aiStepGoalSet,
      );
    }
    final steps = r['steps'] as int;
    final goal = (r['goal'] as int?) ?? 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titleRow(Icons.directions_walk, '$steps ${l.stepsUnit}'),
        const SizedBox(height: 8),
        _progress(steps / goal, reached: steps >= goal),
        const SizedBox(height: 4),
        Text(
          '${l.aiGoal}: $goal',
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _nutritionCard(AppLocalizations l, Map<String, dynamic> r) {
    if (r['date'] == null) {
      // set_macro_targets result
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titleRow(Icons.restaurant, l.aiMacroTargetsSet),
          const SizedBox(height: 6),
          _macroRow(l, r),
        ],
      );
    }
    final targets = (r['targets'] as Map?)?.cast<String, dynamic>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titleRow(
          Icons.restaurant,
          '${_num(r['calories'])} ${l.kcal}',
        ),
        const SizedBox(height: 6),
        _macroRow(l, r),
        if (targets != null) ...[
          const SizedBox(height: 8),
          _progress(
            ((r['calories'] as num?) ?? 0) /
                ((targets['calories'] as num?) ?? 1),
          ),
          const SizedBox(height: 4),
          Text(
            '${l.aiGoal}: ${_num(targets['calories'])} ${l.kcal}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }

  Widget _macroRow(AppLocalizations l, Map<String, dynamic> r) {
    return Text(
      '${l.proteinShort} ${_num(r['protein'])} · '
      '${l.carbsShort} ${_num(r['carbs'])} · '
      '${l.fatsShort} ${_num(r['fat'])}',
      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
    );
  }

  Widget _moodCard(AppLocalizations l, Map<String, dynamic> r) {
    final mood = (r['mood'] as int?) ?? 0;
    final sleep = r['sleep_hours'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titleRow(Icons.mood, l.aiMoodSleepLogged),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              Icon(
                i <= mood ? Icons.circle : Icons.circle_outlined,
                size: 10,
                color: i <= mood ? AppColors.accent : AppColors.border,
              ),
            const SizedBox(width: 10),
            const Icon(
              Icons.bedtime_outlined,
              size: 14,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 4),
            Text(
              '${_num(sleep)} ${l.hoursShort}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _weekCard(AppLocalizations l, Map<String, dynamic> r) {
    final start = r['start_date'] ?? r['week_start'] ?? '';
    final end = r['end_date'] ?? r['week_end'] ?? '';
    final created = r['week_created'] == true;
    final counts = <String>[];
    for (final key in ['nutrition', 'weights', 'steps']) {
      final list = r[key];
      if (list is List && list.isNotEmpty) counts.add('${list.length} $key');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titleRow(Icons.date_range, '$start → $end'),
        if (created || counts.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            created ? l.aiWeekCreated : counts.join(' · '),
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }

  Widget _weeksCard(AppLocalizations l, Map<String, dynamic> r) {
    final weeks = (r['weeks'] as List?) ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titleRow(Icons.calendar_view_week, l.fitness),
        const SizedBox(height: 6),
        for (final w in weeks.take(4))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text(
              '${w['start_date']} → ${w['end_date']}',
              style: const TextStyle(fontSize: 13),
            ),
          ),
        if (weeks.length > 4)
          Text(
            '+${weeks.length - 4}',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textTertiary,
            ),
          ),
      ],
    );
  }

  Widget _overviewCard(AppLocalizations l, Map<String, dynamic> r) {
    final water = (r['water'] as Map?)?.cast<String, dynamic>();
    final moodSleep = (r['mood_sleep'] as Map?)?.cast<String, dynamic>();
    final fitness = (r['fitness'] as Map?)?.cast<String, dynamic>();
    final rows = <Widget>[
      _overviewRow(
        Icons.check_circle_outline,
        '${r['habits_completed']}/${r['habits_total']} ${l.habits}',
      ),
    ];
    if (water != null) {
      rows.add(
        _overviewRow(
          Icons.water_drop_outlined,
          '${water['total_ml']} / ${water['goal_ml']} ${l.ml}',
        ),
      );
    }
    if (fitness != null) {
      if (fitness['weight_kg'] != null) {
        rows.add(
          _overviewRow(
            Icons.monitor_weight_outlined,
            '${_num(fitness['weight_kg'])} ${l.kg}',
          ),
        );
      }
      if (fitness['steps'] != null) {
        rows.add(
          _overviewRow(Icons.directions_walk, '${fitness['steps']} ${l.stepsUnit}'),
        );
      }
    }
    if (moodSleep != null) {
      rows.add(
        _overviewRow(
          Icons.bedtime_outlined,
          '${_num(moodSleep['sleep_hours'])} ${l.hoursShort} · ${l.aiMood} ${moodSleep['mood']}/5',
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titleRow(Icons.today, '${r['date']}'),
        const SizedBox(height: 6),
        ...rows,
      ],
    );
  }

  Widget _overviewRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  Widget _profileCard(AppLocalizations l, Map<String, dynamic> r) {
    final parts = <String>[
      if (r['name'] != null) '${r['name']}',
      if (r['age'] != null) '${r['age']}',
      if (r['height_cm'] != null) '${_num(r['height_cm'])} ${l.cm}',
      if (r['weight_kg'] != null) '${_num(r['weight_kg'])} ${l.kg}',
    ];
    return _titleRow(Icons.person_outline, parts.join(' · '));
  }

  Widget _genericCard(AppLocalizations l, Map<String, dynamic> r) {
    if (r['deleted'] == true) {
      return _titleRow(
        Icons.delete_outline,
        l.aiDeleted,
        color: AppColors.textSecondary,
      );
    }
    if (r.containsKey('json')) {
      return _titleRow(Icons.download_outlined, l.aiBackupExported);
    }
    final entries = r.entries
        .where((e) => e.value is num || e.value is bool || e.value is String)
        .take(4)
        .toList();
    if (entries.isEmpty) {
      return _titleRow(Icons.check_circle_outline, l.completed);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final e in entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: Text(
              '${e.key}: ${e.value}',
              style: const TextStyle(fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }
}
