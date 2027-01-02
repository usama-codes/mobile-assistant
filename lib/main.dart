import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_assistant/features/settings/presentation/settings_provider.dart';
import 'package:mobile_assistant/core/db/objectbox.dart';
import 'package:mobile_assistant/core/services/analytics_service.dart';
import 'package:mobile_assistant/core/services/inference_service.dart';
import 'package:mobile_assistant/core/services/migration_service.dart';
import 'package:mobile_assistant/core/services/notification_service.dart';
import 'package:mobile_assistant/core/services/vault_service.dart';
import 'package:mobile_assistant/core/services/voice_service.dart';
import 'package:mobile_assistant/core/theme/app_theme.dart';
import 'package:mobile_assistant/features/chat/presentation/chat_screen.dart';
import 'package:mobile_assistant/features/splash/presentation/splash_screen.dart';
import 'package:mobile_assistant/features/settings/presentation/settings_screen.dart';
import 'package:mobile_assistant/features/tasks/presentation/tasks_screen.dart';
import 'package:mobile_assistant/features/vault/presentation/vault_screen.dart';
import 'package:mobile_assistant/l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  LicenseRegistry.addLicense(() async* {
    for (final f in ['atkinson', 'courierprime']) {
      final text = await rootBundle.loadString('assets/fonts/OFL-$f.txt');
      yield LicenseEntryWithLineBreaks([f], text);
    }
  });

  // Only fast, critical-path work before runApp().
  final objectBox = await ObjectBox.create();

  runApp(
    ProviderScope(
      overrides: [objectBoxProvider.overrideWithValue(objectBox)],
      child: const MyApp(),
    ),
  );

  // Everything else runs in the background while the splash animation plays.
  _initializeApp();
}

/// Background init — fire-and-forget, runs concurrently with splash animation.
/// VaultService, MigrationService, VoiceService, NotificationService are
/// lightweight and finish well within the 2400 ms splash window.
/// Gemma's weights are NOT loaded here, only on the first reply; warmUp() just
/// finds the downloaded model so the app knows it has one.
Future<void> _initializeApp() async {
  unawaited(InferenceService.instance.warmUp());
  try {
    await VaultService.instance.initialize();
    await MigrationService.runMigrations();
    await NotificationService.instance.initialize();
    await VoiceService.instance.initialize();
  } catch (e) {
    logger.e('Background init failed', error: e);
  }
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  // ignore: library_private_types_in_public_api
  static _MyAppState of(BuildContext context) =>
      context.findAncestorStateOfType<_MyAppState>()!;

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void changeTheme(ThemeMode themeMode) {
    setState(() {
      _themeMode = themeMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Saved theme from settings; light until it loads.
    final settingsAsync = ref.watch(settingsProvider);
    final themeMode = settingsAsync.maybeWhen(
      data: (s) => s.themeMode,
      orElse: () => _themeMode,
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Mobile Assistant',
      themeMode: themeMode,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
              .copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Colors.transparent,
              ),
          child: child!,
        );
      },
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en'), Locale('ur')],
      home: const SplashScreen(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<StatefulWidget> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  static const List<ConsumerStatefulWidget> _pages = [
    ChatScreen(),
    TasksScreen(),
    VaultScreen(),
    SettingsScreen(),
  ];

  static const _destinations = [
    (Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, 'Chat'),
    (Icons.check_box_outlined, Icons.check_box_rounded, 'Tasks'),
    (Icons.inventory_2_outlined, Icons.inventory_2_rounded, 'Vault'),
    (Icons.settings_outlined, Icons.settings_rounded, 'Settings'),
  ];

  void _select(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    // Each tab gets its own messenger so a snackbar sits inside that tab's
    // Scaffold and lifts its floating button, rather than covering it.
    final pages = IndexedStack(
      index: _index,
      children: [for (final page in _pages) ScaffoldMessenger(child: page)],
    );

    // Landscape phones and tablets: a side rail keeps the full height for
    // the conversation and the label that slides up from the bottom.
    if (MediaQuery.sizeOf(context).width >= 600) {
      return Scaffold(
        body: Row(
          children: [
            SafeArea(
              right: false,
              child: NavigationRail(
                selectedIndex: _index,
                onDestinationSelected: _select,
                labelType: NavigationRailLabelType.all,
                groupAlignment: 0,
                destinations: [
                  for (final (icon, selected, label) in _destinations)
                    NavigationRailDestination(
                      icon: Icon(icon),
                      selectedIcon: Icon(selected),
                      label: Text(label),
                    ),
                ],
              ),
            ),
            VerticalDivider(
              width: 1,
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            Expanded(child: pages),
          ],
        ),
      );
    }

    return Scaffold(
      body: pages,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: [
          for (final (icon, selected, label) in _destinations)
            NavigationDestination(
              icon: Icon(icon),
              selectedIcon: Icon(selected),
              label: label,
            ),
        ],
      ),
    );
  }
}
