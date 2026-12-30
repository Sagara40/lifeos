import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/network/api_client.dart';
import 'core/theme/lifeos_icons.dart';
import 'core/theme/lifeos_theme.dart';
import 'features/ai_assistant/ai_assistant_screen.dart';
import 'features/auth/auth_provider.dart';
import 'features/auth/auth_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/family/family_screen.dart';
import 'features/life_events/life_events_screen.dart';
import 'features/my_life/my_life_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/reminders/reminders_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/splash/splash_screen.dart';
import 'features/tasks/tasks_screen.dart';
import 'features/vault/vault_screen.dart';

Future<void> _initFirebaseSilently() async {
  try {
    await Firebase.initializeApp();
    await FirebaseMessaging.instance.requestPermission();
  } catch (_) {}
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initFirebaseSilently();
  runApp(const ProviderScope(child: LifeOsApp()));
}

class LifeOsApp extends ConsumerStatefulWidget {
  final bool skipSplash;
  const LifeOsApp({super.key, this.skipSplash = false});

  @override
  ConsumerState<LifeOsApp> createState() => _LifeOsAppState();
}

class _LifeOsAppState extends ConsumerState<LifeOsApp> {
  bool? _onboarded;
  late bool _splashDone;

  @override
  void initState() {
    super.initState();
    _splashDone = widget.skipSplash;
    _checkOnboarding();
  }

  Future<void> _checkOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => _onboarded = prefs.getBool('lifeos_onboarded') ?? false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final auth = ref.watch(authProvider);

    Widget home;
    if (!_splashDone) {
      home = SplashScreen(onFinished: () => setState(() => _splashDone = true));
    } else if (_onboarded == null || auth.loading) {
      home = const Scaffold(body: Center(child: CircularProgressIndicator()));
    } else if (_onboarded == false) {
      home = OnboardingScreen(onComplete: () => setState(() => _onboarded = true));
    } else if (!auth.isAuthenticated) {
      home = const AuthScreen();
    } else {
      home = const LifeOsShell();
    }

    return MaterialApp(
      title: 'LifeOS',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: LifeOsTheme.light(),
      darkTheme: LifeOsTheme.dark(),
      home: home,
    );
  }
}

class LifeOsShell extends ConsumerStatefulWidget {
  const LifeOsShell({super.key});

  @override
  ConsumerState<LifeOsShell> createState() => _LifeOsShellState();
}

class _LifeOsShellState extends ConsumerState<LifeOsShell> {
  int _tabIndex = 0;
  String? _aiPrompt;
  String? _eventsCategory;

  @override
  void initState() {
    super.initState();
    _syncFcmToken();
  }

  Future<void> _syncFcmToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await ref.read(dioProvider).put('/auth/fcm-token', data: {'fcmToken': token});
      }
    } catch (_) {}
  }

  void _push(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Dashboard', 'My Life', 'Life Events', 'LifeOS AI', 'Documents'];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final screens = [
      DashboardScreen(
        onAskAi: (prompt) => setState(() {
          _aiPrompt = prompt;
          _tabIndex = 3;
        }),
        onOpenReminders: () => _push(const RemindersScreen()),
        onOpenTasks: () => _push(const TasksScreen()),
        onOpenProfile: () => _push(
          ProfileScreen(
            onOpenSettings: () => _push(const SettingsScreen()),
            onOpenFamily: () => _push(const FamilyScreen()),
          ),
        ),
      ),
      MyLifeScreen(
        onOpenCategoryEvents: (cat) => setState(() {
          _eventsCategory = cat;
          _tabIndex = 2;
        }),
        onOpenTasks: () => _push(const TasksScreen()),
        onOpenVault: () => setState(() => _tabIndex = 4),
      ),
      LifeEventsScreen(initialCategory: _eventsCategory),
      AiAssistantScreen(key: ValueKey(_aiPrompt), initialPrompt: _aiPrompt),
      const VaultScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tabIndex], style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Tasks',
            icon: const Icon(LucideIcons.listTodo),
            onPressed: () => _push(const TasksScreen()),
          ),
          IconButton(
            tooltip: 'Smart Reminders',
            icon: const Icon(LucideIcons.bell),
            onPressed: () => _push(const RemindersScreen()),
          ),
          IconButton(
            tooltip: 'Family Sharing',
            icon: const Icon(LucideIcons.users),
            onPressed: () => _push(const FamilyScreen()),
          ),
          IconButton(
            tooltip: 'Toggle Theme',
            icon: Icon(isDark ? LucideIcons.sun : LucideIcons.moon),
            onPressed: () {
              HapticFeedback.selectionClick();
              ref.read(themeModeProvider.notifier).toggle();
            },
          ),
          IconButton(
            tooltip: 'Profile',
            icon: const Icon(LucideIcons.user),
            onPressed: () => _push(
              ProfileScreen(
                onOpenSettings: () => _push(const SettingsScreen()),
                onOpenFamily: () => _push(const FamilyScreen()),
              ),
            ),
          ),
        ],
      ),
      body: screens[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) {
          HapticFeedback.selectionClick();
          setState(() {
            if (i != 2) _eventsCategory = null;
            _tabIndex = i;
          });
        },
        destinations: const [
          NavigationDestination(icon: Icon(LucideIcons.layoutDashboard), label: 'Home'),
          NavigationDestination(icon: Icon(LucideIcons.layers), label: 'My Life'),
          NavigationDestination(icon: Icon(LucideIcons.compass), label: 'Events'),
          NavigationDestination(icon: Icon(LucideIcons.sparkles), label: 'AI'),
          NavigationDestination(icon: Icon(LucideIcons.folderLock), label: 'Vault'),
        ],
      ),
    );
  }
}
