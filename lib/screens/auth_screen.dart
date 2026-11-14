import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../providers/auth_provider.dart';
import '../services/storage.dart';
import '../theme.dart';
import '../widgets/common.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isLogin = true;
  bool _busy = false;
  bool _obscure = true;
  String? _error;
  final _form = GlobalKey<FormState>();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  final _name = TextEditingController();

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    _pass2.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final auth = context.read<AuthProvider>();
    try {
      if (_isLogin) {
        await auth.login(_user.text, _pass.text);
      } else {
        await auth.register(username: _user.text, password: _pass.text, displayName: _name.text);
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = context.trr(e.code, e.args));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.card,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(top: 8, right: 12, child: const LangToggle()),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child:
                              Container(
                                    width: 84,
                                    height: 84,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [AppColors.brand, AppColors.indigoDark],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(26),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.indigo.withValues(alpha: 0.35),
                                          blurRadius: 24,
                                          offset: const Offset(0, 10),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.fitness_center,
                                      color: Colors.white,
                                      size: 40,
                                    ),
                                  )
                                  .animate()
                                  .scale(
                                    duration: 600.ms,
                                    curve: Curves.elasticOut,
                                    begin: const Offset(0.6, 0.6),
                                  )
                                  .fadeIn(duration: 300.ms),
                        ),
                        const SizedBox(height: 20),
                        Text(
                              context.tr('appName'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                            )
                            .animate()
                            .fadeIn(delay: 120.ms)
                            .slideY(begin: 0.3, curve: Curves.easeOutCubic),
                        const SizedBox(height: 6),
                        Text(
                          context.tr('tagline'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.subtle),
                        ).animate().fadeIn(delay: 200.ms),
                        const SizedBox(height: 32),
                        PillSwitch(
                          labels: [context.tr('login'), context.tr('register')],
                          index: _isLogin ? 0 : 1,
                          onChanged: (i) => setState(() {
                            _isLogin = i == 0;
                            _error = null;
                          }),
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _user,
                          textInputAction: TextInputAction.next,
                          inputFormatters: [LengthLimitingTextInputFormatter(32)],
                          autofillHints: const [AutofillHints.username],
                          decoration: InputDecoration(
                            hintText: context.tr('username'),
                            prefixIcon: const Icon(Icons.person_outline),
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? context.trr('errRequired') : null,
                        ),
                        AnimatedSize(
                          duration: 300.ms,
                          curve: Curves.easeOutCubic,
                          child: _isLogin
                              ? const SizedBox(width: double.infinity)
                              : Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: TextFormField(
                                    controller: _name,
                                    textInputAction: TextInputAction.next,
                                    inputFormatters: [LengthLimitingTextInputFormatter(40)],
                                    decoration: InputDecoration(
                                      hintText: context.tr('displayName'),
                                      prefixIcon: const Icon(Icons.badge_outlined),
                                    ),
                                  ),
                                ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _pass,
                          obscureText: _obscure,
                          enableSuggestions: false,
                          autocorrect: false,
                          inputFormatters: [LengthLimitingTextInputFormatter(128)],
                          textInputAction: _isLogin ? TextInputAction.done : TextInputAction.next,
                          onFieldSubmitted: (_) => _isLogin ? _submit() : null,
                          decoration: InputDecoration(
                            hintText: context.tr('password'),
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () => setState(() => _obscure = !_obscure),
                            ),
                          ),
                          validator: (v) =>
                              (v == null || v.isEmpty) ? context.trr('errRequired') : null,
                        ),
                        AnimatedSize(
                          duration: 300.ms,
                          curve: Curves.easeOutCubic,
                          child: _isLogin
                              ? const SizedBox(width: double.infinity)
                              : Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: TextFormField(
                                    controller: _pass2,
                                    obscureText: _obscure,
                                    enableSuggestions: false,
                                    autocorrect: false,
                                    inputFormatters: [LengthLimitingTextInputFormatter(128)],
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _submit(),
                                    decoration: InputDecoration(
                                      hintText: context.tr('confirmPassword'),
                                      prefixIcon: const Icon(Icons.lock_reset_outlined),
                                    ),
                                    validator: (v) => (!_isLogin && v != _pass.text)
                                        ? context.trr('errPasswordMismatch')
                                        : null,
                                  ),
                                ),
                        ),
                        AnimatedSwitcher(
                          duration: 250.ms,
                          child: _error == null
                              ? const SizedBox(height: 20)
                              : Padding(
                                  key: ValueKey(_error),
                                  padding: const EdgeInsets.only(top: 14, bottom: 4),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.error_outline,
                                        size: 18,
                                        color: AppColors.danger,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          _error!,
                                          style: const TextStyle(color: AppColors.danger),
                                        ),
                                      ),
                                    ],
                                  ),
                                ).animate().shakeX(hz: 4, amount: 4, duration: 350.ms),
                        ),
                        const SizedBox(height: 8),
                        FilledButton(
                          onPressed: _busy ? null : _submit,
                          child: AnimatedSwitcher(
                            duration: 200.ms,
                            child: _busy
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    context.tr(_isLogin ? 'login' : 'register'),
                                    key: ValueKey(_isLogin),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Storage.I.remote != null
                                  ? Icons.computer_rounded
                                  : Icons.phone_iphone,
                              size: 16,
                              color: AppColors.subtle,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                context.tr(
                                  Storage.I.remote != null ? 'serverHint' : 'localOnlyHint',
                                ),
                                style: TextStyle(color: AppColors.subtle, fontSize: 12.5),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
