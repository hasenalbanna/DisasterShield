import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/providers/app_providers.dart';
import 'features/map/presentation/screens/live_hazard_map_screen.dart';
import 'features/incident_reporter/presentation/screens/incident_reporter_screen.dart';
import 'features/voice_sos/presentation/screens/voice_sos_screen.dart';
import 'features/voice_sos/presentation/widgets/falcon_voice_modal.dart';
import 'features/case_tracker/presentation/screens/case_tracker_screen.dart';
import 'features/profile/presentation/screens/profile_screen.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'core/services/auth_service.dart';
import 'core/l10n/app_strings.dart';
import 'core/models/user_profile_model.dart';
import 'core/widgets/floating_glass_nav_bar.dart';
import 'core/services/falcon_speech_bridge.dart';
import 'core/services/local_storage_service.dart';
import 'features/onboarding/presentation/screens/onboarding_screen.dart';
import 'features/onboarding/presentation/widgets/home_coach_mark.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalStorageService.init();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization warning: $e');
  }
  runApp(const ProviderScope(child: DisasterShieldApp()));
}

class DisasterShieldApp extends ConsumerWidget {
  const DisasterShieldApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final onboardingCompleted = ref.watch(onboardingCompletedProvider);

    return MaterialApp(
      title: 'DisasterShield',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: onboardingCompleted
          ? const MainNavigationShell()
          : const OnboardingScreen(),
    );
  }
}

class MainNavigationShell extends ConsumerStatefulWidget {
  const MainNavigationShell({super.key});

  @override
  ConsumerState<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends ConsumerState<MainNavigationShell> {
  bool _isModalOpen = false;

  final List<Widget> _screens = const [
    LiveHazardMapScreen(),
    IncidentReporterScreen(),
    VoiceSosScreen(),
    CaseTrackerScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startPassiveWakeWordListener();
      _maybeShowCoachMark();
    });
  }

  void _maybeShowCoachMark() {
    final onboardingDone = ref.read(onboardingCompletedProvider);
    final coachDone = ref.read(coachMarkCompletedProvider);
    if (onboardingDone && !coachDone && mounted) {
      Future.delayed(const Duration(milliseconds: 600), () {
        if (!mounted) return;
        HomeCoachMark.show(
          context: context,
          commandCenterKey: commandCenterCoachKey,
          sosButtonKey: sosButtonCoachKey,
          onComplete: () => ref.read(coachMarkCompletedProvider.notifier).markShown(),
        );
      });
    }
  }

  void _startPassiveWakeWordListener() {
    if (!FalconSpeechBridge.isSupported) return;
    try {
      FalconSpeechBridge.listen(
        onResult: (phrase) {
          final lower = phrase.toLowerCase();
          if (lower.contains('falcon') ||
              lower.contains('hey falcon') ||
              lower.contains('wake up') ||
              lower.contains('emergency') ||
              lower.contains('sos') ||
              lower.contains('danger') ||
              lower.contains('ෆැල්කන්') ||
              lower.contains('උදව්') ||
              lower.contains('udaw') ||
              lower.contains('බේරගන්න') ||
              lower.contains('பால்கன்') ||
              lower.contains('உதவி') ||
              lower.contains('udhavi') ||
              lower.contains('காப்பாற்றுங்கள்')) {
            if (!_isModalOpen && mounted) {
              _openFalconModal();
            }
          }
        },
        onError: (_) {
          // Gracefully restart passive wake-word listener if timeout occurs
          if (!_isModalOpen && mounted) {
            Future.delayed(const Duration(seconds: 4), () {
              if (!_isModalOpen && mounted) {
                _startPassiveWakeWordListener();
              }
            });
          }
        },
      );
    } catch (_) {}
  }

  void _openFalconModal() {
    _isModalOpen = true;
    FalconVoiceModal.show(context).then((_) {
      _isModalOpen = false;
      if (mounted) {
        _startPassiveWakeWordListener();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(bottomNavIndexProvider);
    final currentThemeMode = ref.watch(themeModeProvider);
    final isDark = currentThemeMode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.shield,
                  color: Theme.of(context).colorScheme.onPrimary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'DisasterShield',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ],
          ),
        ),
        actions: [
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: _openFalconModal,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFDC2626).withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.mic, color: Color(0xFFDC2626), size: 15),
                  const SizedBox(width: 4),
                  Text(
                    ref.watch(appStringsProvider).heyFalcon,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 2),
          PopupMenuButton<AppLanguage>(
            tooltip: 'Language (EN / සිං / தமி)',
            onSelected: (lang) {
              ref.read(appLanguageProvider.notifier).setLanguage(lang);
            },
            itemBuilder: (_) => AppLanguage.values
                .map(
                  (lang) => PopupMenuItem<AppLanguage>(
                    value: lang,
                    child: Text(lang.displayName),
                  ),
                )
                .toList(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
              child: Text(
                ref.watch(appLanguageProvider).shortLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ),
          ),
          IconButton(
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
            icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            tooltip: 'Toggle Theme',
            onPressed: () {
              ref.read(themeModeProvider.notifier).toggle();
            },
          ),
          ValueListenableBuilder<UserProfileModel?>(
            valueListenable: AuthService.activeProfileNotifier,
            builder: (context, profile, _) {
              final initial = (profile?.displayName.isNotEmpty == true)
                  ? profile!.displayName[0].toUpperCase()
                  : 'H';
              return Padding(
                padding: const EdgeInsets.only(right: 8, left: 2),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => LoginScreen.show(context),
                  child: CircleAvatar(
                    radius: 14,
                    backgroundColor: isDark ? const Color(0xFF262626) : const Color(0xFFE5E7EB),
                    child: Text(
                      initial,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      extendBody: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          IndexedStack(
            index: currentIndex,
            children: _screens,
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: FloatingGlassNavBar(
              currentIndex: currentIndex,
              onIndexChanged: (index) {
                ref.read(bottomNavIndexProvider.notifier).setIndex(index);
              },
            ),
          ),
        ],
      ),
    );
  }
}
