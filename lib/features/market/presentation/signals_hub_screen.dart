import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '/features/copilot/copilot_screen.dart';
import '../domain/market_hours.dart';
import '../domain/technical_analysis.dart';
import '../domain/universe.dart';
import '../market_providers.dart';
import '/features/home/presentation/all_trades_screen.dart';
import 'screener_screen.dart';
import 'widgets/technical_widgets.dart';
import 'widgets/universe_widgets.dart';

/// Centre tab: today's technical picture across 50 large-cap stocks.
class SignalsHubScreen extends ConsumerWidget {
  const SignalsHubScreen({super.key});

  void _openScreener(BuildContext context, {String? scanId}) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => ScreenerScreen(initialScanId: scanId)),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.type;
    final summaries = ref.watch(universeSummariesProvider);
    const pad = EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding);

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(universeProvider);
              try {
                await ref.read(universeSummariesProvider.future);
              } catch (_) {}
            },
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.navClearance),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    8,
                    AppSpacing.screenPadding,
                    0,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Signals', style: t.display),
                            Text(
                              '${largeCapUniverse.length} large caps · ${MarketHours.status(DateTime.now())}',
                              style: t.dim(t.bodySmall),
                            ),
                          ],
                        ),
                      ),
                      CircleIconButton(
                        icon: PhosphorIconsDuotone.sparkle,
                        tooltip: 'Ask Signals',
                        onPressed: () => openCopilot(context),
                      ),
                      const SizedBox(width: 8),
                      CircleIconButton(
                        icon: PhosphorIconsDuotone.slidersHorizontal,
                        tooltip: 'Open screener',
                        onPressed: () => _openScreener(context),
                      ),
                    ],
                  ),
                ).entrance(context),
                const SizedBox(height: AppSpacing.sectionGap),
                ...summaries.when(
                  loading: () => [
                    Padding(
                      padding: pad,
                      child: Text(
                        'Scanning ${largeCapUniverse.length} stocks…',
                        style: t.dim(t.bodySmall),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const SkeletonList(count: 4, itemHeight: 140),
                  ],
                  error: (e, _) => [
                    Padding(
                      padding: pad,
                      child: ErrorStateView(
                        error: e,
                        onRetry: () => ref.invalidate(universeProvider),
                      ),
                    ),
                  ],
                  data: (list) => _content(context, ref, list),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: pad,
                  child: AppCard(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AllTradesScreen(),
                      ),
                    ),
                    child: Row(
                      children: [
                        const IconTile(
                          icon: PhosphorIconsDuotone.fire,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Trending-stock picks', style: t.titleSmall),
                              Text(
                                'Scores today\'s trending and most-active stocks. Needs an IndianAPI key.',
                                style: t.dim(t.caption),
                              ),
                            ],
                          ),
                        ),
                        const PhosphorIcon(PhosphorIconsBold.caretRight),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: pad,
                  child: Text(
                    'Signals are computed from daily candles and are educational, not '
                    'recommendations. Past hit rates do not guarantee future results.',
                    style: t.dim(t.caption),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    WidgetRef ref,
    List<TechnicalSummary> list,
  ) {
    final p = context.palette;
    final t = context.type;
    const pad = EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding);
    final advancers = list
        .where((s) => (s.series.changePercent(s.series.last) ?? 0) > 0)
        .length;
    final aboveEma50 = list.where((s) {
      final e = s.series.ema50[s.series.last];
      return e != null && s.series.closes.last > e;
    }).length;
    final breadth = list.isEmpty ? 0.0 : (aboveEma50 / list.length) * 2 - 1;
    final bullish = list.where((s) => s.bias == Bias.bullish).take(5).toList();
    final bearish = list.reversed
        .where((s) => s.bias == Bias.bearish)
        .take(3)
        .toList();
    final backtests = ref.watch(backtestsProvider).value;

    return [
      Padding(
        padding: pad,
        child: AppCard(
          gradientBorder: true,
          glow: p.primary,
          radius: AppRadius.cardLarge,
          child: Row(
            children: [
              MarketGauge(
                value: breadth,
                // Trend breadth (share above the 50-day average), not today's
                // moves, so say so.
                label: breadth > 0.2
                    ? 'Most in uptrends'
                    : (breadth < -0.2 ? 'Most in downtrends' : 'Mixed trends'),
                size: 130,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Market breadth', style: t.titleSmall),
                    const SizedBox(height: 8),
                    _Stat(
                      'Advancing today',
                      '$advancers / ${list.length}',
                      p.gain,
                    ),
                    _Stat(
                      'Above 50-day avg',
                      '$aboveEma50 / ${list.length}',
                      p.primaryText,
                    ),
                    _Stat(
                      'Bullish reads',
                      '${list.where((s) => s.bias == Bias.bullish).length}',
                      p.gain,
                    ),
                    _Stat(
                      'Bearish reads',
                      '${list.where((s) => s.bias == Bias.bearish).length}',
                      p.loss,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ).entrance(context, index: 1),
      ),
      const SizedBox(height: AppSpacing.sectionGap + 4),
      const Padding(
        padding: pad,
        child: SectionHeader(
          icon: PhosphorIconsDuotone.trendUp,
          accent: Accent.green,
          title: 'Strongest setups',
          subtitle: 'Most bullish technical reads right now',
        ),
      ),
      const SizedBox(height: 12),
      if (bullish.isEmpty)
        const Padding(
          padding: pad,
          child: AppCard(
            child: EmptyStateView(
              art: Art.candles,
              icon: PhosphorIconsDuotone.hourglass,
              title: 'No bullish setups',
              message:
                  'None of the 50 stocks has a clearly bullish read today.',
            ),
          ),
        ),
      for (final (i, s) in bullish.indexed)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            0,
            AppSpacing.screenPadding,
            12,
          ),
          child: SetupCard(summary: s).entrance(context, index: i + 2),
        ),
      const SizedBox(height: AppSpacing.sectionGap),
      Padding(
        padding: pad,
        child: SectionHeader(
          icon: PhosphorIconsDuotone.funnel,
          accent: Accent.blue,
          title: 'Scans',
          subtitle:
              'Hit rate = how often price moved the expected way 10 days later, over 2 years',
          actionLabel: 'Screener',
          onAction: () => _openScreener(context),
        ),
      ),
      const SizedBox(height: 12),
      Padding(
        padding: pad,
        child: GridView.builder(
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 132,
          ),
          itemCount: presetScans.length,
          itemBuilder: (context, i) {
            final scan = presetScans[i];
            final matches = list.where((s) => scan.matchesNow(s.series)).length;
            final bt = backtests?[scan.id];
            return ScanTile(
              scan: scan,
              matches: matches,
              backtest: bt,
              onTap: () => _openScreener(context, scanId: scan.id),
            );
          },
        ),
      ),
      if (bearish.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.sectionGap + 4),
        const Padding(
          padding: pad,
          child: SectionHeader(
            icon: PhosphorIconsDuotone.trendDown,
            accent: Accent.red,
            title: 'Weakest charts',
            subtitle: 'Most bearish reads: handle with care',
          ),
        ),
        const SizedBox(height: 12),
        for (final s in bearish)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              0,
              AppSpacing.screenPadding,
              10,
            ),
            child: UniverseRow(summary: s),
          ),
      ],
    ];
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _Stat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: t.dim(t.caption))),
          Text(value, style: t.numSmall.copyWith(color: color)),
        ],
      ),
    );
  }
}

/// A preset scan with today's match count and its historical hit rate.
class ScanTile extends StatelessWidget {
  final Scan scan;
  final int matches;
  final BacktestResult? backtest;
  final VoidCallback onTap;
  final bool selected;

  const ScanTile({
    super.key,
    required this.scan,
    required this.matches,
    required this.backtest,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final color = biasColor(context, scan.bias);
    final rate = backtest?.hitRate;
    return AppCard(
      onTap: onTap,
      gradientBorder: selected,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconTile(
                icon: switch (scan.bias) {
                  Bias.bullish => PhosphorIconsDuotone.trendUp,
                  Bias.bearish => PhosphorIconsDuotone.trendDown,
                  _ => PhosphorIconsDuotone.waveform,
                },
                color: color,
                size: 28,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  scan.title,
                  style: t.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: context.palette.tint(color),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$matches',
                  style: t.numSmall.copyWith(color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Text(
              scan.description,
              style: t.dim(t.caption),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            rate == null
                ? (backtest == null
                      ? 'Checking history…'
                      : 'Too few past signals')
                : 'Hit rate ${(rate * 100).round()}% · ${backtest!.signals} signals',
            style: t.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
