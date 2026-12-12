import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/quote_provider.dart';
import '../providers/settings_provider.dart';
import 'glass_card.dart';

/// Daily quote from the REST API, with loading / success / error states.
class QuoteCard extends StatelessWidget {
  const QuoteCard({super.key});

  @override
  Widget build(BuildContext context) {
    final show = context.select<SettingsProvider, bool>((s) => s.showQuote);
    if (!show) return const SizedBox.shrink();
    final quotes = context.watch<QuoteProvider>();

    Widget content;
    switch (quotes.status) {
      case QuoteStatus.loading:
        content = const Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text('Loading today\'s quote...'),
          ],
        );
      case QuoteStatus.error:
        content = Row(
          children: [
            const Icon(Icons.cloud_off),
            const SizedBox(width: 12),
            Expanded(child: Text(quotes.error ?? 'Something went wrong.')),
            TextButton(
              onPressed: () => context.read<QuoteProvider>().fetch(),
              child: const Text('Retry'),
            ),
          ],
        );
      case QuoteStatus.offline:
        final q = quotes.quote!;
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('"${q.text}"',
                style: const TextStyle(fontStyle: FontStyle.italic)),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.cloud_off, size: 14),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(quotes.error ?? 'Saved copy',
                      style: Theme.of(context).textTheme.bodySmall),
                ),
                TextButton(
                  onPressed: () => context.read<QuoteProvider>().fetch(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ],
        );
      case QuoteStatus.success:
        final q = quotes.quote!;
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('"${q.text}"',
                style: const TextStyle(fontStyle: FontStyle.italic)),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: Text('- ${q.author}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        );
    }

    return GlassCard(
      margin: const EdgeInsets.symmetric(vertical: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.format_quote),
                const SizedBox(width: 8),
                Text('Daily quote',
                    style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                IconButton(
                  tooltip: 'New quote',
                  icon: const Icon(Icons.refresh),
                  onPressed: () => context.read<QuoteProvider>().fetch(),
                ),
              ],
            ),
            content,
          ],
        ),
      ),
    );
  }
}
