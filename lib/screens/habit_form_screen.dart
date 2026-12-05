import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';

import '../models/habit.dart';
import '../widgets/glass_app_bar.dart';

/// Add / edit form (Lecture 6: Form, GlobalKey of FormState, TextFormField,
/// validators, DropdownMenu, Radio, Checkbox, Navigator.pop(result)).
class HabitFormScreen extends StatefulWidget {
  const HabitFormScreen({super.key, this.habit});
  final Habit? habit; // null = add, otherwise edit

  @override
  State<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends State<HabitFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  String? _category;
  String _frequency = 'Daily';
  bool _doneToday = false;
  bool _showCategoryError = false;

  bool get _isEdit => widget.habit != null;

  @override
  void initState() {
    super.initState();
    final h = widget.habit;
    _titleCtrl = TextEditingController(text: h?.title ?? '');
    _descCtrl = TextEditingController(text: h?.description ?? '');
    _category = h?.category;
    _frequency = h?.frequency ?? 'Daily';
    _doneToday = h?.isDone ?? false;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  String? _validateTitle(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter a habit name';
    }
    if (value.trim().length < 3) {
      return 'Name must be at least 3 characters';
    }
    return null;
  }

  void _save() {
    final valid = _formKey.currentState?.validate() ?? false;
    setState(() => _showCategoryError = _category == null);
    if (!valid || _category == null) return;

    final base = widget.habit;
    var habit = Habit(
      id: base?.id,
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      category: _category!,
      frequency: _frequency,
      doneOn: base?.doneOn,
    );
    habit = habit.withDone(_doneToday);
    Navigator.pop(context, habit);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: glassAppBar(context, title: Text(_isEdit ? 'Edit habit' : 'New habit')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: _titleCtrl,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Habit name',
                          hintText: 'e.g. Read 10 pages',
                          prefixIcon: Icon(Icons.edit_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: _validateTitle,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _descCtrl,
                        maxLines: 3,
                        maxLength: 120,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        decoration: const InputDecoration(
                          labelText: 'Description (optional)',
                          prefixIcon: Icon(Icons.notes),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                            (value != null && value.length > 120)
                                ? 'Keep it under 120 characters'
                                : null,
                      ),
                      const SizedBox(height: 8),
                      DropdownMenu<String>(
                        width: 280,
                        label: const Text('Category'),
                        initialSelection: _category,
                        errorText: _showCategoryError && _category == null
                            ? 'Please choose a category'
                            : null,
                        dropdownMenuEntries: context
                            .watch<SettingsProvider>()
                            .categories
                            .map((c) => DropdownMenuEntry(value: c, label: c))
                            .toList(),
                        onSelected: (value) => setState(() {
                          _category = value;
                          _showCategoryError = false;
                        }),
                      ),
                      const SizedBox(height: 16),
                      Text('How often?',
                          style: Theme.of(context).textTheme.titleMedium),
                      RadioGroup<String>(
                        groupValue: _frequency,
                        onChanged: (v) =>
                            setState(() => _frequency = v ?? 'Daily'),
                        child: Column(
                          children: [
                            for (final f in habitFrequencies)
                              RadioListTile<String>(
                                title: Text(f),
                                value: f,
                              ),
                          ],
                        ),
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Already done today'),
                        value: _doneToday,
                        onChanged: (v) =>
                            setState(() => _doneToday = v ?? false),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _save,
                          icon: const Icon(Icons.save),
                          label: Text(_isEdit ? 'Save changes' : 'Save habit'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
