import 'dart:async';

import 'package:flutter/material.dart';

import '../demo_accounts.dart';
import '../services/analytics_service.dart';
import '../services/auth_service.dart';
import '../services/sound.dart';
import '../widgets/glass_card.dart';
import 'sign_up_screen.dart';

/// Sign in with a real Firebase Authentication account.
/// From here the user can create an account (pushReplacement, so Back never
/// returns to a half-filled sign-in form) or try one of the demo accounts.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _auth = AuthService();

  bool _busy = false;
  bool _showPassword = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _auth
          .signIn(_email.text, _password.text)
          .timeout(const Duration(seconds: 20));
      Analytics.instance.login();
      tapFeedback();
      // AuthGate rebuilds to the dashboard; nothing to do here.
    } on TimeoutException {
      // On the web the SDK can finish the session without ever resolving this
      // call, which used to leave a dead "Signing in..." button on screen.
      if (_auth.currentUser == null) {
        setState(() => _error =
            'Sign-in is taking too long. Check your connection and try again.');
        return;
      }
      authRefreshTick.value++;
      Analytics.instance.login();
      tapFeedback();
    } catch (e) {
      setState(() => _error = AuthService.message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Type your email above, then tap "Forgot password".');
      return;
    }
    try {
      await _auth.sendPasswordReset(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password reset link sent to $email')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = AuthService.message(e));
    }
  }

  void _useDemo(DemoAccount account) {
    setState(() {
      _email.text = account.email;
      _password.text = account.password;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.self_improvement,
                      size: 56, color: theme.colorScheme.primary),
                  const SizedBox(height: 8),
                  Text(
                    'Smart Habit Tracker',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Sign in to sync your habits',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  GlassCard(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              key: const Key('signin_email'),
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                prefixIcon: Icon(Icons.alternate_email),
                              ),
                              validator: (value) {
                                final v = value?.trim() ?? '';
                                if (v.isEmpty) return 'Enter your email';
                                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                    .hasMatch(v)) {
                                  return 'That email does not look right';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              key: const Key('signin_password'),
                              controller: _password,
                              obscureText: !_showPassword,
                              autofillHints: const [AutofillHints.password],
                              onFieldSubmitted: (_) => _signIn(),
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  tooltip: _showPassword
                                      ? 'Hide password'
                                      : 'Show password',
                                  icon: Icon(_showPassword
                                      ? Icons.visibility_off
                                      : Icons.visibility),
                                  onPressed: () => setState(
                                      () => _showPassword = !_showPassword),
                                ),
                              ),
                              validator: (value) =>
                                  (value == null || value.isEmpty)
                                      ? 'Enter your password'
                                      : null,
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                _error!,
                                style: TextStyle(color: theme.colorScheme.error),
                              ),
                            ],
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              key: const Key('signin_submit'),
                              onPressed: _busy ? null : _signIn,
                              icon: _busy
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Icon(Icons.login),
                              label: Text(_busy ? 'Signing in...' : 'Sign in'),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _busy ? null : _forgotPassword,
                                child: const Text('Forgot password?'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('New here?'),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => Navigator.of(context).pushReplacement(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const SignUpScreen(),
                                  ),
                                ),
                        child: const Text('Create an account'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _DemoHintCard(onUse: _busy ? null : _useDemo),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The demo credentials, on screen so a marker can try the app in seconds.
class _DemoHintCard extends StatelessWidget {
  const _DemoHintCard({required this.onUse});
  final void Function(DemoAccount account)? onUse;

  @override
  Widget build(BuildContext context) {
    final account = demoAccounts.first;
    final theme = Theme.of(context);
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(
          children: [
            Icon(Icons.science_outlined, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${account.label} (real account, pre-filled data)',
                      style: theme.textTheme.bodySmall),
                  const SizedBox(height: 2),
                  SelectableText(
                    '${account.email}  /  ${account.password}',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: onUse == null ? null : () => onUse!(account),
              child: const Text('Use'),
            ),
          ],
        ),
      ),
    );
  }
}
