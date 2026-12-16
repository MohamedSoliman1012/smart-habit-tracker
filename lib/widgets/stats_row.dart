import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../services/step_service.dart';
import 'glass_card.dart';

/// Three small cards with the key numbers from the user's profile:
/// BMI, today's steps and activity level.
///
/// The step card shows what the phone actually measured. When the device has no
/// step sensor, or the permission was refused, it shows a dash and says so: a
/// plausible-looking number nobody measured is worse than no number at all.
///
/// Lecture 4: a Row of Expanded cards on a phone. LayoutBuilder measures the
/// space actually available, so on a very narrow window (or a phone with a
/// large text scale) the cards stack instead of squeezing.
class StatsRow extends StatelessWidget {
  const StatsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<SettingsProvider>().profile;
    final steps = context.watch<StepService>(); // Today's count, live.
    if (profile == null) return const SizedBox.shrink();

    final cards = <Widget>[
      _StatCard(
        icon: Icons.monitor_weight_outlined,
        value: profile.bmi.toStringAsFixed(1),
        label: 'BMI ${profile.bmiLabel}',
      ),
      _StatCard(
        icon: Icons.directions_walk,
        // Only a real count is shown; otherwise a dash.
        value: steps.hasCount ? _withThousands(steps.steps) : '\u2014',
        label: _stepLabel(steps.source, profile.stepGoal),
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

/// The small line under the step count. It names where the number came from,
/// so "8000" can never be mistaken for steps walked.
String _stepLabel(StepSource source, int goal) {
  switch (source) {
    case StepSource.sensor:
      return 'of ${_withThousands(goal)} steps';
    case StepSource.manual:
      return 'steps, counted by hand';
    case StepSource.checking:
      return 'checking the sensor';
    case StepSource.unavailable:
      return 'no step sensor';
  }
}

/// 12345 becomes 12,345, so a five digit count stays readable in a small card.
String _withThousands(int value) {
  final digits = value.toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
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
