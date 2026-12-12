import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import 'glass_card.dart';

/// Three small cards with the key numbers from the user's profile:
/// BMI, daily step goal and activity level.
///
/// Lecture 4: a Row of Expanded cards on a phone. LayoutBuilder measures the
/// space actually available, so on a very narrow window (or a phone with a
/// large text scale) the cards stack instead of squeezing.
class StatsRow extends StatelessWidget {
  const StatsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<SettingsProvider>().profile;
    if (profile == null) return const SizedBox.shrink();

    final cards = <Widget>[
      _StatCard(
        icon: Icons.monitor_weight_outlined,
        value: profile.bmi.toStringAsFixed(1),
        label: 'BMI ${profile.bmiLabel}',
      ),
      _StatCard(
        icon: Icons.directions_walk,
        value: '${profile.stepGoal}',
        label: 'Daily steps',
      ),
      _StatCard(
        icon: Icons.bolt,
        value: profile.activityLevel,
        label: 'Activity',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 320) {
          return Column(
            children: [for (final card in cards) card],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final card in cards) Expanded(child: card),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Column(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 4),
            Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 18)),
            Text(label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
