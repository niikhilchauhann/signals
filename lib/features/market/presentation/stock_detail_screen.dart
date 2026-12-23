import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '/features/alerts/presentation/alerts_screen.dart';
import '/features/copilot/copilot_screen.dart';
import '/features/news/presentation/news_widgets.dart';
import '/features/portfolio/domain/paper_trading.dart';
import '/features/portfolio/portfolio_providers.dart';
import '/features/portfolio/presentation/order_ticket.dart';
import '/features/portfolio/presentation/portfolio_screen.dart'
    show signedRupees;
import '/features/watchlist/domain/repository/watchlist_provider.dart';
import '../domain/market_hours.dart';
import '../domain/market_models.dart';
import '../domain/technical_analysis.dart';
import '../domain/universe.dart';
import '../market_providers.dart';
import 'widgets/candle_chart.dart';
import 'widgets/technical_widgets.dart';

/// Opens the detail page for [info] (or a bare Yahoo [symbol]).
void openStock(BuildContext context, {SymbolInfo? info, String? symbol}) {
  final s =
      info ??
      knownSymbol(symbol!) ??
      SymbolInfo(symbol: symbol!, name: displayTicker(symbol));
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => StockDetailScreen(info: s)),
  );
}

class StockDetailScreen extends ConsumerStatefulWidget {
  final SymbolInfo info;

  const StockDetailScreen({super.key, required this.info});

  @override
  ConsumerState<StockDetailScreen> createState() => _StockDetailScreenState();
}

class _StockDetailScreenState extends ConsumerState<StockDetailScreen> {
  Timeframe _tf = Timeframe.m6;
  ChartMode _mode = ChartMode.candles;
  final Set<ChartOverlay> _overlays = {ChartOverlay.ema50};
  LowerPane _pane = LowerPane.volume;
  Candle? _hover;

  SymbolInfo get info => widget.info;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final quote = ref.watch(liveQuoteProvider(info.symbol));
    final candles = ref.watch(candlesProvider((info.symbol, _tf)));
    final watchlist = ref.watch(watchlistProvider);
    final ticker = info.ticker;
    final inWatchlist = watchlist.contains(ticker);
    final q = quote.value;

    // While the crosshair is active, the header shows that candle.
    final shownPrice = _hover?.close ?? q?.price;
    final shownChange = _hover != null && q?.previousClose != null
        ? (_hover!.close - q!.previousClose!) / q.previousClose! * 100
        : q?.changePercent;

    return Scaffold(
      bottomNavigationBar: info.isIndex || q?.price == null
          ? null
          : _TradeBar(info: info, price: q!.price!),
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              PageHeader(
                title: ticker,
                subtitle: q?.name ?? info.name,
                leading: info.isIndex
                    ? MarketBadge(info.name, size: 40)
                    : StockLogo(ticker, size: 40),
                trailing: info.isIndex
                    ? null
                    : CircleIconButton(
                        icon: inWatchlist
                            ? PhosphorIconsDuotone.bookmarkSimple
                            : PhosphorIconsRegular.bookmarkSimple,
                        tooltip: inWatchlist
                            ? 'Remove from watchlist'
                            : 'Add to watchlist',
                        onPressed: () {
                          Haptics.success();
                          final n = ref.read(watchlistsProvider.notifier);
                          inWatchlist ? n.remove(ticker) : n.add(ticker);
                        },
                      ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(liveQuoteProvider(info.symbol));
                    ref.invalidate(candlesProvider((info.symbol, _tf)));
                    ref.invalidate(dailySeriesProvider(info));
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      4,
                      AppSpacing.screenPadding,
                      40,
                    ),
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          PriceText(
                            shownPrice,
                            currency: !info.isIndex,
                            style: t.numLarge,
                          ),
                          const SizedBox(width: 10),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: ChangePill(shownChange),
                          ),
                        ],
                      ).entrance(context),
                      const SizedBox(height: 4),
                      Text(
                        _hover != null
                            ? 'Candle close'
                            : quote.hasError
                            ? 'Could not refresh the price'
                            : MarketHours.status(DateTime.now()),
                        style: t.dim(t.caption),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: AppChipBar<Timeframe>(
                              padding: EdgeInsets.zero,
                              selected: _tf,
                              onSelected: (tf) => setState(() => _tf = tf),
                              options: [
                                for (final tf in Timeframe.values)
                                  ChipOption(tf, tf.label),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          CircleIconButton(
                            icon: _mode == ChartMode.candles
                                ? PhosphorIconsDuotone.chartLineUp
                                : PhosphorIconsDuotone.chartBar,
                            tooltip: _mode == ChartMode.candles
                                ? 'Line chart'
                                : 'Candle chart',
                            onPressed: () => setState(
                              () => _mode = _mode == ChartMode.candles
                                  ? ChartMode.line
                                  : ChartMode.candles,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AppCard(
                        padding: const EdgeInsets.fromLTRB(8, 12, 4, 8),
                        child: candles.when(
                          loading: () => const SkeletonBox(height: 300),
                          error: (e, _) => SizedBox(
                            height: 300,
                            child: ErrorStateView(
                              error: e,
                              onRetry: () => ref.invalidate(
                                candlesProvider((info.symbol, _tf)),
                              ),
                            ),
                          ),
                          data: (c) => CandleChart(
                            candles: c,
                            mode: _mode,
                            // VWAP is session-based, so it only applies to intraday charts.
                            overlays: {
                              for (final o in _overlays)
                                if (o != ChartOverlay.vwap || _tf.isIntraday) o,
                            },
                            lowerPane: _pane,
                            intraday: _tf.isIntraday,
                            onSelect: (candle) =>
                                setState(() => _hover = candle),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final o in ChartOverlay.values)
                            if (o != ChartOverlay.vwap || _tf.isIntraday)
                              ToggleChip(
                                label: o.label,
                                selected: _overlays.contains(o),
                                onTap: () => setState(
                                  () => _overlays.contains(o)
                                      ? _overlays.remove(o)
                                      : _overlays.add(o),
                                ),
                              ),
                          for (final (pane, label) in const [
                            (LowerPane.volume, 'Volume'),
                            (LowerPane.rsi, 'RSI'),
                            (LowerPane.macd, 'MACD'),
                          ])
                            ToggleChip(
                              label: label,
                              selected: _pane == pane,
                              accent: true,
                              onTap: () => setState(
                                () => _pane = _pane == pane
                                    ? LowerPane.none
                                    : pane,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Press and hold the chart, then drag to inspect candles.',
                        style: t.dim(t.caption),
                      ),
                      const SizedBox(height: AppSpacing.sectionGap),
                      if (q?.price != null && !info.isIndex)
                        _YourPosition(info: info, price: q!.price!),
                      if (q != null) _Stats(quote: q, index: info.isIndex),
                      if (!info.isIndex) ...[
                        const SizedBox(height: AppSpacing.sectionGap),
                        const SectionHeader(
                          icon: PhosphorIconsDuotone.chartLineUp,
                          accent: Accent.violet,
                          title: 'Technical read',
                          subtitle: 'Daily chart, explained in plain language',
                        ),
                        const SizedBox(height: 12),
                        ref
                            .watch(dailySeriesProvider(info))
                            .when(
                              loading: () => const SkeletonBox(
                                height: 260,
                                radius: AppRadius.card,
                              ),
                              error: (e, _) => ErrorStateView(
                                error: e,
                                compact: true,
                                onRetry: () =>
                                    ref.invalidate(dailySeriesProvider(info)),
                              ),
                              data: (s) => TechnicalReadCard(
                                summary: TechnicalSummary.of(s),
                              ),
                            ),
                      ],
                      if (!info.isIndex) ...[
                        const SizedBox(height: 12),
                        SoftButton(
                          label: 'Ask why ${info.ticker} is moving',
                          icon: PhosphorIconsDuotone.sparkle,
                          onPressed: () => openCopilot(
                            context,
                            question: 'Why is ${info.name} moving today?',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sectionGap),
                        CompanyNewsSection(name: info.name),
                      ],
                      if (info.sector != null || info.industry != null) ...[
                        const SizedBox(height: AppSpacing.sectionGap),
                        AppCard(
                          child: Row(
                            children: [
                              IconTile(
                                icon: PhosphorIconsDuotone.buildings,
                                color: p.accent,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      info.sector ?? 'Sector',
                                      style: t.titleSmall,
                                    ),
                                    if (info.industry != null)
                                      Text(
                                        info.industry!,
                                        style: t.dim(t.bodySmall),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        'Prices from Yahoo Finance and may be delayed. Technical reads are '
                        'educational, not investment advice. Fundamentals (P/E, market cap) '
                        'need a licensed data feed and are not shown yet.',
                        style: t.dim(t.caption),
                      ),
                    ],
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

class _Stats extends StatelessWidget {
  final Quote quote;
  final bool index;

  const _Stats({required this.quote, required this.index});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final items = [
      ('Open', Fmt.decimal(quote.open)),
      ('Prev close', Fmt.decimal(quote.previousClose)),
      ('Day high', Fmt.decimal(quote.dayHigh)),
      ('Day low', Fmt.decimal(quote.dayLow)),
      ('52W high', Fmt.decimal(quote.yearHigh)),
      ('52W low', Fmt.decimal(quote.yearLow)),
      if (!index) ('Volume', Fmt.compact(quote.volume)),
    ];
    final pos = quote.yearRangePosition;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTitle(
            PhosphorIconsDuotone.chartBar,
            'Key stats',
            accent: Accent.blue,
            style: t.titleSmall,
          ),
          const SizedBox(height: 12),
          GridView.count(
            padding: EdgeInsets.zero,
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 2.2,
            children: [
              for (final (label, value) in items)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(label, style: t.dim(t.caption)),
                    const SizedBox(height: 2),
                    Text(value, style: t.numSmall),
                  ],
                ),
            ],
          ),
          if (pos != null) ...[
            const SizedBox(height: 8),
            Text('52-week range', style: t.dim(t.caption)),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, box) => Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [p.loss, p.warn, p.gain],
                      ),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  Positioned(
                    left: (box.maxWidth * pos - 7).clamp(0, box.maxWidth - 14),
                    top: -4,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: p.text,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.surface, width: 3),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bottom bar on a stock page: set an alert, or paper sell / buy.
class _TradeBar extends StatelessWidget {
  final SymbolInfo info;
  final double price;

  const _TradeBar({required this.info, required this.price});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    Widget action(String label, Color color, Side side) => Expanded(
      child: Semantics(
        button: true,
        label: '$label ${info.ticker} (paper trade)',
        excludeSemantics: true,
        child: PressableScale(
          onTap: () =>
              showOrderTicket(context, info: info, price: price, side: side),
          child: Container(
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            child: Text(label, style: t.title.copyWith(color: p.bg)),
          ),
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            CircleIconButton(
              icon: PhosphorIconsRegular.bellRinging,
              tooltip: 'Set a price alert',
              onPressed: () =>
                  showAlertSheet(context, info: info, price: price),
            ),
            const SizedBox(width: 10),
            action('Sell', p.loss, Side.sell),
            const SizedBox(width: 10),
            action('Buy', p.gain, Side.buy),
          ],
        ),
      ),
    );
  }
}

/// The user's paper position in this stock, if any.
class _YourPosition extends ConsumerWidget {
  final SymbolInfo info;
  final double price;

  const _YourPosition({required this.info, required this.price});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.type;
    final positions = ref
        .watch(paperAccountProvider)
        .positions
        .values
        .where((x) => x.symbol == info.symbol)
        .toList();
    if (positions.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sectionGap),
      child: AppCard(
        gradientBorder: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your paper position', style: t.titleSmall),
            const SizedBox(height: 8),
            for (final x in positions)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${x.isLong ? 'Long' : 'Short'} ${x.quantity.abs()} @ '
                        '${Fmt.price(x.avgPrice)} · ${x.product.label}',
                        style: t.dim(t.bodySmall),
                      ),
                    ),
                    Text(
                      signedRupees(x.unrealized(price)),
                      style: t.num.copyWith(
                        color: p.changeColor(x.unrealized(price)),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
