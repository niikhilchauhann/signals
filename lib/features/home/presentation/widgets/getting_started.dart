import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/navigation.dart';
import '/core/settings/app_settings.dart';
import '/core/ui/ui.dart';
import '/features/learn/learn_providers.dart';
import '/features/market/presentation/search_screen.dart';
import '/features/news/presentation/brief_screen.dart';
import '/features/portfolio/portfolio_providers.dart';
import '/features/watchlist/domain/repository/watchlist_provider.dart';

/// One-off "did it once" flags (opened a chart, read the brief, hid the
/// checklist), saved on the device.
class ChecklistNotifier extends Notifier<Map<String, bool>> {
  static const _key = 'checklist';

  @override
  Map<String, bool> build() {
    final saved = ref.read(appSettingsProvider).json(_key);
    return {
      if (saved is Map)
        for (final e in saved.entries)
          if (e.value is bool) '${e.key}': e.value as bool,
    };
  }

  Future<void> mark(String key) async {
    if (state[key] == true) return;
    state = {...state, key: true};
    await ref.read(appSettingsProvider).setJson(_key, state);
  }
}

final checklistProvider =
    NotifierProvider<ChecklistNotifier, Map<String, bool>>(
      ChecklistNotifier.new,
    );

class _Item {
  final String title;
  final String hint;
  final IconData icon;
  final bool done;
  final void Function(BuildContext) go;

  const _Item(this.title, this.hint, this.icon, this.done, this.go);
}

/// A short "Getting started" list on Home that teaches each feature by
/// doing it once. Hides itself when everything is done or on request.
class GettingStartedCard extends ConsumerWidget {
  const GettingStartedCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.type;
    final flags = ref.watch(checklistProvider);
    if (flags['hidden'] == true) return const SizedBox.shrink();

    void push(BuildContext c, Widget w) =>
        Navigator.push(c, MaterialPageRoute(builder: (_) => w));
    void tab(int i) => ref.read(currentTabProvider.notifier).go(i);

    final items = [
      _Item(
        'Read today\'s brief',
        'The market in one minute',
        Icons.auto_stories_rounded,
        flags['brief'] == true,
        (c) => push(c, const BriefScreen()),
      ),
      _Item(
        'Open a stock chart',
        'Search any NSE stock',
        Icons.candlestick_chart_rounded,
        flags['chart'] == true,
        (c) => push(c, const SearchScreen()),
      ),
      _Item(
        'Add a stock to your watchlist',
        'Tap the bookmark on a stock page',
        Icons.bookmark_add_rounded,
        ref.watch(watchlistsProvider).lists.values.any((l) => l.isNotEmpty),
        (_) => tab(AppTab.watchlist),
      ),
      _Item(
        'Place a paper trade',
        'Practise with virtual money',
        Icons.account_balance_wallet_rounded,
        ref.watch(paperAccountProvider).orders.isNotEmpty,
        (_) => tab(AppTab.portfolio),
      ),
      _Item(
        'Set a price alert',
        'Tap the bell on a stock page',
        Icons.notifications_active_rounded,
        ref.watch(alertsProvider).isNotEmpty,
        (c) => push(c, const SearchScreen()),
      ),
      _Item(
        'Pass your first lesson',
        'Learn tab → Beginner path',
        Icons.school_rounded,
        ref.watch(learnProgressProvider).passed.isNotEmpty,
        (_) => tab(AppTab.learn),
      ),
    ];
    final done = items.where((i) => i.done).length;
    if (done == items.length) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Getting started', style: t.title),
                      Text(
                        '$done of ${items.length} done · learn the app by '
                        'using it',
                        style: t.dim(t.caption),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      ref.read(checklistProvider.notifier).mark('hidden'),
                  child: const Text('Hide'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: done / items.length,
                minHeight: 6,
                color: p.gain,
                backgroundColor: p.surfaceHi,
              ),
            ),
            const SizedBox(height: 8),
            // Only what is left, so the card stays short.
            for (final item in items.where((i) => !i.done).take(3))
              Semantics(
                button: !item.done,
                label: '${item.title}${item.done ? ', done' : ''}',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                  onTap: item.done ? null : () => item.go(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        AnimatedContainer(
                          duration: Motion.of(context, Motion.medium),
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: item.done ? p.gain : p.tint(p.primaryText),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            item.done ? Icons.check_rounded : item.icon,
                            size: 16,
                            color: item.done ? p.bg : p.primaryText,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: t.bodySmall.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: item.done ? p.textDim : p.text,
                                  decoration: item.done
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              if (!item.done)
                                Text(item.hint, style: t.dim(t.caption)),
                            ],
                          ),
                        ),
                        if (!item.done)
                          Icon(Icons.chevron_right_rounded, color: p.textDim),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
