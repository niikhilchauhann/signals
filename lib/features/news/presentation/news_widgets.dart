import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '/core/ui/ui.dart';
import '/features/market/domain/market_models.dart';
import '/features/market/domain/universe.dart';
import '/features/portfolio/portfolio_providers.dart';
import '/features/watchlist/domain/repository/watchlist_provider.dart';
import '../domain/news.dart';
import '../news_providers.dart';

/// Opens an article in the browser.
Future<void> openArticle(BuildContext context, String link) async {
  final ok = await launchUrl(
    Uri.parse(link),
    mode: LaunchMode.externalApplication,
  ).catchError((_) => false);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open the article.')),
    );
  }
}

/// Names of stocks the user follows (watchlist and paper positions), used
/// to flag relevant headlines.
final followedNamesProvider = Provider<List<String>>((ref) {
  final tickers = {
    ...ref.watch(watchlistProvider),
    for (final p in ref.watch(paperAccountProvider).positions.values)
      displayTicker(p.symbol),
  };
  return [for (final t in tickers) knownSymbol('$t.NS')?.name ?? t];
});

class NewsTile extends ConsumerWidget {
  final NewsItem item;

  const NewsTile({super.key, required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.type;
    final followed = ref
        .watch(followedNamesProvider)
        .where(item.mentions)
        .toList();
    final (toneLabel, toneColor) = switch (item.tone) {
      NewsTone.positive => ('Positive tone', p.gain),
      NewsTone.negative => ('Negative tone', p.loss),
      NewsTone.neutral => ('Neutral', p.textDim),
    };
    final toneIcon = switch (item.tone) {
      NewsTone.positive => PhosphorIconsBold.trendUp,
      NewsTone.negative => PhosphorIconsBold.trendDown,
      NewsTone.neutral => PhosphorIconsBold.minus,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: () => openArticle(context, item.link),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    item.title,
                    style: t.titleSmall.copyWith(height: 1.35),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
                SourceLogo(item: item),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${item.source} · ${Fmt.relative(item.published.toLocal())}',
                  style: t.dim(t.caption),
                ),
                _Chip(toneLabel, toneColor, icon: toneIcon),
                if (followed.isNotEmpty)
                  _Chip('You follow ${followed.first}', p.primaryText),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;

  const _Chip(this.text, this.color, {this.icon});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: context.palette.tint(color),
      borderRadius: BorderRadius.circular(AppRadius.pill),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          PhosphorIcon(icon, size: 12, color: color),
          const SizedBox(width: 4),
        ],
        Text(
          text,
          style: context.type.caption.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

/// The publisher's logo (its site icon), or its initials when offline.
class SourceLogo extends StatelessWidget {
  final NewsItem item;
  final double size;

  const SourceLogo({super.key, required this.item, this.size = 48});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fallback = StockLogo(item.source, size: size);
    final domain = item.sourceDomain;
    if (domain == null) return fallback;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(size * 0.3),
          border: Border.all(color: p.border),
        ),
        child: Image.network(
          'https://www.google.com/s2/favicons?domain=$domain&sz=64',
          fit: BoxFit.contain,
          // Keep the decoded image small; it is drawn at ~30 px.
          cacheWidth: 64,
          errorBuilder: (_, _, _) => FittedBox(child: fallback),
        ),
      ),
    );
  }
}

/// Top market headlines on Home.
class MarketNewsSection extends ConsumerWidget {
  const MarketNewsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final news = ref.watch(marketNewsProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            icon: PhosphorIconsDuotone.newspaper,
            accent: Accent.red,
            title: 'Market news',
            subtitle: 'Latest Indian market headlines',
            actionLabel: 'See all',
            onAction: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NewsScreen()),
            ),
          ),
          const SizedBox(height: 12),
          news.when(
            loading: () =>
                const SkeletonList(count: 3, padding: EdgeInsets.zero),
            error: (e, _) => ErrorStateView(
              error: e,
              compact: true,
              onRetry: () => ref.invalidate(marketNewsProvider),
            ),
            data: (items) => Column(
              children: [
                for (final (i, n) in items.take(4).indexed)
                  NewsTile(item: n).entrance(context, index: i),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Headlines about one company, on its stock page.
class CompanyNewsSection extends ConsumerWidget {
  final String name;

  const CompanyNewsSection({super.key, required this.name});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.type;
    final news = ref.watch(companyNewsProvider(name));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(
          icon: PhosphorIconsDuotone.newspaper,
          accent: Accent.red,
          title: 'Latest news',
        ),
        const SizedBox(height: 12),
        news.when(
          loading: () => const SkeletonList(count: 2, padding: EdgeInsets.zero),
          error: (e, _) => ErrorStateView(
            error: e,
            compact: true,
            onRetry: () => ref.invalidate(companyNewsProvider(name)),
          ),
          data: (items) => items.isEmpty
              ? Text(
                  'No headlines in the last week.',
                  style: t.dim(t.bodySmall),
                )
              : Column(
                  children: [for (final n in items.take(4)) NewsTile(item: n)],
                ),
        ),
      ],
    );
  }
}

enum _Filter { all, mine, positive, negative }

/// All market headlines with filters.
class NewsScreen extends ConsumerStatefulWidget {
  const NewsScreen({super.key});

  @override
  ConsumerState<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends ConsumerState<NewsScreen> {
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final news = ref.watch(marketNewsProvider);
    final followed = ref.watch(followedNamesProvider);
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              const PageHeader(
                title: 'Market news',
                subtitle: 'Headlines from the last 7 days',
              ),
              AppChipBar<_Filter>(
                selected: _filter,
                onSelected: (f) => setState(() => _filter = f),
                options: const [
                  ChipOption(_Filter.all, 'All'),
                  ChipOption(_Filter.mine, 'My stocks'),
                  ChipOption(_Filter.positive, 'Positive'),
                  ChipOption(_Filter.negative, 'Negative'),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => ref.invalidate(marketNewsProvider),
                  child: news.when(
                    loading: () => const SkeletonList(),
                    error: (e, _) => ErrorStateView(
                      error: e,
                      onRetry: () => ref.invalidate(marketNewsProvider),
                    ),
                    data: (items) {
                      final shown = [
                        for (final n in items)
                          if (switch (_filter) {
                            _Filter.all => true,
                            _Filter.mine => followed.any(n.mentions),
                            _Filter.positive => n.tone == NewsTone.positive,
                            _Filter.negative => n.tone == NewsTone.negative,
                          })
                            n,
                      ];
                      if (shown.isEmpty) {
                        return EmptyStateView(
                          art: Art.news,
                          icon: PhosphorIconsDuotone.newspaper,
                          title: 'No headlines here',
                          message: _filter == _Filter.mine
                              ? 'Add stocks to your watchlist to see news '
                                    'about them here.'
                              : 'Try another filter.',
                        );
                      }
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenPadding,
                          4,
                          AppSpacing.screenPadding,
                          40,
                        ),
                        children: [
                          for (final (i, n) in shown.indexed)
                            NewsTile(item: n).entrance(context, index: i),
                          const SizedBox(height: 8),
                          Text(
                            'Headlines via Google News. Tone is estimated '
                            'from headline words and is not advice.',
                            style: t.dim(t.caption),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
