import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/habit.dart';
import '../providers/habit_provider.dart';
import '../providers/quote_provider.dart';
import '../providers/settings_provider.dart';
import '../services/analytics_service.dart';
import '../services/sound.dart';
import '../widgets/habit_tile.dart';
import '../widgets/progress_card.dart';
import '../widgets/quote_card.dart';
import '../widgets/stats_card.dart';
import '../widgets/stats_row.dart';
import 'category_screen.dart';
import 'habit_details_screen.dart';
import 'habit_form_screen.dart';
import 'settings_screen.dart';
import '../widgets/glass_card.dart';
import '../widgets/glass_app_bar.dart';

/// Main screen: TabBar with "Today" (habit list) and "Categories" (grid).
/// The selected category filter is lifted up here so both tabs share it
/// (Lecture 7: lifting state up).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? selectedCategory;

  void _setCategory(String? value) => setState(() => selectedCategory = value);

  Future<void> _addHabit() async {
    // Lecture 6: push a form, wait for the returned result with pop(result).
    Analytics.instance.screen('new_habit');
    final habit = await Navigator.push<Habit>(
      context,
      MaterialPageRoute(builder: (_) => const HabitFormScreen()),
    );
    if (habit == null || !mounted) return;
    final saved = await context.read<HabitProvider>().add(habit);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(saved
            ? 'Added "${habit.title}"'
            : 'Could not add "${habit.title}". Check your connection.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final offline = context.watch<HabitProvider>().isOffline;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: glassAppBar(
          context,
          title: const Text('Smart Habit Tracker'),
          actions: [
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings),
              onPressed: () {
                Analytics.instance.screen('settings');
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                      builder: (_) => const SettingsScreen()),
                );
              },
            ),
          ],
          bottom: TabBar(
            onTap: (index) {
              tapFeedback();
              Analytics.instance.screen(index == 0 ? 'today' : 'categories');
            },
            tabs: const [
              Tab(icon: Icon(Icons.today), text: 'Today'),
              Tab(icon: Icon(Icons.grid_view), text: 'Categories'),
            ],
          ),
        ),
        body: SafeArea(
          // The offline banner takes its own row instead of floating over the
          // content, so it can never sit on top of a heading or a table.
          child: Column(
            children: [
              if (offline) const _OfflineBanner(),
              Expanded(
                child: TabBarView(
                children: [
              TodayTab(
                selectedCategory: selectedCategory,
                onCategoryChanged: _setCategory,
              ),
              // Tapping a category opens its own screen with its own tool.
                  CategoriesTab(
                    onSelect: (category) {
                      Analytics.instance.screen('category');
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                            builder: (_) => CategoryScreen(category: category)),
                      );
                    },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _addHabit,
          icon: const Icon(Icons.add),
          label: const Text('Add habit'),
        ),
      ),
    );
  }
}

/// How the habit list can be ordered (bonus feature: sorting).
enum HabitSort { newest, name, streak, unfinished }

class TodayTab extends StatefulWidget {
  const TodayTab({
    super.key,
    required this.selectedCategory,
    required this.onCategoryChanged,
  });
  final String? selectedCategory;
  final ValueChanged<String?> onCategoryChanged;

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  String _query = '';
  HabitSort _sort = HabitSort.newest;

  /// Search and sort on top of the category filter.
  List<Habit> _visible(HabitProvider provider) {
    // A copy, because byCategory returns an unmodifiable view when there is
    // no category filter and sorting below needs a list it can reorder.
    var items = List<Habit>.of(provider.byCategory(widget.selectedCategory));
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      items = items
          .where((h) =>
              h.title.toLowerCase().contains(q) ||
              h.description.toLowerCase().contains(q) ||
              h.category.toLowerCase().contains(q))
          .toList();
    }
    switch (_sort) {
      case HabitSort.newest:
        items.sort((a, b) {
          final da = a.createdAt;
          final db = b.createdAt;
          if (da == null && db == null) return 0;
          if (da == null) return 1;
          if (db == null) return -1;
          return db.compareTo(da);
        });
      case HabitSort.name:
        items.sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      case HabitSort.streak:
        items.sort(
            (a, b) => provider.streakOf(b.id).compareTo(provider.streakOf(a.id)));
      case HabitSort.unfinished:
        items.sort((a, b) {
          if (a.isDone == b.isDone) return 0;
          return a.isDone ? 1 : -1;
        });
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(provider.error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => context.read<HabitProvider>().load(),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    final items = _visible(provider);

    // Wide screens: keep the list a readable width (Lecture 4).
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        // Lecture 5: pull to refresh. Here it reloads habits and the quote.
        child: RefreshIndicator(
          onRefresh: () async {
            await context.read<HabitProvider>().load();
            if (context.mounted) await context.read<QuoteProvider>().fetch();
          },
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: items.length + 1,
            separatorBuilder: (context, index) =>
                index == 0 ? const SizedBox.shrink() : const Divider(height: 1),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ProgressCard(),
                    const StatsRow(),
                    const StatsCard(),
                    const QuoteCard(),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownMenu<String?>(
                            width: 200,
                            label: const Text('Category'),
                            initialSelection: widget.selectedCategory,
                            dropdownMenuEntries: [
                              const DropdownMenuEntry<String?>(
                                  value: null, label: 'All categories'),
                              ...context
                                  .watch<SettingsProvider>()
                                  .categories
                                  .map(
                                    (c) => DropdownMenuEntry<String?>(
                                        value: c, label: c),
                                  ),
                            ],
                            onSelected: widget.onCategoryChanged,
                          ),
                        ),
                        PopupMenuButton<HabitSort>(
                          tooltip: 'Sort habits',
                          icon: const Icon(Icons.sort),
                          initialValue: _sort,
                          onSelected: (value) => setState(() => _sort = value),
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                                value: HabitSort.newest,
                                child: Text('Newest first')),
                            PopupMenuItem(
                                value: HabitSort.name,
                                child: Text('Name A to Z')),
                            PopupMenuItem(
                                value: HabitSort.streak,
                                child: Text('Longest streak')),
                            PopupMenuItem(
                                value: HabitSort.unfinished,
                                child: Text('Unfinished first')),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      onChanged: (value) => setState(() => _query = value),
                      decoration: InputDecoration(
                        hintText: 'Search habits',
                        prefixIcon: const Icon(Icons.search),
                        isDense: true,
                        border: const OutlineInputBorder(),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                icon: const Icon(Icons.close),
                                onPressed: () => setState(() => _query = ''),
                              ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text(
                            provider.total == 0
                                ? 'No habits yet. Tap "Add habit" to create one.'
                                : _query.isNotEmpty
                                    ? 'Nothing matches "$_query".'
                                    : 'No habits in this category.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                );
              }
              final habit = items[index - 1];
              return _DismissibleHabit(habit: habit);
            },
          ),
        ),
      ),
    );
  }
}

/// Lecture 5: swipe to delete with Dismissible (key + confirm + onDismissed).
class _DismissibleHabit extends StatelessWidget {
  const _DismissibleHabit({required this.habit});
  final Habit habit;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(habit.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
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
            ) ??
            false;
      },
      onDismissed: (_) {
        final provider = context.read<HabitProvider>();
        provider.remove(habit.id!);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Deleted "${habit.title}"'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () => provider.add(habit),
            ),
          ),
        );
      },
      child: HabitTile(
        habit: habit,
        onTap: () {
          Analytics.instance.screen('habit_details');
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => HabitDetailsScreen(habitId: habit.id!),
            ),
          );
        },
      ),
    );
  }
}

/// Lecture 4: GridView of categories plus a small Table of totals.
class CategoriesTab extends StatelessWidget {
  const CategoriesTab({super.key, required this.onSelect});
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();
    final width = MediaQuery.sizeOf(context).width;
    final columns = width < 600 ? 2 : 3;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 840),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GlassCard(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                child: Table(
              border: TableBorder(
                horizontalInside: BorderSide(
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.35),
                ),
              ),
              children: [
                const TableRow(children: [
                  Padding(padding: EdgeInsets.all(8), child: Text('Total')),
                  Padding(padding: EdgeInsets.all(8), child: Text('Done today')),
                  Padding(padding: EdgeInsets.all(8), child: Text('Remaining')),
                ]),
                TableRow(children: [
                  Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text('${provider.total}')),
                  Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text('${provider.doneCount}')),
                  Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text('${provider.total - provider.doneCount}')),
                ]),
              ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Add category'),
                onPressed: () => _askNewCategory(context),
              ),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: columns,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: [
                for (final category in context.watch<SettingsProvider>().categories)
                  _CategoryCard(
                    category: category,
                    habits: provider.byCategory(category),
                    onTap: () => onSelect(category),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.habits,
    required this.onTap,
  });
  final String category;
  final List<Habit> habits;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final done = habits.where((h) => h.isDone).length;
    final progress = habits.isEmpty ? 0.0 : done / habits.length;
    return GlassCard(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          tapFeedback();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(categoryIcon(category), size: 36),
              const SizedBox(height: 8),
              Text(category,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              Text('$done / ${habits.length} done'),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: progress),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lecture 5: AlertDialog with a TextField to add a custom category.
Future<void> _askNewCategory(BuildContext context) async {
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
  if (name != null && context.mounted) {
    await context.read<SettingsProvider>().addCategory(name);
  }
}

/// Shown while the habit list on screen came from the device cache, i.e. the
/// app is working offline. Firestore keeps the writes queued and sends them
/// when the connection is back, so nothing is lost.
class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 16, color: theme.colorScheme.onSecondaryContainer),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Offline - showing your saved habits',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSecondaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}
