import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/habit.dart';
import '../providers/habit_provider.dart';

/// One row of the habit list (Lecture 5: item widget with ListTile,
/// Checkbox for Done / Not Done, onTap navigation).
class HabitTile extends StatelessWidget {
  const HabitTile({super.key, required this.habit, required this.onTap});
  final Habit habit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final done = habit.isDone;
    final streak = context.watch<HabitProvider>().streakOf(habit.id);
    return ListTile(
      leading: CircleAvatar(child: Icon(categoryIcon(habit.category))),
      title: Text(
        habit.title,
        style: TextStyle(
          decoration: done ? TextDecoration.lineThrough : null,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Wrap(
        spacing: 8,
        children: [
          Chip(
            label: Text(habit.category),
            visualDensity: VisualDensity.compact,
          ),
          Chip(
            label: Text(habit.frequency),
            visualDensity: VisualDensity.compact,
          ),
          if (streak >= 2)
            Chip(
              avatar: const Icon(Icons.local_fire_department, size: 16),
              label: Text('$streak days'),
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
      trailing: Checkbox(
        value: done,
        onChanged: (value) =>
            context.read<HabitProvider>().setDone(habit, value ?? false),
      ),
      onTap: onTap,
    );
  }
}

IconData categoryIcon(String category) {
  switch (category) {
    case 'Religion':
      return Icons.mosque;
    case 'Health':
      return Icons.favorite;
    case 'Study':
      return Icons.menu_book;
    case 'Work':
      return Icons.work;
    case 'Food':
      return Icons.restaurant;
    case 'Sports':
      return Icons.fitness_center;
    case 'Relationships':
      return Icons.people;
    default:
      return Icons.self_improvement;
  }
}
