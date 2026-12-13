import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/habit_provider.dart';
import '../providers/settings_provider.dart';
import '../services/analytics_service.dart';
import '../services/auth_service.dart';
import '../widgets/glass_app_bar.dart';

/// Settings saved with SharedPreferences (Lecture 9) and shown with
/// Switch widgets and a validated text field (Lecture 6).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(
      text: context.read<SettingsProvider>().userName,
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await context.read<SettingsProvider>().setUserName(_nameCtrl.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Name saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    return Scaffold(
      appBar: glassAppBar(context, title: const Text('Settings')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Form(
                      key: _formKey,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _nameCtrl,
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              decoration: const InputDecoration(
                                labelText: 'Your name',
                                hintText: 'Shown in the greeting',
                                prefixIcon: Icon(Icons.person_outline),
                                border: OutlineInputBorder(),
                              ),
                              validator: (value) {
                                final v = value?.trim() ?? '';
                                if (v.isNotEmpty && v.length < 2) {
                                  return 'Use at least 2 characters';
                                }
                                if (v.length > 30) {
                                  return 'Keep it under 30 characters';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: ElevatedButton(
                              onPressed: _saveName,
                              child: const Text('Save'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Dark mode'),
                      subtitle: const Text('Saved on this device'),
                      value: settings.darkMode,
                      onChanged: (v) =>
                          context.read<SettingsProvider>().setDarkMode(v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Show daily quote'),
                      subtitle: const Text('Loaded from a REST API'),
                      value: settings.showQuote,
                      onChanged: (v) =>
                          context.read<SettingsProvider>().setShowQuote(v),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      settings.email.isEmpty
                          ? 'Signed in with Firebase Authentication'
                          : 'Signed in as ${settings.email}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      'Your habits and profile are stored in Cloud Firestore, '
                      'so they follow your account to every device.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.logout),
                      label: const Text('Sign out'),
                      onPressed: _signOut,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Ask first, then end the Firebase session. The habits and the profile stay
  /// in Cloud Firestore, so signing back in restores everything
  /// (Lecture 5: AlertDialog before a destructive-looking action).
  Future<void> _signOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
            'Your habits stay in your account and come back when you sign in again. '
            'The copy saved on this device is removed.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Sign out')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final habits = context.read<HabitProvider>();
    final settings = context.read<SettingsProvider>();
    final navigator = Navigator.of(context);
    await habits.stop();
    await settings.clearLocal();
    Analytics.instance.logout();
    await AuthService().signOut();
    if (mounted) navigator.popUntil((route) => route.isFirst);
  }
}
