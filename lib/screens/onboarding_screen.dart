import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/habit.dart';
import '../models/user_profile.dart';
import '../providers/habit_provider.dart';
import '../providers/settings_provider.dart';
import '../services/photo_service.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/glass_app_bar.dart';

/// First-launch flow with two steps:
///   1. Create the account (a validated Form, Lecture 6).
///   2. Pick categories and starter habits.
/// On finish the profile goes to SharedPreferences and the habits to SQLite
/// (Lecture 9). main.dart then shows the home screen automatically.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _contact = TextEditingController();
  final _weight = TextEditingController();
  final _height = TextEditingController();
  final _steps = TextEditingController(text: '8000');
  String _activity = 'Moderate';

  int _step = 0; // 0 = account form, 1 = categories and habits
  final List<String> _categories = ['Religion', 'Health', 'Sports'];
  final Set<String> _chosenHabits = {};
  bool _saving = false;
  Uint8List? _photo;
  String? _photoError;

  @override
  void dispose() {
    for (final c in [_first, _last, _contact, _weight, _height, _steps]) {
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

  String? _validateNumber(String? v, String what, int min, int max) {
    final n = int.tryParse(v?.trim() ?? '');
    if (n == null) return 'Enter $what as a number';
    if (n < min || n > max) return 'Must be between $min and $max';
    return null;
  }

  /// Pick a photo; PhotoService validates type, size, signature and decoding.
  Future<void> _pickPhoto() async {
    final result = await PhotoService().pick();
    if (!mounted) return;
    setState(() {
      if (result.bytes != null) _photo = result.bytes;
      _photoError = result.error;
    });
  }

  void _next() {
    if (_formKey.currentState!.validate()) setState(() => _step = 1);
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
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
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
    setState(() => _saving = true);
    final settings = context.read<SettingsProvider>();
    final habits = context.read<HabitProvider>();
    // Only keep habits whose category is still selected.
    final keep = _chosenHabits.where((key) {
      final category = key.split('|').first;
      return _categories.contains(category);
    });
    for (final key in keep) {
      final parts = key.split('|');
      await habits.add(Habit(title: parts[1], category: parts[0]));
    }
    if (_photo != null) await settings.setPhoto(_photo);
    await settings.createAccount(UserProfile(
      firstName: _first.text.trim(),
      lastName: _last.text.trim(),
      contact: _contact.text.trim(),
      weightKg: double.parse(_weight.text.trim()),
      heightCm: double.parse(_height.text.trim()),
      activityLevel: _activity,
      stepGoal: int.parse(_steps.text.trim()),
      categories: List.of(_categories),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: glassAppBar(
        context,
        title: Text(_step == 0 ? 'Create your account' : 'Your habits'),
        leading: _step == 1
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Back',
                onPressed: () => setState(() => _step = 0),
              )
            : null,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: _step == 0 ? _accountStep() : _habitsStep(),
          ),
        ),
      ),
    );
  }

  Widget _accountStep() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset('assets/images/hero.png',
                height: 140, fit: BoxFit.cover),
          ),
          const SizedBox(height: 16),
          Text('Welcome to Smart Habit Tracker',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          const Text('Tell us a little about you. It stays on this phone.',
              textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Center(
            child: Column(children: [
              ProfileAvatar(bytes: _photo, radius: 44),
              TextButton.icon(
                onPressed: _pickPhoto,
                icon: const Icon(Icons.photo_camera),
                label: Text(_photo == null ? 'Add profile photo' : 'Change photo'),
              ),
              if (_photoError != null)
                Text(_photoError!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ]),
          ),
          const SizedBox(height: 8),
          _field(_first, 'First name', Icons.person,
              (v) => _required(v, 'your first name')),
          _field(_last, 'Last name', Icons.person_outline,
              (v) => _required(v, 'your last name')),
          _field(_contact, 'Phone or email', Icons.alternate_email,
              _validateContact,
              type: TextInputType.emailAddress),
          Row(children: [
            Expanded(
              child: _field(_weight, 'Weight (kg)', Icons.monitor_weight,
                  (v) => _validateNumber(v, 'weight', 20, 300),
                  type: TextInputType.number),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _field(_height, 'Height (cm)', Icons.height,
                  (v) => _validateNumber(v, 'height', 80, 250),
                  type: TextInputType.number),
            ),
          ]),
          _field(_steps, 'Daily step goal', Icons.directions_walk,
              (v) => _validateNumber(v, 'a step goal', 1000, 50000),
              type: TextInputType.number),
          Text('Activity level',
              style: Theme.of(context).textTheme.titleMedium),
          RadioGroup<String>(
            groupValue: _activity,
            onChanged: (v) => setState(() => _activity = v ?? _activity),
            child: Row(
              children: [
                for (final level in activityLevels)
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _activity = level),
                      child: Row(
                        children: [
                          Radio<String>(
                            value: level,
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                          Flexible(
                            child: Text(
                              level,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.fade,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _next, child: const Text('Next')),
        ],
      ),
    );
  }

  Widget _field(TextEditingController c, String label, IconData icon,
      String? Function(String?) validator,
      {TextInputType? type}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        keyboardType: type,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
        ),
        validator: validator,
      ),
    );
  }

  Widget _habitsStep() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Which areas do you want to grow in?',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final c in {...habitCategories, ..._categories})
              FilterChip(
                label: Text(c),
                selected: _categories.contains(c),
                onSelected: (on) => setState(() {
                  on ? _categories.add(c) : _categories.remove(c);
                }),
              ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('Add category'),
              onPressed: _addCategory,
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (final c in _categories) ...[
          Text(c, style: Theme.of(context).textTheme.titleMedium),
          Wrap(
            spacing: 8,
            children: [
              for (final h in habitSuggestions[c] ?? const <String>[])
                FilterChip(
                  label: Text(h),
                  selected: _chosenHabits.contains('$c|$h'),
                  onSelected: (on) => setState(() {
                    on
                        ? _chosenHabits.add('$c|$h')
                        : _chosenHabits.remove('$c|$h');
                  }),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        const Text('You can add your own habits any time from the home screen.'),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: (_saving || _categories.isEmpty) ? null : _finish,
          child: Text(_saving ? 'Saving...' : 'Finish'),
        ),
      ],
    );
  }
}
