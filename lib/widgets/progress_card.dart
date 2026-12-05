import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/habit_provider.dart';
import '../providers/settings_provider.dart';
import 'profile_avatar.dart';
import 'glass_card.dart';

/// Shows a greeting and today's progress (done / total).
class ProgressCard extends StatelessWidget {
  const ProgressCard({super.key});

  @override
  Widget build(BuildContext context) {
    final habits = context.watch<HabitProvider>();
    final name = context.select<SettingsProvider, String>((s) => s.userName);
    final percent = (habits.progress * 100).round();
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              ProfileAvatar(bytes: context.watch<SettingsProvider>().photo),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name.isEmpty ? 'Hello!' : 'Hello, $name!',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ]),
            const SizedBox(height: 8),
            const SizedBox(height: 4),
            Text(habits.total == 0
                ? 'Add your first habit to get started.'
                : '${habits.doneCount} of ${habits.total} habits done today'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: LinearProgressIndicator(
                    value: habits.progress,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(width: 12),
                Text('$percent%',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
