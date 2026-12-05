import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/habit_provider.dart';
import 'glass_card.dart';

/// Weekly summary card: a small bar chart of the last seven days, the current
/// streak and the milestone badges.
///
/// The chart is drawn with plain containers instead of a chart package so the
/// team can explain every pixel of it: each bar is a Container whose height is
/// the count of that day divided by the tallest day.
class StatsCard extends StatelessWidget {
  const StatsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final habits = context.watch<HabitProvider>();
    final week = habits.lastDays(7);
    final best = habits.bestStreak;
    final maxCount = week.fold<int>(1, (m, v) => v > m ? v : m);

    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.insights, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('This week',
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                if (best > 0)
                  Chip(
                    avatar: const Icon(Icons.local_fire_department, size: 18),
                    visualDensity: VisualDensity.compact,
                    label: Text('$best day streak'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 86,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < week.length; i++)
                    Expanded(
                      child: _Bar(
                        count: week[i],
                        maxCount: maxCount,
                        label: _weekdayLetter(i, week.length),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${habits.totalCompletions} ticks in total',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (habits.badges.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final badge in habits.badges)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      avatar: const Icon(Icons.emoji_events, size: 16),
                      label: Text(badge),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// "M", "T", "W"... for the last seven days, oldest first.
  String _weekdayLetter(int index, int total) {
    final day = DateTime.now().subtract(Duration(days: total - 1 - index));
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return letters[day.weekday - 1];
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.count,
    required this.maxCount,
    required this.label,
  });
  final int count;
  final int maxCount;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // 4 px is the smallest visible bar, so an empty day still shows a stub.
    final height = 4 + (count / maxCount) * 52;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text('$count', style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 2),
          AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            height: height,
            decoration: BoxDecoration(
              color: count == 0
                  ? scheme.outlineVariant
                  : scheme.primary.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}
