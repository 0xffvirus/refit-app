import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'l10n/app_localizations.dart';
import 'providers/habit_provider.dart';
import 'providers/fitness_provider.dart';
import 'providers/food_provider.dart';
import 'providers/recipe_provider.dart';
import 'providers/water_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/workout_provider.dart';
import 'screens/workout/workout_tab.dart';
import 'screens/food/add_food_screen.dart';
import 'screens/food/food_diary_screen.dart';
import 'screens/workout/live_screen.dart';
import 'screens/habit_tracker/habit_grid_screen.dart';
import 'screens/progress/progress_screen.dart';
import 'screens/tell/tell_screen.dart';
import 'screens/today/today_screen.dart';
import 'screens/water_tracker/water_tracking_screen.dart';
import 'models/user_profile.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/opening.dart';
import 'screens/usage_question.dart';
import 'services/app_lock_service.dart';
import 'services/database_service.dart';
import 'services/fasting_service.dart';
import 'services/sounds.dart';
import 'services/widget_service.dart';
import 'services/health_service.dart';
import 'services/live_activity.dart';
import 'services/notification_service.dart';
import 'services/parts.dart';
import 'services/people.dart';
import 'services/pet_service.dart';
import 'services/plus_service.dart';
import 'services/usage.dart';
import 'utils/app_theme.dart';
import 'utils/dates.dart';
import 'utils/world.dart';
import 'widgets/app_lock_gate.dart';
import 'widgets/dock.dart';
import 'widgets/ui.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // A button on the lock screen can start the app: until a workout is open,
  // the answer is no. With nobody listening it would wait for the next one.
  LiveActivity.instance.listen(null);
  await initializeDateFormatting('ar');
  await initializeDateFormatting('en');
  await WidgetService.initialize();
  // Reminders depend on the fasting times, and both on what is hidden.
  await Parts.instance.load();
  await FastingService.instance.load();
  await NotificationService.instance.initialize();
  await AppLockService.instance.initialize();
  await PetService.instance.load();
  await Sounds.load();
  await People.instance.load();
  final savedLocale = await LocaleProvider.getSavedLocale();
  await LocaleProvider.loadUnits();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  // The store can be slow or offline, and nothing else needs it.
  unawaited(PlusService.instance.initialize());
  startApp(savedLocale);
}

/// Also called when everything was deleted: with a new key, nothing of what
/// was loaded is left.
void startApp(Locale locale) =>
    runApp(HabitGameApp(key: UniqueKey(), initialLocale: locale));

class HabitGameApp extends StatelessWidget {
  final Locale initialLocale;

  const HabitGameApp({super.key, required this.initialLocale});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => HabitProvider()),
        ChangeNotifierProvider(create: (_) => FitnessProvider()),
        ChangeNotifierProvider(create: (_) => WaterProvider()),
        ChangeNotifierProvider(create: (_) => FoodProvider()),
        ChangeNotifierProvider(create: (_) => RecipeProvider()),
        ChangeNotifierProvider(create: (_) => WorkoutProvider()),
        ChangeNotifierProvider.value(value: FastingService.instance),
        ChangeNotifierProvider.value(value: PetService.instance),
        ChangeNotifierProvider.value(value: Parts.instance),
        ChangeNotifierProvider.value(value: PlusService.instance),
        ChangeNotifierProvider(create: (_) => LocaleProvider(initialLocale)),
      ],
      child: Consumer<LocaleProvider>(
        builder: (context, localeProvider, _) {
          return MaterialApp(
            onGenerateTitle: (context) => AppLocalizations.of(context).appName,
            debugShowCheckedModeBanner: false,
            locale: localeProvider.locale,
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.dark(isArabic: localeProvider.isArabic),
            darkTheme: AppTheme.dark(isArabic: localeProvider.isArabic),
            themeMode: ThemeMode.dark,
            builder: (context, child) {
              return Directionality(
                textDirection: localeProvider.textDirection,
                child: AppLockGate(child: child!),
              );
            },
            home: const _StartupGate(),
          );
        },
      ),
    );
  }
}

/// Plays the opening, then decides between onboarding and the main shell. The profile future is
/// cached in state so locale changes (which rebuild [MaterialApp]) don't
/// re-query the database, and a failed open shows a retry instead of an
/// endless spinner.
class _StartupGate extends StatefulWidget {
  const _StartupGate();

  @override
  State<_StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<_StartupGate> {
  late Future<UserProfile> _profile = DatabaseService().fetchUserProfile();
  bool _opening = true;
  final _opened = Completer<void>();

  void _retry() {
    setState(() => _profile = DatabaseService().fetchUserProfile());
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        _app(),
        if (_opening && !MediaQuery.disableAnimationsOf(context))
          Opening(
            ready: _profile,
            onDone: () {
              _opened.complete();
              setState(() => _opening = false);
            },
          ),
      ],
    );
  }

  Widget _app() {
    return FutureBuilder<UserProfile>(
      future: _profile,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final l = AppLocalizations.of(context);
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(height: 16),
                    Text(l.startupLoadFailed, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: _retry, child: Text(l.retry)),
                  ],
                ),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (!snapshot.data!.onboardingSeen) {
          return const OnboardingScreen();
        }
        return MainShell(
          opened: _opening && !MediaQuery.disableAnimationsOf(context)
              ? _opened.future
              : null,
        );
      },
    );
  }
}

class MainShell extends StatefulWidget {
  /// When nothing covers it any more. Null when nothing does.
  final Future<void>? opened;

  const MainShell({super.key, this.opened});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  /// The world that shows behind the dock on Home.
  final _under = ValueNotifier(World.night);

  /// The same on Progress.
  final _underProgress = ValueNotifier(World.move);

  late final _screens = [
    TodayScreen(under: _under),
    const FoodDiaryScreen(),
    const WorkoutTab(),
    ProgressScreen(under: _underProgress),
  ];

  late final _habits = context.read<HabitProvider>();
  late final _fitness = context.read<FitnessProvider>();
  late final _water = context.read<WaterProvider>();
  late final _food = context.read<FoodProvider>();

  /// Which of [_screens] is open.
  int _index = 0;
  late DateTime _day = _food.today;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _water.addListener(_onWater);
    for (final shown in [_water, _habits, _food]) {
      shown.addListener(_showSoon);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    unawaited(_countUse());
    context.read<WorkoutProvider>().load();
    unawaited(_loadRecipes(context.read<RecipeProvider>()));
    unawaited(
      _fitness.tidyPhotos().catchError(
        (Object e) => debugPrint('Progress photos not tidied: $e'),
      ),
    );
    await Future.wait([
      _habits.initialize(),
      _fitness.initialize(),
      _fitness.loadHealthWorkouts(),
      _water.initialize(),
      _food.load(),
    ]);
    await _syncWidgets(art: true);
    await _syncHealth();
    await _syncPeople();
  }

  Future<void> _countUse() async {
    await Usage.instance.count(Used.app);
    unawaited(Usage.instance.send());
    await widget.opened;
    if (mounted) await askToCount(context);
  }

  Timer? _soon;

  /// The widgets follow what is logged, a moment later.
  void _showSoon() {
    _soon?.cancel();
    if (Platform.isIOS || Platform.isAndroid) {
      _soon = Timer(const Duration(seconds: 1), () => _syncWidgets(art: true));
    }
  }

  Future<void> _syncWidgets({bool art = false}) async {
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    if (art) unawaited(LiveActivity.instance.followFast(arabic: l.isArabic));
    await WidgetService.sync(
      habits: _habits,
      water: _water,
      food: _food,
      l: l,
      art: art,
    );
  }

  Future<void> _loadRecipes(RecipeProvider recipes) async {
    await recipes.load();
    try {
      await recipes.tidy();
    } catch (e) {
      debugPrint('Recipe photos not tidied: $e');
    }
  }

  Future<void> _syncHealth() async {
    try {
      if (!await HealthService().isEnabled) return;
      await _fitness.syncHealthData();
      await _habits.initialize(); // sleep lives with the daily logs
    } catch (e) {
      debugPrint('Health sync failed: $e');
    }
  }

  DateTime? _peopleAt;

  /// Brings letters, and the coach up to date. Not more than every few
  /// minutes.
  Future<void> _syncPeople() async {
    final now = DateTime.now();
    if (_peopleAt case final at? when now.difference(at).inMinutes < 3) return;
    _peopleAt = now;
    try {
      await People.instance.sync();
    } on PeopleException {
      _peopleAt = null; // offline: the next time will do
    }
  }

  /// [WaterProvider] knows when a new day starts, at midnight or, while
  /// fasting, at dawn. The rest follows it.
  void _onWater() {
    final today = _food.today;
    if (isSameDay(today, _day)) return;
    _day = today;
    _habits.initialize();
    _food.load();
    _fitness.initialize();
  }

  @override
  void dispose() {
    _water.removeListener(_onWater);
    for (final shown in [_water, _habits, _food]) {
      shown.removeListener(_showSoon);
    }
    _soon?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _under.dispose();
    _underProgress.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      _syncWidgets();
      _syncPeople();
      Usage.instance.send();
    }
    if (state == AppLifecycleState.resumed) {
      Usage.instance.count(Used.app);
      // The day may have rolled over while the app was in the background.
      _water.refreshForToday().then((_) => _syncWidgets(art: true));
      _fitness.initialize();
      NotificationService.instance.refresh();
      _syncHealth().then((_) => _syncPeople());
    }
  }

  void _select(int index) {
    if (index != _index) {
      // Home shows the same diary, so it goes back to today.
      if (_index == 1) _food.setDate(null);
      Sounds.play(Sound.tap);
      setState(() => _index = index);
      if (index > 0) {
        Usage.instance.count(
          const [Used.food, Used.workout, Used.progress][index - 1],
        );
      }
    }
  }

  Future<void> _drop(Drop drop) async {
    final part = switch (drop) {
      Drop.water => Used.addWater,
      Drop.food => Used.addFood,
      Drop.habit => Used.addHabit,
      Drop.workout => Used.addWorkout,
      Drop.tell => null, // counted when he is told something
    };
    if (part != null) unawaited(Usage.instance.count(part));
    switch (drop) {
      case Drop.water:
        open(context, const WaterTrackingScreen());
      case Drop.food:
        open(context, const AddFoodScreen());
      case Drop.tell:
        open(context, const TellScreen());
      case Drop.habit:
        open(context, const HabitGridScreen());
      case Drop.workout:
        await openWorkout(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final parts = context.watch<Parts>();
    // The tab that was open may have been hidden in the settings.
    final open = switch (_index) {
      1 => parts.shows(AppPart.food),
      2 => parts.shows(AppPart.workout),
      3 => parts.hasProgress,
      _ => true,
    };
    if (!open) _index = 0;
    return Scaffold(
      extendBody: true,
      // Keeps lists and messages clear of the dock, which is drawn over them.
      bottomNavigationBar: IgnorePointer(
        child: SizedBox(height: Dock.spaceOf(context)),
      ),
      body: Stack(
        children: [
          IndexedStack(
            index: _index,
            children: [
              for (final (i, screen) in _screens.indexed)
                TickerMode(enabled: i == _index, child: screen),
            ],
          ),
          ListenableBuilder(
            listenable: Listenable.merge([_under, _underProgress]),
            builder: (context, _) => Dock(
              index: _index,
              onTab: _select,
              onDrop: _drop,
              world: switch (_index) {
                0 => _under.value,
                3 => _underProgress.value,
                _ => World.night,
              },
              canTell: context.watch<PlusService>().hasAi,
            ),
          ),
        ],
      ),
    );
  }
}
