import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/body_provider.dart';
import 'providers/lock_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/workout_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/lock_screen.dart';
import 'services/backup.dart';
import 'services/storage.dart';
import 'theme.dart';
import 'widgets/exercise_icon.dart';

/// Root navigator, used to drop pushed pages when the app locks / logs out.
final rootNavKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Storage.init();
  await initializeDateFormatting('zh_TW');
  await initializeDateFormatting('en_US');
  await ExerciseArt.init();
  Backup.purgeExports(); // drop plain-text export copies left from last time

  final settings = SettingsProvider()..load();
  final auth = AuthProvider()..load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProxyProvider<AuthProvider, WorkoutProvider>(
          create: (_) => WorkoutProvider()..bindUser(auth.user?.id),
          update: (_, a, w) => w!..bindUser(a.user?.id),
        ),
        ChangeNotifierProxyProvider<AuthProvider, BodyProvider>(
          create: (_) => BodyProvider()..bindUser(auth.user?.id),
          update: (_, a, b) => b!..bindUser(a.user?.id),
        ),
        ChangeNotifierProxyProvider<AuthProvider, LockProvider>(
          lazy: false,
          create: (_) => LockProvider()..bindUser(auth.user?.id),
          update: (_, a, l) => l!..bindUser(a.user?.id),
        ),
      ],
      child: const FitLogApp(),
    ),
  );
}

class FitLogApp extends StatelessWidget {
  const FitLogApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final loggedIn = context.select<AuthProvider, bool>((a) => a.loggedIn);
    final locked = context.select<LockProvider, bool>((l) => l.locked);
    return MaterialApp(
      title: 'FitLog',
      navigatorKey: rootNavKey,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(lightPalette),
      darkTheme: buildTheme(darkPalette),
      themeMode: settings.themeMode,
      themeAnimationDuration: Duration.zero,
      builder: (context, child) =>
          _PaletteScope(dark: Theme.of(context).brightness == Brightness.dark, child: child!),
      locale: settings.locale,
      supportedLocales: const [Locale('zh', 'TW'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: ScaleTransition(scale: Tween(begin: 0.98, end: 1.0).animate(anim), child: child),
        ),
        child: !loggedIn
            ? const AuthScreen(key: ValueKey('auth'))
            : locked
            ? const LockScreen(key: ValueKey('lock'))
            : const HomeScreen(key: ValueKey('home')),
      ),
    );
  }
}

/// Keeps [AppColors.p] in sync with the active theme brightness and forces a
/// full rebuild when it flips, so const widgets pick up the new colours.
class _PaletteScope extends StatefulWidget {
  const _PaletteScope({required this.dark, required this.child});
  final bool dark;
  final Widget child;

  @override
  State<_PaletteScope> createState() => _PaletteScopeState();
}

class _PaletteScopeState extends State<_PaletteScope> with WidgetsBindingObserver {
  /// iOS privacy cover: hides content in the app switcher snapshot while a
  /// lock is set (Android uses FLAG_SECURE instead).
  bool _cover = false;

  @override
  void initState() {
    super.initState();
    _apply();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lock = context.read<LockProvider>();
    final wasLocked = lock.locked;
    lock.onLifecycle(state);
    if (!wasLocked && lock.locked) {
      rootNavKey.currentState?.popUntil((r) => r.isFirst);
    }
    final cover = defaultTargetPlatform == TargetPlatform.iOS &&
        lock.enabled &&
        !lock.suspendAutoLock &&
        state != AppLifecycleState.resumed;
    if (cover != _cover) setState(() => _cover = cover);
  }

  @override
  void didUpdateWidget(_PaletteScope old) {
    super.didUpdateWidget(old);
    if (old.dark != widget.dark) {
      _apply();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) rebuildAllChildren(context);
      });
    }
  }

  void _apply() {
    AppColors.p = widget.dark ? darkPalette : lightPalette;
    SystemChrome.setSystemUIOverlayStyle(overlayStyle(AppColors.p));
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: overlayStyle(AppColors.p),
    child: Stack(
      children: [
        widget.child,
        if (_cover)
          Positioned.fill(
            child: ColoredBox(
              color: AppColors.bg,
              child: const Center(
                child: Icon(Icons.lock_rounded, size: 48, color: AppColors.brand),
              ),
            ),
          ),
      ],
    ),
  );
}
