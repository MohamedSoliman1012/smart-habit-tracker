import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/habit.dart';
import '../providers/habit_provider.dart';
import '../widgets/habit_tile.dart';
import 'habit_form_screen.dart';
import '../widgets/glass_app_bar.dart';

/// Seven small circles: filled when the habit was completed that day.
/// It reads the same history set the streaks are computed from.
class _WeekHistory extends StatelessWidget {
  const _WeekHistory({required this.days});
  final Set<String> days;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 6; i >= 0; i--)
          Builder(builder: (context) {
            final day = now.subtract(Duration(days: i));
            final done = days.contains(Habit.todayKey(day));
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(
                children: [
                  Icon(
                    done ? Icons.check_circle : Icons.radio_button_unchecked,
                    size: 22,
                    color: done ? scheme.primary : scheme.outlineVariant,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _letter(day),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  String _letter(DateTime day) {
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return letters[day.weekday - 1];
  }
}

/// Read-only summary of one habit with Edit and Delete actions
/// (Lecture 6: Student Details screen).
class HabitDetailsScreen extends StatelessWidget {
  const HabitDetailsScreen({super.key, required this.habitId});
  final String habitId;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();
    final matches = provider.habits.where((h) => h.id == habitId);
    if (matches.isEmpty) {
      return Scaffold(
        appBar: glassAppBar(context, title: const Text('Habit')),
        body: const Center(child: Text('This habit no longer exists.')),
      );
    }
    final habit = matches.first;

    return Scaffold(
      appBar: glassAppBar(
        context,
        title: const Text('Habit details'),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit),
            onPressed: () => _edit(context, habit),
          ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete),
            onPressed: () => _delete(context, habit),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 46,
                      child: Icon(categoryIcon(habit.category), size: 48),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      habit.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 26, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        Chip(label: Text(habit.category)),
                        Chip(label: Text(habit.frequency)),
                        Chip(
                          avatar: const Icon(Icons.local_fire_department,
                              size: 16),
                          label: Text(
                              '${provider.streakOf(habit.id)} day streak'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _WeekHistory(days: provider.logsFor(habit.id)),
                    Card(
                      margin: const EdgeInsets.symmetric(vertical: 20),
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Text(habit.description.isEmpty
                                ? 'No description.'
                                : habit.description),
                            const SizedBox(height: 12),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(habit.isDone
                                  ? 'Done today'
                                  : 'Not done today'),
                              value: habit.isDone,
                              onChanged: (v) => context
                                  .read<HabitProvider>()
                                  .setDone(habit, v),
                            ),
                          ],
                        ),
                      ),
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

  Future<void> _edit(BuildContext context, Habit habit) async {
    final updated = await Navigator.push<Habit>(
      context,
      MaterialPageRoute(builder: (_) => HabitFormScreen(habit: habit)),
    );
    if (updated == null || !context.mounted) return;
    await context.read<HabitProvider>().edit(updated);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Habit updated')),
    );
  }

  Future<void> _delete(BuildContext context, Habit habit) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete habit?'),
        content: Text('"${habit.title}" will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final provider = context.read<HabitProvider>();
    final messenger = ScaffoldMessenger.of(context);
    await provider.remove(habit.id!);
    if (!context.mounted) return;
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(content: Text('Deleted "${habit.title}"')),
    );
  }
}
