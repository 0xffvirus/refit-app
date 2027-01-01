import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/habit_provider.dart';
import '../../services/fasting_service.dart';
import '../../services/tutorial_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/dates.dart';
import '../../utils/habit_icons.dart';
import '../../widgets/habit_row.dart';
import '../../widgets/tutorial/tutorial_steps.dart';
import '../../widgets/ui.dart';
import '../../l10n/app_localizations.dart';
import 'habit_stats_screen.dart';
import 'mood_sleep_screen.dart';
import 'habit_editor_screen.dart';

class HabitGridScreen extends StatefulWidget {
  final DateTime Function() clock;

  const HabitGridScreen({super.key, this.clock = DateTime.now});

  @override
  State<HabitGridScreen> createState() => _HabitGridScreenState();
}

class _HabitGridScreenState extends State<HabitGridScreen>
    with WidgetsBindingObserver {
  late DateTime _selectedDate = _today;
  DateTime get _today => FastingService.instance.dayOf(widget.clock());
  // The day the screen last treated as today.
  late DateTime _knownToday = _selectedDate;

  final _fabKey = GlobalKey();
  final _actionsKey = GlobalKey();
  final _firstHabitKey = GlobalKey();

  bool _firstVisitShown = false;
  bool _firstVisitComplete = false;
  bool _deferredShown = false;
  int _lastHabitCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() {
      if (!mounted) return;
      final provider = context.read<HabitProvider>();
      _syncProviderMonth(provider);
      provider.initialize();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      TutorialService.instance.onTabEntered(TabId.habits);
    });
    TutorialService.instance.pendingTab.addListener(_onPendingTab);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    TutorialService.instance.pendingTab.removeListener(_onPendingTab);
    super.dispose();
  }

  /// The app may come back on a later day than it left.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final now = _today;
    if (state != AppLifecycleState.resumed || isSameDay(_knownToday, now)) {
      return;
    }
    final followsToday = isSameDay(_selectedDate, _knownToday);
    final provider = context.read<HabitProvider>();
    setState(() {
      _knownToday = now;
      if (followsToday) _selectedDate = now;
    });
    _syncProviderMonth(provider);
    provider.initialize(); // Streaks are counted back from today.
  }

  void _onPendingTab() {
    if (TutorialService.instance.pendingTab.value != TabId.habits) return;
    if (!mounted || _firstVisitShown) return;
    _firstVisitShown = true;
    TutorialService.instance.clearPending(TabId.habits);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _showFirstVisitTour();
    });
  }

  void _showFirstVisitTour() {
    showCoachMarks(
      context: context,
      targets: habitsFirstVisitTargets(
        context: context,
        fabKey: _fabKey,
        actionsKey: _actionsKey,
      ),
      onSeen: () async {
        // First-visit tour genuinely finished or skipped. Mark the tab as
        // seen immediately so the app never re-shows this tour on restart.
        // The deferred habit-card tip is in-memory-gated and fires as a
        // bonus tip once habits exist in the current session.
        _firstVisitComplete = true;
        await TutorialService.instance.markSeen(TabId.habits);
        _maybeStartDeferred();
      },
    );
  }

  void _maybeStartDeferred() {
    if (!_firstVisitComplete || _deferredShown) return;
    final provider = context.read<HabitProvider>();
    if (provider.habits.isNotEmpty) {
      _showDeferredTour();
    }
    // Else: didChangeDependencies catches the transition when the user
    // adds their first habit.
  }

  void _showDeferredTour() {
    if (_deferredShown) return;
    _deferredShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      showCoachMarks(
        context: context,
        targets: habitsDeferredTargets(
          context: context,
          habitCardKey: _firstHabitKey,
        ),
        onSeen: () {
          // Bonus tip — flag already set in first-visit onSeen. Nothing
          // more to persist.
        },
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final count = context.watch<HabitProvider>().habits.length;
    if (count > 0 &&
        _lastHabitCount == 0 &&
        _firstVisitComplete &&
        !_deferredShown) {
      _showDeferredTour();
    }
    _lastHabitCount = count;
  }

  void _select(DateTime date) {
    setState(() => _selectedDate = date);
    _syncProviderMonth(context.read<HabitProvider>());
  }

  void _syncProviderMonth(HabitProvider provider) {
    if (provider.selectedYear != _selectedDate.year ||
        provider.selectedMonth != _selectedDate.month) {
      provider.setMonth(_selectedDate.year, _selectedDate.month);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();
    final l = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.habitTracking),
        actions: [
          Row(
            key: _actionsKey,
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.mood_outlined, size: 22),
                tooltip: l.moodAndSleep,
                onPressed: () =>
                    open(context, MoodSleepScreen(selectedDate: _selectedDate)),
              ),
              IconButton(
                icon: const Icon(Icons.calendar_month_outlined, size: 22),
                tooltip: l.statistics,
                onPressed: () => open(context, const HabitStatsScreen()),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          _dateStrip(provider),
          Expanded(child: _list(provider)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: _fabKey,
        tooltip: l.newHabit,
        onPressed: () => open(context, const HabitEditorScreen()),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _dateStrip(HabitProvider provider) {
    final l = AppLocalizations.of(context);
    final sunday = sundayOf(_selectedDate);
    final isToday = isSameDay(_selectedDate, _today);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, size: 22),
                tooltip: l.previousWeek,
                onPressed: () => _select(addDays(sunday, -1)),
              ),
              Expanded(
                child: TextButton(
                  onPressed: isToday ? null : () => _select(_today),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    disabledForegroundColor: AppColors.textPrimary,
                  ),
                  child: Text(isToday ? l.today : l.shortDate(_selectedDate)),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right, size: 22),
                tooltip: l.followingWeek,
                onPressed: () => _select(addDays(sunday, 7)),
              ),
            ],
          ),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(child: _day(provider, addDays(sunday, i))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _day(HabitProvider provider, DateTime date) {
    final l = AppLocalizations.of(context);
    final selected = isSameDay(date, _selectedDate);
    final planned = provider.habitsFor(date).length;
    final done = provider.completedCountForDate(date);
    final share = planned == 0 ? 0.0 : done / planned;
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${l.weekdays[date.weekday % 7]} ${date.day}, '
          '${l.doneOf(done, planned)}',
      excludeSemantics: true,
      onTap: () => _select(date),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: selected ? AppColors.surfaceLight : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _select(date),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l.weekdaysShort[date.weekday % 7],
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox.square(
                    dimension: 36,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: share,
                          strokeWidth: 2,
                          backgroundColor: AppColors.border,
                        ),
                        Center(
                          child: Text(
                            '${date.day}',
                            style: TextStyle(
                              fontWeight: isSameDay(date, _today)
                                  ? FontWeight.w800
                                  : FontWeight.w400,
                              color: isSameDay(date, _today)
                                  ? AppColors.accent
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _list(HabitProvider provider) {
    final l = AppLocalizations.of(context);
    final habits = provider.habits;
    final due = {for (final h in provider.habitsFor(_selectedDate)) h.id};
    final archived = provider.archivedHabits;
    final footer = archived.isEmpty
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionLabel(l.archived),
              Panel.rows(
                children: [
                  for (final habit in archived)
                    ItemRow(
                      icon: habitIcon(habit.icon),
                      title: habit.name,
                      trailing: TextButton(
                        onPressed: () =>
                            provider.saveHabit(habit.copyWith(archived: false)),
                        child: Text(l.restore),
                      ),
                      onTap: () =>
                          open(context, HabitEditorScreen(habit: habit)),
                    ),
                ],
              ),
            ],
          );
    const padding = EdgeInsets.fromLTRB(16, 0, 16, 96);

    if (habits.isEmpty) {
      return ListView(
        padding: padding,
        children: [
          SectionLabel(l.pickToStart),
          HabitIdeas(onOwn: () => open(context, const HabitEditorScreen())),
          ?footer,
        ],
      );
    }

    return ReorderableListView.builder(
      padding: padding,
      itemCount: habits.length,
      onReorderItem: provider.reorderHabits,
      proxyDecorator: (child, _, _) => Material(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
      footer: footer,
      itemBuilder: (ctx, i) {
        final habit = habits[i];
        final row = HabitRow(
          key: i == 0 ? _firstHabitKey : null,
          habit: habit,
          date: _selectedDate,
          onEdit: () => open(context, HabitEditorScreen(habit: habit)),
        );
        return Padding(
          key: ValueKey(habit.id),
          padding: const EdgeInsets.only(bottom: 4),
          child: Panel(
            padding: EdgeInsets.zero,
            // A day off can still be ticked; it just isn't expected.
            child: due.contains(habit.id)
                ? row
                : Opacity(opacity: .5, child: row),
          ),
        );
      },
    );
  }
}
