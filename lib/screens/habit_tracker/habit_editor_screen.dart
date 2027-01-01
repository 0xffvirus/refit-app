import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../art/drawing.dart';
import '../../l10n/app_localizations.dart';
import '../../models/habit.dart';
import '../../pet/pet.dart';
import '../../pet/pet_view.dart';
import '../../providers/habit_provider.dart';
import '../../services/notification_service.dart';
import '../../utils/habit_icons.dart';
import '../../utils/world.dart';
import '../../widgets/ui.dart';
import '../../widgets/wheel.dart';
import '../recipes/recipe_bits.dart';
import '../today/ask_card.dart';
import 'habit_scene.dart';

enum HabitPage { what, much, days, when, look }

const _workDays = 31; // Sunday to Thursday

/// `17:30` from minutes after midnight.
String reminderTime(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutes % 60).toString().padLeft(2, '0')}';

/// How much, which days and when, in one line.
String habitPlan(AppLocalizations l, Habit habit) => [
  if (habit.target > 1 || habit.unit.isNotEmpty)
    l.amount(habit.target, habit.unit),
  l.habitDays(habit.weekdays, habit.weeklyTarget),
  if (habit.reminderMinutes case final at?) reminderTime(at),
].join(' · ');

/// Adds a habit one question at a time while he acts it out, or changes
/// [habit], which opens on the last page.
class HabitEditorScreen extends StatefulWidget {
  final Habit? habit;

  /// Where changing it starts.
  final HabitPage page;

  const HabitEditorScreen({super.key, this.habit, this.page = HabitPage.look});

  @override
  State<HabitEditorScreen> createState() => _HabitEditorScreenState();
}

class _HabitEditorScreenState extends State<HabitEditorScreen> {
  late Habit? _draft = widget.habit;
  late HabitPage _page = widget.habit == null ? HabitPage.what : widget.page;

  /// Where the sun stands when the time has not been set.
  late int _around = widget.habit?.reminderMinutes ?? 19 * 60;

  /// The ready-made habits have an amount or don't. An own one is asked.
  bool _asksAmount = true;
  bool _forward = true;
  bool _busy = false;
  bool _saved = false;
  Timer? _next;

  bool get _editing => widget.habit != null;
  bool get _calm => MediaQuery.disableAnimationsOf(context);

  List<HabitPage> get _pages => [
    for (final page in HabitPage.values)
      if (page != HabitPage.much || _asksAmount) page,
  ];

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  void _set(Habit habit) => setState(() => _draft = habit);

  void _go(HabitPage page) {
    _next?.cancel();
    setState(() {
      _forward = page.index > _page.index;
      _page = page;
    });
  }

  void _onward() => _go(_pages[_pages.indexOf(_page) + 1]);

  // ── What ──

  Habit _fresh(String name) {
    final habits = context.read<HabitProvider>();
    return Habit(
      id: const Uuid().v4(),
      name: name,
      sortOrder: habits.habits.length + habits.archivedHabits.length,
      createdAt: DateTime.now(),
      color: 1,
    );
  }

  /// He does it the moment it is chosen, and then the next thing is asked.
  void _choose(Habit habit, {required int around, required bool asksAmount}) {
    HapticFeedback.selectionClick();
    setState(() {
      _draft = habit;
      _around = around;
      _asksAmount = asksAmount;
    });
    _next?.cancel();
    _next = Timer(Duration(milliseconds: _calm ? 600 : 1050), _onward);
  }

  void _choosePreset(HabitPreset preset) => _choose(
    _fresh(AppLocalizations.of(context).presetName(preset.icon)).copyWith(
      icon: preset.icon,
      color: preset.color,
      target: preset.target,
      unit: preset.unit,
      weekdays: preset.weekdays,
    ),
    around: preset.around,
    asksAmount: preset.unit.isNotEmpty,
  );

  Future<void> _somethingElse() async {
    final l = AppLocalizations.of(context);
    _next?.cancel();
    final picked = await showSheet<Object>(
      context,
      Builder(
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InWorld(
              World.done,
              paint: false,
              child: BigButton(
                l.ownHabit,
                quiet: true,
                color: World.done.field,
                onPressed: () => Navigator.pop(sheet, true),
              ),
            ),
            const SizedBox(height: 10),
            Panel.rows(
              children: [
                for (final preset in habitPresets.skip(7))
                  ItemRow(
                    art: habitArt(preset.icon, ''),
                    title: l.presetName(preset.icon),
                    onTap: () => Navigator.pop(sheet, preset),
                  ),
              ],
            ),
          ],
        ),
      ),
      title: l.somethingElse,
    );
    if (!mounted || picked == null) return;
    if (picked is HabitPreset) return _choosePreset(picked);
    final name = await _askName('');
    if (name != null && mounted) {
      _choose(_fresh(name), around: 19 * 60, asksAmount: true);
    }
  }

  Future<String?> _askName(String name) => showSheet<String>(
    context,
    _NameSheet(name),
    title: AppLocalizations.of(context).whatIsIt,
  );

  Future<void> _rename() async {
    final name = await _askName(_draft!.name);
    if (name != null && mounted) _set(_draft!.copyWith(name: name));
  }

  // ── Saving ──

  Future<void> _save() async {
    final habit = _draft!;
    if (_busy) return;
    _busy = true;
    _next?.cancel();
    final l = AppLocalizations.of(context);
    final provider = context.read<HabitProvider>();
    final at = habit.reminderMinutes;
    if (at != null &&
        at != widget.habit?.reminderMinutes &&
        !await NotificationService.instance.requestPermissions()) {
      _busy = false;
      if (!mounted) return;
      showMessage(context, l.notificationsPermissionDenied);
      return _set(habit.copyWith(reminderMinutes: () => null));
    }
    await provider.saveHabit(habit);
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    setState(() => _saved = true);
  }

  // ── Looks ──

  World get _world {
    final draft = _draft;
    if (draft == null) return World.night;
    if (_page != HabitPage.when) return habitWorld(draft);
    return _sky(draft.reminderMinutes ?? _around);
  }

  /// The colour of the sky at that time.
  static World _sky(int minutes) => switch (minutes / 60) {
    < 6 || >= 19.75 => World.night,
    < 10 => World.calm,
    < 15 => World.water,
    < 17.25 => World.food,
    _ => World.wine,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final world = _world;
    final side = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: world.isDark && !_saved
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedContainer(
              duration: Duration(milliseconds: _calm ? 0 : 260),
              color: world.field,
              child: InWorld(
                world,
                paint: false,
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      _top(l, world),
                      Expanded(
                        child: ClipRect(
                          child: AnimatedSwitcher(
                            duration: Duration(milliseconds: _calm ? 0 : 380),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, a) {
                              final coming = child.key == ValueKey(_page);
                              return SlideTransition(
                                position: Tween(
                                  begin: Offset(
                                    (coming == _forward ? 1 : -1) * side,
                                    0,
                                  ),
                                  end: Offset.zero,
                                ).animate(a),
                                child: child,
                              );
                            },
                            child: KeyedSubtree(
                              key: ValueKey(_page),
                              child: _body(l),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_saved)
              _Saved(
                _draft!,
                changed: _editing,
                onDone: () => Navigator.pop(context),
              ),
          ],
        ),
      ),
    );
  }

  /// The way out, and what has been answered so far. An answer leads back to
  /// its question.
  Widget _top(AppLocalizations l, World world) {
    final draft = _draft;
    final pages = _pages;
    final at = pages.indexOf(_page);
    String answer(HabitPage page) => switch (page) {
      HabitPage.what => draft!.name,
      HabitPage.much =>
        draft!.unit.isEmpty && draft.target == 1
            ? l.unitName('')
            : l.amount(draft.target, draft.unit),
      HabitPage.days => l.habitDays(draft!.weekdays, draft.weeklyTarget),
      _ =>
        draft!.reminderMinutes == null
            ? l.anyTime
            : reminderTime(draft.reminderMinutes!),
    };
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 16, 8),
      child: Row(
        children: [
          TopIcon('close', l.close, () => Navigator.pop(context)),
          const SizedBox(width: 4),
          for (final (i, page) in pages.take(pages.length - 1).indexed) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              child: draft != null && (i < at || _editing) && i != at
                  ? Pressable(
                      label: answer(page),
                      radius: 12,
                      onTap: () => page == HabitPage.what && _editing
                          ? _rename()
                          : _go(page),
                      child: _segment(
                        world.ink,
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            answer(page),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: world.field,
                            ),
                          ),
                        ),
                      ),
                    )
                  : _segment(i == at ? world.deeper : world.deep, null),
            ),
          ],
        ],
      ),
    );
  }

  Widget _segment(Color color, Widget? child) => AnimatedContainer(
    duration: const Duration(milliseconds: 200),
    height: 44,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(12),
    ),
    child: child,
  );

  Widget _body(AppLocalizations l) {
    final draft = _draft;
    return switch (_page) {
      HabitPage.what => _what(l),
      HabitPage.much => _much(l, draft!),
      HabitPage.days => _DaysPage(draft!, onChanged: _set, footer: _footer(l)),
      HabitPage.when => _WhenPage(
        draft!,
        around: _around,
        onChanged: (at) => _set(draft.copyWith(reminderMinutes: () => at)),
        footer: _footer(
          l,
          onYes: () {
            if (draft.reminderMinutes == null) {
              _set(draft.copyWith(reminderMinutes: () => _around));
            }
            _onward();
          },
          other: l.anyTime,
          onOther: () {
            _set(draft.copyWith(reminderMinutes: () => null));
            _onward();
          },
        ),
      ),
      HabitPage.look => _look(l, draft!),
    };
  }

  Widget _footer(
    AppLocalizations l, {
    VoidCallback? onYes,
    String? other,
    VoidCallback? onOther,
  }) => _Answers(
    yes: l.next,
    onYes: onYes ?? _onward,
    other: other ?? l.saveNow,
    onOther: onOther ?? _save,
  );

  Widget _what(AppLocalizations l) {
    final draft = _draft;
    Widget tile(int i, String name, VoidCallback onTap) {
      final on = draft != null && i < 7 && draft.icon == habitPresets[i].icon;
      return Builder(
        builder: (context) {
          final world = World.of(context);
          const big = Radius.circular(26), small = Radius.circular(8);
          return Expanded(
            child: Pressable(
              label: name,
              selected: on,
              radius: 8,
              onTap: onTap,
              child: Container(
                height: 60,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: on
                      ? world.ink
                      : world.isDark
                      ? world.deeper
                      : world.field,
                  borderRadius: BorderRadiusDirectional.only(
                    topStart: i == 0 ? big : small,
                    topEnd: i == 1 ? big : small,
                    bottomStart: i == 6 ? big : small,
                    bottomEnd: i == 7 ? big : small,
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    name,
                    style: TextStyle(
                      fontSize: 24,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      color: on ? world.field : world.ink,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
    }

    final tiles = [
      for (final (i, preset) in habitPresets.take(7).indexed)
        tile(i, l.presetName(preset.icon), () => _choosePreset(preset)),
      tile(7, l.somethingElse, _somethingElse),
    ];
    return _Question(
      title: draft?.name ?? l.whatHabit,
      scene: HabitScene(draft, sun: true),
      child: Column(
        children: [
          for (var i = 0; i < 8; i += 2) ...[
            if (i > 0) const SizedBox(height: 3),
            Row(children: [tiles[i], const SizedBox(width: 3), tiles[i + 1]]),
          ],
        ],
      ),
    );
  }

  Widget _much(AppLocalizations l, Habit draft) {
    // A word typed in an earlier version stays, with a wheel of its own.
    final unit =
        habitUnits[draft.unit] ??
        (
          min: 1.0,
          max: max(40, draft.target * 2).toDouble(),
          step: 1.0,
          every: 5,
          start: draft.target,
        );
    final counted = draft.unit.isNotEmpty || draft.target > 1;
    return _Question(
      title: l.howMuch(draft.unit),
      scene: HabitScene(draft, sun: true),
      child: Column(
        children: [
          if (counted)
            Wheel(
              key: ValueKey(draft.unit),
              min: unit.min,
              max: max(unit.max, draft.target.toDouble()),
              step: unit.step,
              every: unit.every,
              value: draft.target.toDouble(),
              unit: l.unitWord(draft.target, draft.unit),
              label: l.amountLabel,
              onChanged: (v) => _set(_draft!.copyWith(target: v.round())),
            ),
          const SizedBox(height: 6),
          _Chips([
            for (final key in {
              ...habitUnits.keys,
              if (draft.unit.isNotEmpty) draft.unit,
              '',
            })
              (
                l.unitName(key),
                key == draft.unit && (key.isNotEmpty || !counted),
                () => _set(
                  draft.copyWith(
                    unit: key,
                    target: key.isEmpty
                        ? 1
                        : key == draft.unit
                        ? draft.target
                        : habitUnits[key]?.start ?? draft.target,
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          _footer(l),
        ],
      ),
    );
  }

  Widget _look(AppLocalizations l, Habit draft) {
    final sacred = isPrayer(draft.icon, draft.name);
    final art = habitArt(draft.icon, draft.name);
    final world = habitWorld(draft);
    final pictures = [
      art,
      for (final p in sacred ? prayerPictures : habitPictures)
        if (p != art) p,
    ];
    return _Question(
      title: l.likeThis,
      note: habitPlan(l, draft),
      scene: HabitScene(draft, sun: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (final (i, MapEntry(:key, :value))
                  in habitWorlds.entries.indexed) ...[
                if (i > 0) const SizedBox(width: 3),
                Expanded(
                  child: Pressable(
                    label: '${l.color}: ${l.colorName(key)}',
                    selected: value == world,
                    radius: 8,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _set(draft.copyWith(color: key));
                    },
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: value.field,
                        border: Border.all(
                          color: value == world ? world.ink : value.deep,
                          width: 2,
                        ),
                        borderRadius: BorderRadiusDirectional.horizontal(
                          start: Radius.circular(i == 0 ? 24 : 8),
                          end: Radius.circular(
                            i == habitWorlds.length - 1 ? 24 : 8,
                          ),
                        ),
                      ),
                      child: value == world
                          ? Center(
                              child: AppIcon(
                                'check',
                                size: 24,
                                color: value.ink,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 76,
            child: ListView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              children: [
                for (final (i, p) in pictures.indexed)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 4),
                    child: Pressable(
                      label: '${l.picture} ${i + 1}',
                      selected: p == art,
                      radius: 22,
                      onTap: p == art
                          ? null
                          : () {
                              HapticFeedback.selectionClick();
                              _set(draft.copyWith(icon: p));
                            },
                      child: Container(
                        width: 76,
                        height: 76,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p == art ? world.field : null,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: ObjectArt(p, size: 60),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          BigButton(_editing ? l.saveChanges : l.saveHabit, onPressed: _save),
        ],
      ),
    );
  }
}

/// A question, what he makes of it, and the ways to answer.
class _Question extends StatelessWidget {
  final String title;
  final String note;
  final Widget scene;
  final Widget child;

  const _Question({
    required this.title,
    this.note = '',
    required this.scene,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final arabic = AppLocalizations.of(context).isArabic;
    return LayoutBuilder(
      builder: (context, box) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: box.maxHeight * 0.24),
              child: FittedWords(
                title: title,
                note: note,
                size: arabic ? 50 : 62,
                arabic: arabic,
              ),
            ),
          ),
          Expanded(child: scene),
          // With large text the answers may need more than is left.
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: box.maxHeight * 0.74),
            child: ColoredBox(
              color: World.of(context).deep,
              child: SingleChildScrollView(
                clipBehavior: Clip.none,
                padding: EdgeInsets.fromLTRB(16, 0, 16, _below(context)),
                child: child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

double _below(BuildContext context) =>
    max(16, MediaQuery.paddingOf(context).bottom);

/// The main answer, and a quieter one before it.
class _Answers extends StatelessWidget {
  final String yes, other;
  final VoidCallback onYes, onOther;

  const _Answers({
    required this.yes,
    required this.onYes,
    required this.other,
    required this.onOther,
  });

  @override
  Widget build(BuildContext context) {
    final world = World.of(context);
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: BigButton(
            other,
            quiet: true,
            color: world.isDark ? world.deeper : world.field,
            onPressed: onOther,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(flex: 3, child: BigButton(yes, onPressed: onYes)),
      ],
    );
  }
}

/// Choices beside each other that scroll when they don't fit.
class _Chips extends StatelessWidget {
  final List<(String label, bool on, VoidCallback onTap)> options;

  const _Chips(this.options);

  @override
  Widget build(BuildContext context) {
    final world = World.of(context);
    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          children: [
            for (final (i, (label, on, onTap)) in options.indexed) ...[
              if (i > 0) const SizedBox(width: 4),
              Pressable(
                label: label,
                selected: on,
                radius: 18,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onTap();
                },
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  decoration: BoxDecoration(
                    color: on
                        ? world.ink
                        : world.isDark
                        ? world.deeper
                        : world.field,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 19,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        color: on ? world.field : world.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NameSheet extends StatefulWidget {
  final String name;

  const _NameSheet(this.name);

  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  late final _name = TextEditingController(text: widget.name);
  bool _missing = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _use() {
    final name = _name.text.trim();
    if (name.isEmpty) return setState(() => _missing = true);
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: l.inAFewWords,
            hintText: l.ownHabitHint,
            errorText: _missing ? l.requiredField : null,
          ),
          onSubmitted: (_) => _use(),
        ),
        const SizedBox(height: 12),
        InWorld(
          World.done,
          paint: false,
          child: BigButton(
            l.useThis,
            quiet: true,
            color: World.done.field,
            onPressed: _use,
          ),
        ),
      ],
    );
  }
}

/// He stands on the week and jumps to the day that is touched.
class _DaysPage extends StatefulWidget {
  final Habit habit;
  final ValueChanged<Habit> onChanged;
  final Widget footer;

  const _DaysPage(this.habit, {required this.onChanged, required this.footer});

  @override
  State<_DaysPage> createState() => _DaysPageState();
}

class _DaysPageState extends State<_DaysPage>
    with SingleTickerProviderStateMixin {
  late final _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  )..addListener(_step);
  late final _pet = Pet(x: 0, y: 0, shadow: false);

  /// The day he stands on, and where he came from.
  late int _at = _lastOf(widget.habit);
  Offset? _from;
  Offset _to = Offset.zero;

  bool get _sacred => isPrayer(widget.habit.icon, widget.habit.name);

  bool _up(int d) => widget.habit.isWeekly
      ? d < widget.habit.weeklyTarget
      : widget.habit.weekdays & (1 << d) != 0;

  static int _lastOf(Habit habit) => habit.isWeekly
      ? habit.weeklyTarget - 1
      : habit.weekdays & (1 << 3) != 0
      ? 3
      : List.generate(
          7,
          (d) => 6 - d,
        ).firstWhere((d) => habit.weekdays & (1 << d) != 0, orElse: () => 3);

  @override
  void initState() {
    super.initState();
    actOut(_pet, widget.habit);
  }

  @override
  void dispose() {
    _move.dispose();
    _pet.dispose();
    super.dispose();
  }

  void _step() {
    final p = Offset.lerp(
      _from ?? _to,
      _to,
      Curves.easeInOut.transform(_move.value),
    )!;
    _pet
      ..x = p.dx
      ..y = p.dy;
  }

  void _jump(int day) {
    _at = day;
    _from = Offset(_pet.x, _pet.y);
    if (!MediaQuery.disableAnimationsOf(context)) {
      _pet.act(PetAct.hop);
      _move.forward(from: 0);
    }
  }

  void _tap(int d) {
    final habit = widget.habit;
    final was = habit.isWeekly ? 0 : habit.weekdays;
    final next = was ^ (1 << d);
    HapticFeedback.selectionClick();
    _jump(d);
    // At least one day stays.
    if (next != 0) {
      widget.onChanged(habit.copyWith(weekdays: next, weeklyTarget: 0));
    }
  }

  void _useDays(int weekdays) {
    final habit = widget.habit.copyWith(weekdays: weekdays, weeklyTarget: 0);
    _jump(_lastOf(habit));
    widget.onChanged(habit);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final habit = widget.habit;
    final world = World.of(context);
    return _Question(
      title: l.whichDays,
      note: l.habitDays(habit.weekdays, habit.weeklyTarget),
      scene: LayoutBuilder(
        builder: (context, box) {
          final high = min(132.0, box.maxHeight * 0.42);
          final low = high * 0.52;
          final column = (box.maxWidth - 32) / 7;
          _pet.scale = min(0.84, (box.maxHeight - high) / 285);
          // At the end of the week he looks back, so his nose stays on.
          _pet.flip = _at > 4;
          _to = Offset(
            16 + (_at + 0.5) * column,
            box.maxHeight - (_up(_at) ? high : low) + 2,
          );
          // Jumping, he is on his way there already.
          if (_move.isAnimating) {
            _from ??= _to;
          } else {
            _pet
              ..x = _to.dx
              ..y = _to.dy;
          }
          return Stack(
            clipBehavior: Clip.none,
            children: [
              if (_sacred)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  bottom: high - 6,
                  child: HabitScene(habit),
                )
              else
                Positioned.fill(child: IgnorePointer(child: PetView(_pet))),
              if (_sacred)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: -1,
                  height: high - 4,
                  child: ColoredBox(color: world.deep),
                ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 0,
                height: high,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var d = 0; d < 7; d++)
                      Expanded(
                        child: _Bar(
                          l.weekdaysShort[d],
                          label: l.weekdays[d],
                          up: _up(d),
                          chosen: !habit.isWeekly && _up(d),
                          height: _up(d) ? high : low,
                          onTap: () => _tap(d),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          _Chips([
            (
              l.everyDay,
              !habit.isWeekly && habit.weekdays == Habit.everyDay,
              () => _useDays(Habit.everyDay),
            ),
            (
              l.workDays,
              !habit.isWeekly && habit.weekdays == _workDays,
              () => _useDays(_workDays),
            ),
            (
              // Once more is one more, up to six.
              habit.isWeekly ? l.nTimesAWeek(habit.weeklyTarget) : l.timesAWeek,
              habit.isWeekly,
              () {
                final n = habit.isWeekly ? habit.weeklyTarget % 6 + 1 : 3;
                _jump(n - 1);
                widget.onChanged(habit.copyWith(weeklyTarget: n));
              },
            ),
          ]),
          const SizedBox(height: 12),
          widget.footer,
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final String name, label;
  final bool up, chosen;
  final double height;
  final VoidCallback onTap;

  const _Bar(
    this.name, {
    required this.label,
    required this.up,
    required this.chosen,
    required this.height,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final world = World.of(context);
    return Semantics(
      button: true,
      label: label,
      selected: chosen,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: Duration(
            milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 300,
          ),
          curve: Curves.easeOutBack,
          height: height,
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 12),
          alignment: Alignment.bottomCenter,
          decoration: BoxDecoration(
            color: up ? world.ink : world.deep,
            borderRadius: BorderRadius.circular(10),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              name,
              style: TextStyle(
                fontSize: 18,
                height: 1.25,
                fontWeight: FontWeight.w800,
                color: up ? world.field : world.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The day as an arc: the sun is dragged to the hour.
class _WhenPage extends StatefulWidget {
  final Habit habit;
  final int around;
  final ValueChanged<int> onChanged;
  final Widget footer;

  const _WhenPage(
    this.habit, {
    required this.around,
    required this.onChanged,
    required this.footer,
  });

  @override
  State<_WhenPage> createState() => _WhenPageState();
}

class _WhenPageState extends State<_WhenPage> {
  static const _first = 4 * 60, _last = 24 * 60, _step = 15;

  late final _pet = Pet(x: 120, y: 268, scale: 0.6, instead: null);

  /// Where the finger is, between two quarters of an hour.
  double? _dragged;

  int get _at => widget.habit.reminderMinutes ?? widget.around;
  bool get _sacred => isPrayer(widget.habit.icon, widget.habit.name);

  @override
  void initState() {
    super.initState();
    _pet.be(Habitually.sit);
  }

  @override
  void dispose() {
    _pet.dispose();
    super.dispose();
  }

  void _set(double minutes) {
    final at = (minutes.clamp(_first, _last - _step) / _step).round() * _step;
    if (at == _at) return;
    HapticFeedback.selectionClick();
    widget.onChanged(at);
  }

  /// A point on the arc for a share of the day, in a box [w] by [h].
  static Offset _spot(double t, double w, double h) =>
      Offset(46 + t * (w - 92), h * 0.66 - sin(t * pi) * (h * 0.66 - 44));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final world = World.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final at = _at;
    final night = at < 6 * 60 || at >= 18 * 60;
    return _Question(
      title: l.whatTime,
      scene: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth, h = box.maxHeight;
          final spot = _spot((at - _first) / (_last - _first), w, h);
          final k = min(w / 390, h / 330);
          _pet
            ..x = w / 2
            ..y = h - 18 * k
            ..scale = 0.62 * k;
          if (!_sacred) _pet.look(_dragged == null ? null : spot);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _ArcPainter(world, mirror: rtl)),
              ),
              if (_sacred)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: h * 0.54,
                  child: HabitScene(widget.habit),
                )
              else
                Positioned.fill(child: IgnorePointer(child: PetView(_pet))),
              PositionedDirectional(
                start: spot.dx - 44,
                top: spot.dy - 44,
                child: Semantics(
                  slider: true,
                  label: l.whatTime,
                  value: '${reminderTime(at)}, ${l.partOfDay(at ~/ 60)}',
                  increasedValue: reminderTime(min(at + _step, _last - _step)),
                  decreasedValue: reminderTime(max(at - _step, _first)),
                  onIncrease: () => _set(at + _step * 1.0),
                  onDecrease: () => _set(at - _step * 1.0),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (_) =>
                        setState(() => _dragged = at.toDouble()),
                    onHorizontalDragUpdate: (d) {
                      _dragged =
                          (_dragged! +
                                  d.delta.dx *
                                      (rtl ? -1 : 1) /
                                      (w - 92) *
                                      (_last - _first))
                              .clamp(_first, _last)
                              .toDouble();
                      _set(_dragged!);
                    },
                    onHorizontalDragEnd: (_) => setState(() => _dragged = null),
                    onHorizontalDragCancel: () =>
                        setState(() => _dragged = null),
                    child: ObjectArt(night ? 'moon' : 'sun', size: 88),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      reminderTime(at),
                      style: const TextStyle(
                        fontSize: 70,
                        height: 1,
                        letterSpacing: -3,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      l.partOfDay(at ~/ 60),
                      style: const TextStyle(
                        fontSize: 22,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          widget.footer,
        ],
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final World world;
  final bool mirror;

  const _ArcPainter(this.world, {required this.mirror});

  @override
  void paint(Canvas canvas, Size size) {
    HabitGround(world, 44, mirror: mirror).paint(canvas, size);
    Offset at(double t) =>
        _WhenPageState._spot(mirror ? 1 - t : t, size.width, size.height);
    final arc = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i <= 40; i++) {
      arc.lineTo(at(i / 40).dx, at(i / 40).dy);
    }
    canvas.drawPath(
      arc,
      Paint()
        ..color = world.deep
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (final hour in const [6, 9, 12, 15, 18, 21]) {
      canvas.drawCircle(at((hour - 4) / 20), 7, Paint()..color = world.deeper);
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.world != world || old.mirror != mirror;
}

/// The whole screen says that it is saved, and then leaves by itself.
class _Saved extends StatefulWidget {
  final Habit habit;
  final bool changed;
  final VoidCallback onDone;

  const _Saved(this.habit, {required this.changed, required this.onDone});

  @override
  State<_Saved> createState() => _SavedState();
}

class _SavedState extends State<_Saved> {
  late final Timer _leave = Timer(
    const Duration(milliseconds: 1900),
    widget.onDone,
  );

  @override
  void initState() {
    super.initState();
    _leave;
  }

  @override
  void dispose() {
    _leave.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final habit = widget.habit;
    final world = isPrayer(habit.icon, habit.name) ? World.calm : World.done;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(
        milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 480,
      ),
      curve: Curves.easeInOutCubic,
      builder: (context, t, child) =>
          ClipPath(clipper: _Circle(t), child: child),
      child: GestureDetector(
        onTap: () {
          // Once, whoever is first.
          if (_leave.isActive) {
            _leave.cancel();
            widget.onDone();
          }
        },
        child: InWorld(
          world,
          child: SafeArea(
            bottom: false,
            child: Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.only(top: 56),
                child: _Question(
                  title: widget.changed ? l.changed : l.itsYours,
                  note: '${habit.name}\n${habitPlan(l, habit)}',
                  scene: HabitScene(habit, cheer: true),
                  child: const SizedBox(width: double.infinity, height: 90),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Circle extends CustomClipper<Path> {
  final double t;

  const _Circle(this.t);

  @override
  Path getClip(Size size) => Path()
    ..addOval(
      Rect.fromCircle(
        center: Offset(size.width / 2, size.height - 70),
        radius: t * (size.height + size.width / 2),
      ),
    );

  @override
  bool shouldReclip(_Circle old) => old.t != t;
}
