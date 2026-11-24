import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'l10n/strings.dart';
import 'providers/auth_provider.dart';
import 'providers/body_provider.dart';
import 'providers/lock_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/workout_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/lock_screen.dart';
import 'services/backup.dart';
import 'services/platform/reload_stub.dart'
    if (dart.library.js_interop) 'services/platform/reload_web.dart';
import 'services/platform/safe_area_stub.dart'
    if (dart.library.js_interop) 'services/platform/safe_area_web.dart';
import 'services/remote_store.dart';
import 'services/storage.dart';
import 'theme.dart';
import 'widgets/exercise_icon.dart';

/// Root navigator, used to drop pushed pages when the app locks / logs out.
final rootNavKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Storage.init();
  } catch (_) {
    // Web build: the home PC (bin/fitlog_server.dart) can't be reached.
    runApp(const _ServerDownApp());
    return;
  }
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
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        final app = _CenteredFrame(
          dark: dark,
          child: _PaletteScope(dark: dark, child: child!),
        );
        return kIsWeb ? _WebSafeArea(child: app) : app;
      },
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
    if (state == AppLifecycleState.resumed) _checkRemote();
  }

  /// Web build: reload when another device saved data while this tab was
  /// in the background, so a stale copy is never edited.
  Future<void> _checkRemote() async {
    final remote = Storage.I.remote;
    if (remote != null && await remote.changedElsewhere()) reloadPage();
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
        if (Storage.I.remote != null) _SyncBanner(remote: Storage.I.remote!),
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

/// Web build: tells the user when changes aren't reaching the home PC, or
/// when this copy is out of date and must reload.
class _SyncBanner extends StatelessWidget {
  const _SyncBanner({required this.remote});
  final RemoteStore remote;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<SyncStatus>(
    valueListenable: remote.status,
    builder: (context, s, _) {
      if (s == SyncStatus.ok) return const SizedBox.shrink();
      final conflict = s == SyncStatus.conflict;
      final card = Material(
        color: conflict ? AppColors.card : const Color(0xFFB45309),
        elevation: 6,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    conflict ? Icons.sync_problem_rounded : Icons.cloud_off_rounded,
                    color: conflict ? AppColors.brand : Colors.white,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.tr(conflict ? 'syncConflict' : 'syncOffline'),
                      style: TextStyle(
                        color: conflict ? AppColors.ink : Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (conflict) ...[
                const SizedBox(height: 12),
                FilledButton(onPressed: reloadPage, child: Text(context.tr('reload'))),
              ],
            ],
          ),
        ),
      );
      final banner = SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(padding: const EdgeInsets.all(12), child: card),
        ),
      );
      // A conflict blocks the app: editing a stale copy would be lost.
      return conflict
          ? Positioned.fill(child: ColoredBox(color: Colors.black54, child: banner))
          // Informational only: let taps reach the page underneath.
          : Positioned(left: 0, right: 0, top: 0, child: IgnorePointer(child: banner));
    },
  );
}

/// Shown instead of the app when the web build can't load its data.
class _ServerDownApp extends StatelessWidget {
  const _ServerDownApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(lightPalette),
    home: Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_rounded, size: 56, color: AppColors.brand),
                const SizedBox(height: 20),
                const Text(
                  "連不到 FitLog 電腦\nCan't reach your FitLog PC",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Text(
                  '請確認電腦已開機、伺服器正在執行，且這支手機的 Tailscale 已連線。\n'
                  'Make sure the PC is on, the server is running and Tailscale is connected.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.subtle, height: 1.5),
                ),
                const SizedBox(height: 24),
                const FilledButton(onPressed: reloadPage, child: Text('重新連線 / Retry')),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Web: adds the iPhone status-bar / home-indicator insets to MediaQuery
/// padding, so app bars and SafeArea keep a solid band below the status bar
/// and content never scrolls under it (iOS blurs whatever is there). Read
/// again on every metrics change and a few times after start, since iOS
/// applies viewport-fit=cover a moment after the page sets it.
class _WebSafeArea extends StatefulWidget {
  const _WebSafeArea({required this.child});
  final Widget child;

  @override
  State<_WebSafeArea> createState() => _WebSafeAreaState();
}

class _WebSafeAreaState extends State<_WebSafeArea> with WidgetsBindingObserver {
  var _insets = webSafeArea();
  final _timers = <Timer>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    for (final ms in const [100, 500, 1500, 4000]) {
      _timers.add(Timer(Duration(milliseconds: ms), _refresh));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  void didChangeMetrics() => _refresh();

  void _refresh() {
    final v = webSafeArea();
    if (mounted && v != _insets) setState(() => _insets = v);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    EdgeInsets merge(EdgeInsets p) =>
        p.copyWith(top: math.max(p.top, _insets.top), bottom: math.max(p.bottom, _insets.bottom));
    return MediaQuery(
      data: mq.copyWith(padding: merge(mq.padding), viewPadding: merge(mq.viewPadding)),
      child: widget.child,
    );
  }
}

/// Tablets and desktop browsers: keep the phone-sized layout in a centred
/// column instead of stretching it edge to edge. Pages, dialogs, sheets and
/// snackbars all live inside the column, and they see its width through
/// [MediaQuery], so nothing lays out against the full window.
class _CenteredFrame extends StatelessWidget {
  const _CenteredFrame({required this.dark, required this.child});
  final bool dark;
  final Widget child;

  /// Windows wider than this get the centred column.
  static const breakpoint = 600.0;

  /// Width of the column on wide screens.
  static const maxWidth = 560.0;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (mq.size.width <= breakpoint) return child;
    final p = dark ? darkPalette : lightPalette;
    return ColoredBox(
      // Slightly darker than the page so the column reads as one surface.
      color: dark ? const Color(0xFF07080D) : p.fill2,
      child: Center(
        child: Container(
          width: maxWidth + 2, // + the two 1 px side borders
          decoration: BoxDecoration(
            border: Border.symmetric(vertical: BorderSide(color: p.border)),
          ),
          child: ClipRect(
            child: MediaQuery(
              data: mq.copyWith(size: Size(maxWidth, mq.size.height)),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
