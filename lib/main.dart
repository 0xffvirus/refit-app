import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'l10n/app_localizations.dart';
import 'providers/habit_provider.dart';
import 'providers/fitness_provider.dart';
import 'providers/food_provider.dart';
import 'providers/water_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/workout_provider.dart';
import 'screens/fitness_tracker/fitness_screen.dart';
import 'screens/progress/progress_screen.dart';
import 'screens/today/today_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'models/user_profile.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'services/app_lock_service.dart';
import 'services/database_service.dart';
import 'services/fasting_service.dart';
import 'services/widget_service.dart';
import 'services/health_service.dart';
import 'services/notification_service.dart';
import 'services/plus_service.dart';
import 'services/tutorial_service.dart';
import 'utils/app_theme.dart';
import 'utils/dates.dart';
import 'widgets/app_lock_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar');
  await initializeDateFormatting('en');
  await WidgetService.initialize();
  // Reminders depend on the fasting times.
  await FastingService.instance.load();
  await NotificationService.instance.initialize();
  await TutorialService.instance.reload();
  await AppLockService.instance.initialize();
  final savedLocale = await LocaleProvider.getSavedLocale();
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
  runApp(HabitGameApp(initialLocale: savedLocale));
}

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
        ChangeNotifierProvider(create: (_) => WorkoutProvider()),
        ChangeNotifierProvider.value(value: FastingService.instance),
        ChangeNotifierProvider.value(value: PlusService.instance),
        ChangeNotifierProvider(create: (_) => LocaleProvider(initialLocale)),
      ],
      child: Consumer<LocaleProvider>(
        builder: (context, localeProvider, _) {
          return MaterialApp(
            title: 'Refit',
            debugShowCheckedModeBanner: false,
            locale: localeProvider.locale,
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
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

/// Decides between onboarding and the main shell. The profile future is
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

  void _retry() {
    setState(() => _profile = DatabaseService().fetchUserProfile());
  }

  @override
  Widget build(BuildContext context) {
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
        return const MainShell();
      },
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  static const _screens = [
    TodayScreen(),
    FitnessScreen(),
    ProgressScreen(),
    SettingsScreen(),
  ];

  late final _habits = context.read<HabitProvider>();
  late final _fitness = context.read<FitnessProvider>();
  late final _water = context.read<WaterProvider>();
  late final _food = context.read<FoodProvider>();

  int _index = 0;
  late DateTime _day = _food.today;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _water.addListener(_onWater);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    context.read<WorkoutProvider>().load();
    await Future.wait([
      _habits.initialize(),
      _fitness.initialize(),
      _water.initialize(),
      _food.load(),
    ]);
    await _syncHealth();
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
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      WidgetService.updateWidgetData(
        habitProvider: _habits,
        waterProvider: _water,
        languageCode: context.read<LocaleProvider>().locale.languageCode,
      );
    }
    if (state == AppLifecycleState.resumed) {
      // The day may have rolled over while the app was in the background.
      _water.refreshForToday();
      _fitness.initialize();
      NotificationService.instance.refresh();
      _syncHealth();
    }
  }

  void _select(int index) {
    if (index != _index) {
      // Dismiss any in-flight tour on the old tab without marking it as
      // seen. It starts again when the person returns.
      TutorialService.instance.dismissActive();
      setState(() => _index = index);
    }
    const tours = {1: TabId.fitness, 3: TabId.tools};
    if (tours[index] case final tab?) {
      TutorialService.instance.onTabEntered(tab);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _select,
          destinations: [
            for (final (icon, label) in [
              (Icons.today_outlined, l.today),
              (Icons.fitness_center_outlined, l.fitness),
              (Icons.show_chart, l.progressTab),
              (Icons.more_horiz, l.more),
            ])
              NavigationDestination(icon: Icon(icon), label: label),
          ],
        ),
      ),
    );
  }
}
