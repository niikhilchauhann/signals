import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '/features/home/presentation/widgets/getting_started.dart';
import '/features/market/domain/market_hours.dart';
import '/features/market/domain/market_models.dart';
import '/features/market/domain/technical_analysis.dart';
import '/features/market/market_providers.dart';
import '/features/portfolio/portfolio_providers.dart';
import '/features/watchlist/domain/repository/watchlist_provider.dart';
import '../domain/brief.dart';
import '../news_providers.dart';

Future<T?> _safe<T>(Future<T> f) async {
  try {
    return await f;
  } catch (_) {
    return null;
  }
}

/// Today's brief, written on the device from live market data. Parts that
/// fail to load are simply left out.
final briefProvider = FutureProvider.autoDispose<List<BriefCard>>((ref) async {
  final now = ref.read(clockProvider)();
  // Start every request at once, then collect them.
  final indicesF = _safe(ref.read(indexStripProvider.future));
  final globalF = _safe(ref.read(globalQuotesProvider.future));
  final sectorsF = _safe(ref.read(sectorQuotesProvider.future));
  final universeF = _safe(ref.read(universeSummariesProvider.future));
  final newsF = _safe(ref.read(marketNewsProvider.future));
  final indices = await indicesF;
  final global = await globalF;
  final sectors = await sectorsF;
  final universe = await universeF;
  final news = await newsF;

  List<Move> moves(Iterable<Quote>? qs) => [
    for (final q in qs ?? const <Quote>[])
      if (q.changePercent != null) (name: q.name, change: q.changePercent!),
  ];

  final stocks = <String, Move>{};
  for (final s in universe ?? const <TechnicalSummary>[]) {
    final series = s.series;
    final ch = series.changePercent(series.closes.length - 1);
    if (ch != null) {
      stocks[series.info.ticker] = (name: series.info.ticker, change: ch);
    }
  }
  final followed = {
    ...ref.read(watchlistProvider),
    for (final p in ref.read(paperAccountProvider).positions.values)
      displayTicker(p.symbol),
  };

  final input = BriefInput(
    indices: moves(indices?.map((r) => r.$1)),
    global: moves(global),
    sectors: moves(sectors),
    stocks: stocks.values.toList(),
    headlines: [for (final n in (news ?? const []).take(4)) n.title],
    mine: [
      for (final t in followed)
        if (stocks[t] != null) stocks[t]!,
    ],
    nowIst: MarketHours.toIst(now),
  );
  if (input.indices.isEmpty && input.stocks.isEmpty) {
    throw const AppException(AppErrorKind.offline, source: 'Yahoo Finance');
  }
  return buildBrief(input);
});

/// The brief as full-screen story cards: tap the right side for next, the
/// left side for back, or swipe.
class BriefScreen extends ConsumerStatefulWidget {
  const BriefScreen({super.key});

  @override
  ConsumerState<BriefScreen> createState() => _BriefScreenState();
}

class _BriefScreenState extends ConsumerState<BriefScreen> {
  final _pages = PageController();
  int _page = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(checklistProvider.notifier).mark('brief'));
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int i, int count) {
    if (i < 0) return;
    if (i >= count) {
      Navigator.pop(context);
      return;
    }
    _pages.animateToPage(
      i,
      duration: Motion.of(context, Motion.medium),
      curve: Motion.emphasized,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final brief = ref.watch(briefProvider);
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: brief.when(
            loading: () => Column(
              children: [
                const PageHeader(title: 'Daily brief'),
                const SizedBox(height: 40),
                CircularProgressIndicator(color: p.primary),
                const SizedBox(height: 16),
                Text(
                  'Reading the market…',
                  style: context.type.dim(context.type.body),
                ),
              ],
            ),
            error: (e, _) => Column(
              children: [
                const PageHeader(title: 'Daily brief'),
                Expanded(
                  child: ErrorStateView(
                    error: e,
                    onRetry: () => ref.invalidate(briefProvider),
                  ),
                ),
              ],
            ),
            data: (cards) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(
                    children: [
                      for (var i = 0; i < cards.length; i++) ...[
                        if (i > 0) const SizedBox(width: 4),
                        Expanded(
                          child: AnimatedContainer(
                            duration: Motion.of(context, Motion.medium),
                            height: 4,
                            decoration: BoxDecoration(
                              color: i <= _page ? p.primaryText : p.surfaceHi,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: 'Close',
                    icon: const PhosphorIcon(PhosphorIconsBold.x),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTapUp: (d) {
                      final w = MediaQuery.sizeOf(context).width;
                      _go(
                        d.localPosition.dx > w / 3 ? _page + 1 : _page - 1,
                        cards.length,
                      );
                    },
                    child: PageView.builder(
                      controller: _pages,
                      itemCount: cards.length,
                      onPageChanged: (i) => setState(() => _page = i),
                      itemBuilder: (context, i) => _CardView(card: cards[i]),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Text(
                    'Tap to continue · Written on your phone from market data. '
                    'Not advice.',
                    style: context.type.dim(context.type.caption),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardView extends StatelessWidget {
  final BriefCard card;

  const _CardView({required this.card});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final color = switch (card.mood) {
      BriefMood.up => p.gain,
      BriefMood.down => p.loss,
      BriefMood.flat => p.primaryText,
    };
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            card.title.toUpperCase(),
            style: t.label.copyWith(color: color, letterSpacing: 1.4),
          ).entrance(context),
          const SizedBox(height: 12),
          Text(
            card.headline,
            style: t.display.copyWith(fontSize: 30),
          ).entrance(context, index: 1),
          const SizedBox(height: 16),
          if (card.body.isNotEmpty)
            Text(
              card.body,
              style: t.body.copyWith(height: 1.6, fontSize: 17),
            ).entrance(context, index: 2),
          const SizedBox(height: 20),
          for (final (i, m) in card.items.indexed)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(AppRadius.chip),
                border: Border.all(color: p.border),
              ),
              child: Row(
                children: [
                  Expanded(child: Text(m.name, style: t.titleSmall)),
                  ChangePill(m.change),
                ],
              ),
            ).entrance(context, index: i + 3),
        ],
      ),
    );
  }
}

/// The entry card on Home.
class BriefCardEntry extends ConsumerWidget {
  const BriefCardEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.type;
    final title = briefTitle(MarketHours.toIst(ref.watch(clockProvider)()));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: AppCard(
        gradientBorder: true,
        glow: p.primary,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const BriefScreen()),
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: p.tint(p.orange),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const AppLottie(Art.news, size: 64),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: t.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    'The market in 6 quick cards · 1 min',
                    style: t.dim(t.caption),
                  ),
                ],
              ),
            ),
            PhosphorIcon(
              PhosphorIconsFill.playCircle,
              color: p.primaryText,
              size: 32,
            ),
          ],
        ),
      ),
    );
  }
}
