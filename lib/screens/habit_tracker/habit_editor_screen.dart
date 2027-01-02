import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../l10n/app_localizations.dart';
import '../../models/habit.dart';
import '../../providers/habit_provider.dart';
import '../../services/notification_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/habit_icons.dart';
import '../../utils/number_input.dart';
import '../../widgets/ui.dart';

/// Adds a habit, or edits [habit].
class HabitEditorScreen extends StatefulWidget {
  final Habit? habit;

  const HabitEditorScreen({super.key, this.habit});

  @override
  State<HabitEditorScreen> createState() => _HabitEditorScreenState();
}

class _HabitEditorScreenState extends State<HabitEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.habit?.name);
  late final _target = TextEditingController(
    text: '${widget.habit?.target ?? 1}',
  );
  late final _unit = TextEditingController(text: widget.habit?.unit);
  late String _icon = widget.habit?.icon ?? '';
  late int _color = widget.habit?.color ?? 0;
  late int _weekdays = widget.habit?.weekdays ?? Habit.everyDay;
  late int _weeklyTarget = widget.habit?.weeklyTarget ?? 0;
  late int? _reminder = widget.habit?.reminderMinutes;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _unit.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final provider = context.read<HabitProvider>();
    final old = widget.habit;
    await provider.saveHabit(
      Habit(
        id: old?.id ?? const Uuid().v4(),
        name: _name.text.trim(),
        sortOrder:
            old?.sortOrder ??
            provider.habits.length + provider.archivedHabits.length,
        createdAt: old?.createdAt ?? DateTime.now(),
        icon: _icon,
        color: _color,
        weekdays: _weekdays,
        weeklyTarget: _weeklyTarget,
        target: parseWholeNumber(_target.text)!,
        unit: _unit.text.trim(),
        reminderMinutes: _reminder,
        archived: old?.archived ?? false,
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _pickReminder(bool on) async {
    if (!on) return setState(() => _reminder = null);
    final l = AppLocalizations.of(context);
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: (_reminder ?? 20 * 60) ~/ 60,
        minute: (_reminder ?? 0) % 60,
      ),
    );
    if (time == null || !mounted) return;
    if (!await NotificationService.instance.requestPermissions()) {
      if (mounted) showMessage(context, l.notificationsPermissionDenied);
      return;
    }
    if (mounted) setState(() => _reminder = time.hour * 60 + time.minute);
  }

  Future<void> _archive() async {
    final l = AppLocalizations.of(context);
    final provider = context.read<HabitProvider>();
    final habit = widget.habit!;
    await provider.saveHabit(habit.copyWith(archived: true));
    if (!mounted) return;
    showMessage(
      context,
      l.habitArchived(habit.name),
      onUndo: () => provider.saveHabit(habit),
    );
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final provider = context.read<HabitProvider>();
    final habit = widget.habit!;
    final sure = await confirmDelete(
      context,
      title: l.confirmDeleteHabit(habit.name),
      body: l.deleteHabitNote,
    );
    if (!sure) return;
    await provider.removeHabit(habit.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.habit == null ? l.newHabit : l.editHabit),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: FilledButton(onPressed: _save, child: Text(l.save)),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          children: [
            TextFormField(
              controller: _name,
              autofocus: widget.habit == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l.habitName),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? l.requiredField : null,
            ),
            SectionLabel(l.howOften),
            Row(
              children: [
                Expanded(
                  child: Choice(
                    label: l.onDays,
                    selected: _weeklyTarget == 0,
                    onTap: () => setState(() => _weeklyTarget = 0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Choice(
                    label: l.timesAWeek,
                    selected: _weeklyTarget > 0,
                    onTap: () => setState(
                      () =>
                          _weeklyTarget = _weeklyTarget > 0 ? _weeklyTarget : 3,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_weeklyTarget == 0)
              WeekdayPicker(
                value: _weekdays,
                onChanged: (v) => setState(() => _weekdays = v),
              )
            else
              Row(
                children: [
                  for (var n = 1; n <= 6; n++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Choice(
                          label: '$n',
                          semanticLabel: l.nTimesAWeek(n),
                          selected: _weeklyTarget == n,
                          onTap: () => setState(() => _weeklyTarget = n),
                        ),
                      ),
                    ),
                ],
              ),
            SectionLabel(l.dailyAmount),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _target,
                    keyboardType: TextInputType.number,
                    inputFormatters: [numberInputFormatter],
                    validator: positiveNumberValidator(l, whole: true),
                    decoration: InputDecoration(
                      helperText: l.amountHint,
                      helperMaxLines: 2,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _unit,
                    decoration: InputDecoration(
                      hintText: l.unit,
                      helperText: l.unitHint,
                      helperMaxLines: 2,
                    ),
                  ),
                ),
              ],
            ),
            SectionLabel(l.reminder),
            Panel.rows(
              children: [
                ItemRow(
                  icon: Icons.notifications_none,
                  title: _reminder == null
                      ? l.noReminder
                      : '${(_reminder! ~/ 60).toString().padLeft(2, '0')}:${(_reminder! % 60).toString().padLeft(2, '0')}',
                  onTap: () => _pickReminder(true),
                  trailing: Switch(
                    value: _reminder != null,
                    onChanged: _pickReminder,
                  ),
                ),
              ],
            ),
            SectionLabel(l.icon),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final MapEntry(:key, :value) in habitIcons.entries)
                  _Swatch(
                    selected: key == _icon || _icon.isEmpty && key == 'check',
                    label:
                        '${l.icon} ${habitIcons.keys.toList().indexOf(key) + 1}',
                    onTap: () => setState(() => _icon = key),
                    child: Icon(value, size: 22, color: habitColor(_color)),
                  ),
              ],
            ),
            SectionLabel(l.color),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, color) in habitColors.indexed)
                  _Swatch(
                    selected: _color == i,
                    label: l.colorNumber(i + 1),
                    onTap: () => setState(() => _color = i),
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            if (widget.habit != null) ...[
              const SizedBox(height: 32),
              Panel.rows(
                children: [
                  if (!widget.habit!.archived)
                    ItemRow(
                      icon: Icons.archive_outlined,
                      title: l.archive,
                      subtitle: l.archiveNote,
                      onTap: _archive,
                    ),
                  ItemRow(
                    icon: Icons.delete_outline,
                    title: l.deleteHabit,
                    onTap: _delete,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  final bool selected;
  final String label;
  final VoidCallback onTap;
  final Widget child;

  const _Swatch({
    required this.selected,
    required this.label,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: selected ? AppColors.textPrimary : Colors.transparent,
          width: 2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.square(dimension: 44, child: Center(child: child)),
      ),
    ),
  );
}
