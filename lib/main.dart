import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'l10n/app_localizations.dart';
import 'providers/habit_provider.dart';
import 'providers/fitness_provider.dart';
import 'providers/water_provider.dart';
import 'providers/locale_provider.dart';
import 'screens/habit_tracker/habit_grid_screen.dart';
import 'screens/fitness_tracker/week_list_screen.dart';
import 'screens/water_tracker/water_tracking_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/ai_chat/ai_chat_screen.dart';
import 'ai/ai_runtime.dart';
import 'models/user_profile.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'services/database_service.dart';
import 'services/widget_service.dart';
import 'services/health_service.dart';
import 'services/notification_service.dart';
import 'services/tutorial_service.dart';
import 'utils/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar');
  await initializeDateFormatting('en');
  await WidgetService.initialize();
  await NotificationService.instance.initialize();
  await TutorialService.instance.reload();
  final savedLocale = await LocaleProvider.getSavedLocale();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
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
                child: child!,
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
  int _currentIndex = 0;
  bool _aiReveal = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncHealthOnStart();
      _attachAiRuntime();
    });
  }

  Future<void> _attachAiRuntime() async {
    try {
      AiRuntime.instance.attach(
        habitProvider: context.read<HabitProvider>(),
        fitnessProvider: context.read<FitnessProvider>(),
        waterProvider: context.read<WaterProvider>(),
      );
      await AiRuntime.instance.chat.restoreHistory();
      await AiRuntime.instance.startMcpIfEnabled();
    } catch (_) {}
  }

  Future<void> _syncHealthOnStart() async {
    try {
      final health = HealthService();
      if (await health.isEnabled) {
        if (mounted) {
          await context.read<FitnessProvider>().syncHealthData();
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _syncWidget();
    }
    if (state == AppLifecycleState.resumed) {
      // The day may have rolled over while the app was in the background.
      context.read<WaterProvider>().refreshForToday();
      _syncHealthOnStart();
    }
  }

  void _syncWidget() {
    final habitProvider = context.read<HabitProvider>();
    final waterProvider = context.read<WaterProvider>();
    WidgetService.updateWidgetData(
      habitProvider: habitProvider,
      waterProvider: waterProvider,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          const HabitGridScreen(),
          const WeekListScreen(),
          AiChatScreen(reveal: _aiReveal),
          const WaterTrackingScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border, width: 0.5)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(
                  0,
                  Icons.check_circle_outline,
                  Icons.check_circle,
                  l.habits,
                ),
                _buildNavItem(
                  1,
                  Icons.fitness_center_outlined,
                  Icons.fitness_center,
                  l.fitness,
                ),
                _buildNavItem(
                  2,
                  Icons.auto_awesome_outlined,
                  Icons.auto_awesome,
                  l.ai,
                ),
                _buildNavItem(
                  3,
                  Icons.water_drop_outlined,
                  Icons.water_drop,
                  l.water,
                ),
                _buildNavItem(4, Icons.build_outlined, Icons.build, l.tools),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _handleTabEntered(int index) {
    const map = {
      0: TabId.habits,
      1: TabId.fitness,
      3: TabId.water,
      4: TabId.tools,
    };
    final tab = map[index];
    if (tab != null) {
      TutorialService.instance.onTabEntered(tab);
    }
  }

  Widget _buildNavItem(
    int index,
    IconData icon,
    IconData activeIcon,
    String label,
  ) {
    final isActive = _currentIndex == index;
    return GestureDetector(
      onTap: () {
        if (index != _currentIndex) {
          // Dismiss any in-flight tutorial on the old tab without marking
          // it as seen — the tutorial will fire again when the user returns.
          TutorialService.instance.dismissActive();
        }
        setState(() {
          _currentIndex = index;
          if (index == 2 && !_aiReveal) _aiReveal = true;
        });
        _handleTabEntered(index);
      },
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isActive ? AppColors.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                isActive ? activeIcon : icon,
                color: isActive
                    ? AppColors.background
                    : AppColors.textSecondary,
                size: 22,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: isActive ? AppColors.accent : AppColors.textSecondary,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
