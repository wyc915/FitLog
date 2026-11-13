import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../providers/auth_provider.dart';
import '../providers/lock_provider.dart';
import '../theme.dart';

/// Full-screen unlock: PIN pad, plus biometric prompt when enabled.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _pad = GlobalKey<PinPadState>();
  String? _error;
  bool _bioReady = false;

  @override
  void initState() {
    super.initState();
    final lock = context.read<LockProvider>();
    if (lock.tooManyAttempts) {
      // Counter survived an app restart: password login is required.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _forgot(tooMany: true);
      });
      return;
    }
    if (lock.mode == LockMode.biometric) {
      lock.biometricsAvailable().then((ok) {
        if (!mounted) return;
        setState(() => _bioReady = ok);
        if (ok) WidgetsBinding.instance.addPostFrameCallback((_) => _bio());
      });
    }
  }

  Future<void> _bio() async {
    final lock = context.read<LockProvider>();
    final ok = await lock.authenticateBiometric(context.trr('bioReason'));
    if (ok && mounted) {
      HapticFeedback.lightImpact();
      lock.unlock();
    }
  }

  Future<void> _submit(String pin) async {
    final lock = context.read<LockProvider>();
    if (lock.checking) return;
    if (await lock.tryUnlock(pin)) {
      HapticFeedback.lightImpact();
      return;
    }
    if (!mounted) return;
    final left = LockProvider.maxAttempts - lock.failed;
    if (left <= 0) {
      _forgot(tooMany: true);
      return;
    }
    setState(() => _error = context.trr('wrongPin', {'n': left}));
    _pad.currentState?.shake();
  }

  Future<void> _forgot({bool tooMany = false}) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final msg = context.trr('tooManyTries');
    await context.read<AuthProvider>().logout();
    if (tooMany) messenger?.showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final name = user?.displayName ?? '';
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              const Spacer(flex: 2),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.brand, AppColors.indigoDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.brand.withValues(alpha: 0.35),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: const Icon(Icons.lock_rounded, color: Colors.white, size: 34),
              ).animate().scale(duration: 450.ms, curve: Curves.easeOutBack),
              const SizedBox(height: 18),
              Text(
                context.tr('unlockHi', {'name': name}),
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  _error ?? context.tr('enterPin'),
                  key: ValueKey(_error),
                  style: TextStyle(
                    color: _error != null ? AppColors.danger : AppColors.subtle,
                    fontWeight: _error != null ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              const Spacer(),
              PinPad(key: _pad, onComplete: _submit, onBiometric: _bioReady ? _bio : null),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _forgot,
                child: Text(
                  context.tr('forgotPin'),
                  style: TextStyle(color: AppColors.subtle, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dots + numeric keypad. Calls [onComplete] once [LockProvider.pinLength]
/// digits are entered, then clears itself.
class PinPad extends StatefulWidget {
  const PinPad({super.key, required this.onComplete, this.onBiometric});
  final ValueChanged<String> onComplete;
  final VoidCallback? onBiometric;

  @override
  State<PinPad> createState() => PinPadState();
}

class PinPadState extends State<PinPad> with SingleTickerProviderStateMixin {
  String _pin = '';
  late final _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void shake() {
    HapticFeedback.heavyImpact();
    _shake.forward(from: 0);
  }

  void clear() => setState(() => _pin = '');

  void _tap(String d) {
    if (_pin.length >= LockProvider.pinLength) return;
    HapticFeedback.selectionClick();
    setState(() => _pin += d);
    if (_pin.length == LockProvider.pinLength) {
      final p = _pin;
      Future.delayed(const Duration(milliseconds: 120), () {
        if (!mounted) return;
        setState(() => _pin = '');
        widget.onComplete(p);
      });
    }
  }

  void _back() {
    if (_pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    Widget key(Widget child, VoidCallback? onTap, {String? label}) => SizedBox(
      width: 78,
      height: 66,
      child: onTap == null
          ? null
          : Semantics(
              button: true,
              label: label,
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onTap,
                  child: Center(child: child),
                ),
              ),
            ),
    );
    Widget digit(String d) => key(
      Text(d, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600)),
      () => _tap(d),
      label: d,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _shake,
          builder: (_, child) => Transform.translate(
            offset: Offset(math.sin(_shake.value * math.pi * 6) * 12 * (1 - _shake.value), 0),
            child: child,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < LockProvider.pinLength; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOutBack,
                  margin: const EdgeInsets.symmetric(horizontal: 9),
                  width: i < _pin.length ? 16 : 14,
                  height: i < _pin.length ? 16 : 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < _pin.length ? AppColors.indigo : Colors.transparent,
                    border: Border.all(
                      color: i < _pin.length ? AppColors.indigo : AppColors.indigoLine,
                      width: 2,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 36),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(mainAxisSize: MainAxisSize.min, children: [for (final d in row) digit(d)]),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            key(
              Icon(Icons.fingerprint_rounded, size: 34, color: AppColors.indigo),
              widget.onBiometric,
              label: context.tr('useBio'),
            ),
            digit('0'),
            key(
              Icon(Icons.backspace_outlined, color: AppColors.subtle),
              _pin.isEmpty ? null : _back,
            ),
          ],
        ),
      ],
    );
  }
}

/// Bottom sheet that asks for a new PIN twice. Returns the PIN or null.
Future<String?> showSetPinSheet(BuildContext context) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => const _SetPin(),
);

class _SetPin extends StatefulWidget {
  const _SetPin();

  @override
  State<_SetPin> createState() => _SetPinState();
}

class _SetPinState extends State<_SetPin> {
  final _pad = GlobalKey<PinPadState>();
  String? _first;
  String? _error;

  void _done(String pin) {
    if (_first == null) {
      setState(() {
        _first = pin;
        _error = null;
      });
    } else if (_first == pin) {
      Navigator.pop(context, pin);
    } else {
      _pad.currentState?.shake();
      setState(() {
        _first = null;
        _error = context.trr('pinMismatch');
      });
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Text(
              context.tr(_first == null ? 'setPin' : 'confirmPin'),
              key: ValueKey(_first == null),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 20,
            child: _error == null
                ? null
                : Text(
                    _error!,
                    style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600),
                  ),
          ),
          const SizedBox(height: 18),
          PinPad(key: _pad, onComplete: _done),
        ],
      ),
    ),
  );
}

/// Asks for the current PIN before a lock setting changes (turning the lock
/// off, changing the PIN, switching mode). Failed tries count towards the
/// same persisted limit as the lock screen. Returns true when verified.
Future<bool> confirmCurrentPin(BuildContext context) async {
  final lock = context.read<LockProvider>();
  if (!lock.enabled) return true;
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _VerifyPin(),
  );
  return ok ?? false;
}

class _VerifyPin extends StatefulWidget {
  const _VerifyPin();

  @override
  State<_VerifyPin> createState() => _VerifyPinState();
}

class _VerifyPinState extends State<_VerifyPin> {
  final _pad = GlobalKey<PinPadState>();
  String? _error;

  Future<void> _done(String pin) async {
    final lock = context.read<LockProvider>();
    if (lock.checking) return;
    if (await lock.tryUnlock(pin)) {
      if (mounted) Navigator.pop(context, true);
      return;
    }
    if (!mounted) return;
    final left = LockProvider.maxAttempts - lock.failed;
    if (left <= 0) {
      Navigator.pop(context, false);
      await context.read<AuthProvider>().logout();
      return;
    }
    _pad.currentState?.shake();
    setState(() => _error = context.trr('wrongPin', {'n': left}));
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.tr('enterCurrentPin'),
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 20,
            child: _error == null
                ? null
                : Text(
                    _error!,
                    style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600),
                  ),
          ),
          const SizedBox(height: 18),
          PinPad(key: _pad, onComplete: _done),
        ],
      ),
    ),
  );
}
