import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/habit.dart';
import '../models/user_profile.dart';
import '../services/analytics_service.dart';
import '../services/auth_service.dart';
import '../services/habit_repository.dart';
import '../services/photo_service.dart';
import '../services/sound.dart';
import '../services/user_repository.dart';
import '../widgets/glass_card.dart';
import '../widgets/profile_avatar.dart';
import 'sign_in_screen.dart';

/// Create a real Firebase Authentication account, then write the profile
/// (users/{uid}) and the starter habits (users/{uid}/habits) to Cloud Firestore.
///
/// Two steps: the account form (a validated Form, Lecture 6) and then the life
/// categories plus the starter habits.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _contact = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _weight = TextEditingController(text: '70');
  final _height = TextEditingController(text: '175');
  final _steps = TextEditingController(text: '8000');

  final _auth = AuthService();
  final _users = UserRepository();
  final _habits = HabitRepository();

  // Filled by FormState.save() through each field's onSaved callback.
  String _firstName = '';
  String _lastName = '';
  String _contactValue = '';
  double _weightKg = 70;
  double _heightCm = 175;
  int _stepGoal = 8000;
  String _activity = 'Moderate';

  int _step = 0; // 0 = account form, 1 = categories and habits
  final List<String> _categories = ['Religion', 'Health', 'Sports'];
  final Set<String> _chosen = {};
  bool _saving = false;
  bool _showPassword = false;
  String? _error;
  Uint8List? _photo;
  String? _photoError;

  @override
  void dispose() {
    for (final c in [
      _first,
      _last,
      _contact,
      _email,
      _password,
      _confirm,
      _weight,
      _height,
      _steps,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // ---- validators: every one returns an error text or null ----
  String? _required(String? v, String what) =>
      (v == null || v.trim().isEmpty) ? 'Please enter $what' : null;

  String? _validateContact(String? v) {
    final text = v?.trim() ?? '';
    if (text.isEmpty) return 'Please enter a phone number or email';
    final isEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text);
    final isPhone = RegExp(r'^\+?[0-9]{8,15}$').hasMatch(text);
    return (isEmail || isPhone) ? null : 'Enter a valid phone or email';
  }

  String? _validateEmail(String? v) {
    final text = v?.trim() ?? '';
    if (text.isEmpty) return 'Please enter your email';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
      return 'That email does not look right';
    }
    return null;
  }

  String? _validateNumber(String? v, String what, int min, int max) {
    final n = int.tryParse(v?.trim() ?? '');
    if (n == null) return 'Enter $what as a number';
    if (n < min || n > max) return 'Must be between $min and $max';
    return null;
  }

  Future<void> _pickPhoto() async {
    final result = await PhotoService().pick();
    if (!mounted) return;
    setState(() {
      if (result.bytes != null) _photo = result.bytes;
      _photoError = result.error;
    });
  }

  void _next() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    // Lecture 6: FormState.save() runs every onSaved callback, so the form
    // values land in the fields below instead of being read from controllers.
    _formKey.currentState!.save();
    setState(() {
      _step = 1;
      _error = null;
    });
  }

  Future<void> _addCategory() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New category'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Category name'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: const Text('Add')),
        ],
      ),
    );
    final clean = name?.trim() ?? '';
    if (clean.isEmpty) return;
    if (_categories.any((c) => c.toLowerCase() == clean.toLowerCase())) return;
    setState(() => _categories.add(clean));
  }

  Future<void> _finish() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    // Only keep starter habits whose category is still selected.
    final chosen = _chosen.where((key) => _categories.contains(key.split('|').first));
    User? created;
    try {
      final credential = await _auth
          .signUp(_email.text, _password.text)
          .timeout(const Duration(seconds: 25));
      created = credential.user;
      if (created == null) throw StateError('No user returned');

      final profile = UserProfile(
        firstName: _firstName,
        lastName: _lastName,
        contact: _contactValue,
        email: _email.text.trim(),
        weightKg: _weightKg,
        heightCm: _heightCm,
        activityLevel: _activity,
        stepGoal: _stepGoal,
        categories: _categories,
        photo: _photo == null ? null : base64Encode(_photo!),
      );
      await _users.saveProfile(created.uid, profile);

      final starterHabits = [
        for (final key in chosen)
          Habit(
            title: key.split('|').last,
            category: key.split('|').first,
            createdAt: DateTime.now(),
          ),
      ];
      if (starterHabits.isNotEmpty) {
        await _habits.addAll(created.uid, starterHabits);
      }
      Analytics.instance.signUp();
      tapFeedback();
      // AuthGate now shows the dashboard; this screen goes away with it.
    } on TimeoutException {
      // Same web quirk as sign-in: the account can exist while the call hangs.
      if (!mounted) return;
      final live = _auth.currentUser;
      if (live != null) {
        authRefreshTick.value++;
        Analytics.instance.signUp();
        return;
      }
      setState(() {
        _saving = false;
        _error = 'Creating the account is taking too long. Try again.';
      });
    } catch (e) {
      // Do not leave a half-made account behind.
      try {
        await created?.delete();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e is FirebaseAuthException
            ? AuthService.message(e)
            : 'Could not create the account. Check your connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(_step == 0 ? 'Create account' : 'Pick your habits'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: _step == 0 ? _buildAccountStep(theme) : _buildHabitsStep(theme),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAccountStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Step 1 of 2',
            style: theme.textTheme.labelLarge
                ?.copyWith(color: theme.colorScheme.primary)),
        const SizedBox(height: 4),
        Text('Your account',
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold)),
        Text('Stored in Firebase Authentication and Cloud Firestore.',
            style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        GlassCard(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ProfileAvatar(bytes: _photo, radius: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _saving ? null : _pickPhoto,
                              icon: const Icon(Icons.photo_camera_outlined),
                              label: const Text('Profile photo (optional)'),
                            ),
                            if (_photoError != null)
                              Text(_photoError!,
                                  style: TextStyle(
                                      color: theme.colorScheme.error,
                                      fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          key: const Key('signup_first'),
                          controller: _first,
                          textCapitalization: TextCapitalization.words,
                          onSaved: (v) => _firstName = v!.trim(),
                          validator: (v) => _required(v, 'your first name'),
                          decoration: const InputDecoration(labelText: 'First name'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          key: const Key('signup_last'),
                          controller: _last,
                          textCapitalization: TextCapitalization.words,
                          onSaved: (v) => _lastName = v!.trim(),
                          validator: (v) => _required(v, 'your last name'),
                          decoration: const InputDecoration(labelText: 'Last name'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _contact,
                    keyboardType: TextInputType.emailAddress,
                    onSaved: (v) => _contactValue = v!.trim(),
                    validator: _validateContact,
                    decoration: const InputDecoration(
                      labelText: 'Phone or email (for your profile)',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('signup_email'),
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.newUsername],
                    validator: _validateEmail,
                    decoration: const InputDecoration(
                      labelText: 'Email for signing in',
                      prefixIcon: Icon(Icons.alternate_email),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('signup_password'),
                    controller: _password,
                    obscureText: !_showPassword,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: (v) {
                      final text = v ?? '';
                      if (text.length < 6) {
                        return 'Use at least 6 characters';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        tooltip: _showPassword ? 'Hide password' : 'Show password',
                        icon: Icon(_showPassword
                            ? Icons.visibility_off
                            : Icons.visibility),
                        onPressed: () =>
                            setState(() => _showPassword = !_showPassword),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _confirm,
                    obscureText: !_showPassword,
                    validator: (v) =>
                        v == _password.text ? null : 'The passwords do not match',
                    decoration:
                        const InputDecoration(labelText: 'Repeat password'),
                  ),
                  const Divider(height: 28),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _weight,
                          keyboardType: TextInputType.number,
                          onSaved: (v) =>
                              _weightKg = (int.tryParse(v!.trim()) ?? 70).toDouble(),
                          validator: (v) => _validateNumber(v, 'weight', 30, 300),
                          decoration: const InputDecoration(
                              labelText: 'Weight (kg)',
                              prefixIcon: Icon(Icons.monitor_weight_outlined)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _height,
                          keyboardType: TextInputType.number,
                          onSaved: (v) =>
                              _heightCm = (int.tryParse(v!.trim()) ?? 175).toDouble(),
                          validator: (v) => _validateNumber(v, 'height', 100, 250),
                          decoration: const InputDecoration(
                              labelText: 'Height (cm)',
                              prefixIcon: Icon(Icons.straighten)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _steps,
                    keyboardType: TextInputType.number,
                    onSaved: (v) => _stepGoal = int.tryParse(v!.trim()) ?? 8000,
                    validator: (v) => _validateNumber(v, 'the step goal', 1000, 50000),
                    decoration: const InputDecoration(
                        labelText: 'Daily step goal',
                        prefixIcon: Icon(Icons.directions_walk)),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _activity,
                    decoration: const InputDecoration(
                        labelText: 'Activity level',
                        prefixIcon: Icon(Icons.bolt)),
                    items: [
                      for (final level in activityLevels)
                        DropdownMenuItem(value: level, child: Text(level)),
                    ],
                    onChanged: (v) => setState(() => _activity = v ?? 'Moderate'),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!,
                        style: TextStyle(color: theme.colorScheme.error)),
                  ],
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _next,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Continue'),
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
            const Text('Already have an account?'),
            TextButton(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(builder: (_) => const SignInScreen()),
              ),
              child: const Text('Sign in'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHabitsStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Step 2 of 2',
            style: theme.textTheme.labelLarge
                ?.copyWith(color: theme.colorScheme.primary)),
        const SizedBox(height: 4),
        Text('Your categories',
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold)),
        Text('Each category gets its own tool in the app.',
            style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        GlassCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final category in _categories)
                      FilterChip(
                        label: Text(category),
                        selected: true,
                        onSelected: (_) => setState(() {
                          _categories.remove(category);
                          _chosen.removeWhere(
                              (key) => key.split('|').first == category);
                        }),
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.add, size: 18),
                      label: const Text('Add category'),
                      onPressed: _addCategory,
                    ),
                  ],
                ),
                const Divider(height: 28),
                Text('Starter habits',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                for (final category in _categories)
                  if (habitSuggestions[category] != null) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 4),
                      child: Text(category,
                          style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.primary)),
                    ),
                    for (final title in habitSuggestions[category]!)
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _chosen.contains('$category|$title'),
                        title: Text(title),
                        onChanged: (checked) => setState(() {
                          final key = '$category|$title';
                          checked == true
                              ? _chosen.add(key)
                              : _chosen.remove(key);
                        }),
                      ),
                  ],
              ],
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('signup_submit'),
          onPressed: _saving ? null : _finish,
          icon: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.check),
          label: Text(_saving ? 'Creating your account...' : 'Create account'),
        ),
        TextButton(
          onPressed: _saving ? null : () => setState(() => _step = 0),
          child: const Text('Back to the account form'),
        ),
      ],
    );
  }
}
