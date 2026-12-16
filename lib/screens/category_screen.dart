import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/habit_provider.dart';
import '../providers/settings_provider.dart';
import '../services/daily_log_service.dart';
import '../services/step_service.dart';
import '../widgets/habit_tile.dart';
import 'habit_details_screen.dart';
import '../widgets/glass_card.dart';
import '../widgets/glass_app_bar.dart';

/// One screen per category. The top card is a tool that fits the category:
///   Religion -> the five daily prayers      Sports -> step counter
///   Health   -> water glasses               Food   -> meal counter
///   anything else (custom) -> a free-text daily note
/// Below it are the habits of that category.
class CategoryScreen extends StatelessWidget {
  const CategoryScreen({super.key, required this.category});
  final String category;

  @override
  Widget build(BuildContext context) {
    final habits = context.watch<HabitProvider>().byCategory(category);
    return Scaffold(
      appBar: glassAppBar(context, title: Text(category)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _tool(context),
                const SizedBox(height: 16),
                Text('Habits', style: Theme.of(context).textTheme.titleMedium),
                if (habits.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No habits here yet. Add one from the home screen.'),
                  ),
                for (final h in habits)
                  HabitTile(
                    habit: h,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                          builder: (_) => HabitDetailsScreen(habitId: h.id!)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tool(BuildContext context) {
    switch (category) {
      case 'Religion':
        return const _PrayerTool();
      case 'Sports':
        final goal = context.watch<SettingsProvider>().profile?.stepGoal ?? 8000;
        return _StepTool(goal: goal);
      case 'Health':
        return const _CounterTool(
            logKey: 'water', title: 'Water', icon: Icons.water_drop,
            target: 8, step: 1, unit: 'glasses');
      case 'Food':
        return const _CounterTool(
            logKey: 'meals', title: 'Healthy meals', icon: Icons.restaurant,
            target: 3, step: 1, unit: 'meals');
      default:
        return _NoteTool(category: category);
    }
  }
}

/// Counter with a progress bar and +/- buttons (Lecture 7: local widget state).
class _CounterTool extends StatefulWidget {
  const _CounterTool({
    required this.logKey,
    required this.title,
    required this.icon,
    required this.target,
    required this.step,
    required this.unit,
  });
  final String logKey, title, unit;
  final IconData icon;
  final int target, step;

  @override
  State<_CounterTool> createState() => _CounterToolState();
}

class _CounterToolState extends State<_CounterTool> {
  final _log = DailyLogService();
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _log.getCount(widget.logKey).then((v) {
      if (mounted) setState(() => _count = v);
    });
  }

  void _change(int delta) {
    setState(() => _count = (_count + delta).clamp(0, 1000000));
    _log.setCount(widget.logKey, _count);
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_count / widget.target).clamp(0.0, 1.0);
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(children: [
              Icon(widget.icon, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Text(widget.title,
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              Text('$_count / ${widget.target} ${widget.unit}'),
            ]),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: progress, minHeight: 10),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.outlined(
                  tooltip: 'Remove ${widget.step}',
                  icon: const Icon(Icons.remove),
                  onPressed: () => _change(-widget.step),
                ),
                const SizedBox(width: 16),
                IconButton.filled(
                  tooltip: 'Add ${widget.step}',
                  icon: const Icon(Icons.add),
                  onPressed: () => _change(widget.step),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The five daily prayers as checkboxes.
class _PrayerTool extends StatefulWidget {
  const _PrayerTool();

  @override
  State<_PrayerTool> createState() => _PrayerToolState();
}

class _PrayerToolState extends State<_PrayerTool> {
  static const prayers = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
  final _log = DailyLogService();
  List<String> _done = [];

  @override
  void initState() {
    super.initState();
    _log.getList('prayers').then((v) {
      if (mounted) setState(() => _done = v);
    });
  }

  void _toggle(String prayer, bool on) {
    setState(() => on ? _done.add(prayer) : _done.remove(prayer));
    _log.setList('prayers', _done);
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.mosque, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Daily prayers',
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              Text('${_done.length} / 5'),
            ]),
            for (final p in prayers)
              CheckboxListTile(
                dense: true,
                title: Text(p),
                value: _done.contains(p),
                onChanged: (v) => _toggle(p, v ?? false),
              ),
          ],
        ),
      ),
    );
  }
}

/// Custom categories get a simple daily note saved per day.
class _NoteTool extends StatefulWidget {
  const _NoteTool({required this.category});
  final String category;

  @override
  State<_NoteTool> createState() => _NoteToolState();
}

class _NoteToolState extends State<_NoteTool> {
  final _log = DailyLogService();
  final _controller = TextEditingController();

  String get _name => 'note_${widget.category}';

  @override
  void initState() {
    super.initState();
    _log.getList(_name).then((v) {
      if (mounted && v.isNotEmpty) _controller.text = v.first;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: _controller,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: "Today's note for ${widget.category}",
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: 'Save note',
              icon: const Icon(Icons.save),
              onPressed: () {
                _log.setList(_name, [_controller.text]);
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('Note saved')));
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Step counter. The number comes from [StepService], which listens to the
/// hardware step sensor for the whole life of the app, so steps taken on other
/// screens still count. When the device has no sensor, or the permission is
/// refused, the tool says so and offers a hand counter instead of showing a
/// number nobody measured.
class _StepTool extends StatelessWidget {
  const _StepTool({required this.goal});
  final int goal;                                           // The daily goal from the profile.

  @override
  Widget build(BuildContext context) {
    final stepService = context.watch<StepService>();       // Redraws on every reading.
    final safeGoal = goal <= 0 ? 1 : goal;                  // Never divide by zero.
    final progress = stepService.hasCount
        ? (stepService.steps / safeGoal).clamp(0.0, 1.0)    // The filled part of the bar.
        : 0.0;                                              // Nothing counted yet, so nothing filled.
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(children: [
              const Icon(Icons.directions_walk, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Steps today',
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              // A dash, not a number, until something real has been counted.
              Text(stepService.hasCount
                  ? '${stepService.steps} / $safeGoal'
                  : '— / $safeGoal'),
            ]),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: progress, minHeight: 10),
            const SizedBox(height: 8),
            Text(stepService.status,
                style: Theme.of(context).textTheme.bodySmall),
            if (!stepService.hasSensor)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.outlined(
                    tooltip: 'Remove 500',
                    icon: const Icon(Icons.remove),
                    onPressed: () => stepService.addManually(-500),
                  ),
                  const SizedBox(width: 16),
                  IconButton.filled(
                    tooltip: 'Add 500',
                    icon: const Icon(Icons.add),
                    onPressed: () => stepService.addManually(500),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
