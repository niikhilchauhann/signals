import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '/features/market/domain/market_models.dart';
import '/features/market/domain/universe.dart';
import '/features/market/market_providers.dart';
import '/features/market/presentation/search_screen.dart';
import '/features/market/presentation/stock_detail_screen.dart';
import '../domain/paper_trading.dart';
import '../portfolio_providers.dart';
import 'order_ticket.dart';

/// Live prices for the given comma-separated symbols, refreshed every 15 s
/// while the market is open.
final portfolioQuotesProvider = StreamProvider.autoDispose
    .family<Map<String, Quote>, String>((ref, joined) async* {
      final symbols = joined.isEmpty ? const <String>[] : joined.split(',');
      final source = ref.read(marketDataSourceProvider);
      Future<Map<String, Quote>> load() async {
        final out = <String, Quote>{};
        await Future.wait([
          for (final s in symbols)
            source
                .quote(s)
                .then((q) => out[s] = q)
                .catchError((Object _) => const Quote(symbol: '', name: '')),
        ]);
        return out;
      }

      yield await load();
      while (marketOpenNow(ref)) {
        await Future<void>.delayed(const Duration(seconds: 15));
        yield await load();
      }
    });

enum _View { holdings, intraday, orders, journal }

/// Paper trading: account value, holdings, intraday positions, orders and
/// the trade journal.
class PortfolioScreen extends ConsumerStatefulWidget {
  const PortfolioScreen({super.key});

  @override
  ConsumerState<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends ConsumerState<PortfolioScreen> {
  _View _view = _View.holdings;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final account = ref.watch(paperAccountProvider);
    final symbols =
        (account.positions.values.map((p) => p.symbol).toSet()
              ..addAll(account.openOrders.map((o) => o.symbol)))
            .toList()
          ..sort();
    final quotes =
        ref.watch(portfolioQuotesProvider(symbols.join(','))).value ??
        const <String, Quote>{};
    final prices = {
      for (final e in quotes.entries)
        if (e.value.price != null) e.key: e.value.price!,
    };

    final list = switch (_view) {
      _View.holdings => _positions(account.holdings.toList(), quotes),
      _View.intraday => _positions(account.intradayPositions.toList(), quotes),
      _View.orders => _orders(account.orders),
      _View.journal => _JournalView(trades: account.trades),
    };

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(portfolioQuotesProvider(symbols.join(',')));
              await ref.read(marketMonitorProvider).runOnce();
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                8,
                AppSpacing.screenPadding,
                AppSpacing.navClearance,
              ),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Portfolio', style: t.display),
                          Text(
                            'Practice trading with virtual money',
                            style: t.dim(t.body),
                          ),
                        ],
                      ),
                    ),
                    CircleIconButton(
                      icon: PhosphorIconsRegular.question,
                      tooltip: 'How paper trading works',
                      onPressed: () => _showHelp(context),
                    ),
                  ],
                ).entrance(context),
                const SizedBox(height: 16),
                _SummaryCard(
                  account: account,
                  prices: prices,
                ).entrance(context, index: 1),
                const SizedBox(height: 12),
                GradientButton(
                  label: 'Find a stock to trade',
                  icon: PhosphorIconsBold.magnifyingGlass,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SearchScreen()),
                  ),
                ).entrance(context, index: 2),
                const SizedBox(height: 18),
                AppChipBar<_View>(
                  padding: EdgeInsets.zero,
                  selected: _view,
                  onSelected: (v) => setState(() => _view = v),
                  options: [
                    ChipOption(
                      _View.holdings,
                      'Holdings (${account.holdings.length})',
                    ),
                    ChipOption(
                      _View.intraday,
                      'Intraday (${account.intradayPositions.length})',
                    ),
                    ChipOption(
                      _View.orders,
                      'Orders (${account.openOrders.length} open)',
                    ),
                    const ChipOption(_View.journal, 'Journal'),
                  ],
                ),
                const SizedBox(height: 12),
                AnimatedSwitcher(
                  duration: Motion.of(context, Motion.medium),
                  child: KeyedSubtree(key: ValueKey(_view), child: list),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _positions(List<Position> list, Map<String, Quote> quotes) {
    if (list.isEmpty) {
      return EmptyStateView(
        art: Art.trader,
        icon: _view == _View.holdings
            ? PhosphorIconsRegular.wallet
            : PhosphorIconsDuotone.gauge,
        title: _view == _View.holdings
            ? 'No holdings yet'
            : 'No intraday positions',
        message: _view == _View.holdings
            ? 'Open any stock and tap Buy. Delivery buys show up here.'
            : 'Intraday trades use 5x margin and close at 3:20 pm.',
      );
    }
    return Column(
      children: [
        for (final (i, p) in list.indexed)
          _PositionTile(
            position: p,
            quote: quotes[p.symbol],
          ).entrance(context, index: i),
      ],
    );
  }

  Widget _orders(List<PaperOrder> orders) {
    if (orders.isEmpty) {
      return const EmptyStateView(
        art: Art.emptyBox,
        icon: PhosphorIconsRegular.receipt,
        title: 'No orders yet',
        message: 'Orders you place appear here with their status.',
      );
    }
    return Column(
      children: [
        for (final (i, o) in orders.take(60).indexed)
          _OrderTile(order: o).entrance(context, index: i),
      ],
    );
  }

  void _showHelp(BuildContext context) {
    final t = context.type;
    final account = ref.read(paperAccountProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text('How paper trading works', style: t.headline),
            const SizedBox(height: 12),
            for (final (title, body) in const [
              (
                'Virtual money',
                'You start with ₹10,00,000 of pretend money. Prices are real '
                    '(from Yahoo Finance, may be delayed), but no order reaches '
                    'an exchange. It\'s the safest way to learn.',
              ),
              (
                'Delivery or intraday',
                'Delivery means you pay in full and can hold for days or '
                    'years. Intraday gives 5x buying power but every position '
                    'is closed automatically at 3:20 pm, just like real '
                    'brokers do. Short selling is only allowed intraday.',
              ),
              (
                'Order types',
                'Market fills straight away. Limit waits for your price or '
                    'better. Stop-loss waits for a trigger and then sells (or '
                    'buys) at market; use it to cap losses.',
              ),
              (
                'Charges',
                'Each trade includes an estimate of brokerage, STT, exchange '
                    'fees, GST and stamp duty, so your results match real life '
                    'more closely.',
              ),
              (
                'Journal',
                'Closed trades appear in the Journal tab. Tag how you felt '
                    'and what you learned; the stats show your win rate and '
                    'which emotion costs you most.',
              ),
            ]) ...[
              Text(title, style: t.title),
              const SizedBox(height: 4),
              Text(body, style: t.dim(t.body)),
              const SizedBox(height: 14),
            ],
            if (account.trades.isNotEmpty || account.positions.isNotEmpty)
              SoftButton(
                label: 'Reset account to ₹10 lakh',
                icon: PhosphorIconsBold.arrowCounterClockwise,
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Reset paper account?'),
                      content: const Text(
                        'This deletes all paper positions, orders and journal '
                        'entries and starts again with ₹10 lakh.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(c, false),
                          child: const Text('Keep'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('Reset'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await ref.read(paperAccountProvider.notifier).reset();
                    if (context.mounted) Navigator.pop(context);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final PaperAccount account;
  final Map<String, double> prices;

  const _SummaryCard({required this.account, required this.prices});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final equity = account.equity(prices);
    final total = equity - PaperAccount.startingCash;
    final pct = total / PaperAccount.startingCash * 100;
    final open = account.unrealized(prices);

    return AppCard(
      gradientBorder: true,
      glow: p.changeColor(total),
      radius: AppRadius.cardLarge,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Account value', style: t.dim(t.label)),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: PriceText(equity, style: t.numLarge),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        ChangePill(pct),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '${signedRupees(total)} since start',
                            style: t.bodySmall.copyWith(
                              color: p.changeColor(total),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const AppLottie(Art.wallet, size: 84),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  icon: PhosphorIconsDuotone.chartLineUp,
                  label: 'Open P&L',
                  value: signedRupees(open),
                  color: p.violet,
                  valueColor: p.changeColor(open),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  icon: PhosphorIconsDuotone.sealCheck,
                  label: 'Booked P&L',
                  value: signedRupees(account.realizedPnl),
                  color: p.teal,
                  valueColor: p.changeColor(account.realizedPnl),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StatTile(
            icon: PhosphorIconsDuotone.piggyBank,
            label: 'Cash available',
            value: Fmt.price(account.cash),
            color: p.blue,
          ),
        ],
      ),
    );
  }
}

/// Rupees with a + or − sign, and no sign for zero.
String signedRupees(double v) {
  final r = (v * 100).round() / 100;
  if (r == 0) return Fmt.price(0);
  return '${r > 0 ? '+' : '−'}${Fmt.price(r.abs())}';
}

class _PositionTile extends StatelessWidget {
  final Position position;
  final Quote? quote;

  const _PositionTile({required this.position, required this.quote});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final pos = position;
    final price = quote?.price ?? pos.avgPrice;
    final pnl = pos.unrealized(price);
    final pct = (price - pos.avgPrice) / pos.avgPrice * 100 * pos.quantity.sign;
    final info =
        knownSymbol(pos.symbol) ??
        SymbolInfo(symbol: pos.symbol, name: pos.name);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: () => _actions(context, info, price),
        child: Row(
          children: [
            StockLogo(pos.symbol, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(displayTicker(pos.symbol), style: t.titleSmall),
                      if (!pos.isLong) ...[
                        const SizedBox(width: 6),
                        Text(
                          'SHORT',
                          style: t.caption.copyWith(
                            color: p.loss,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${pos.quantity.abs()} @ ${Fmt.price(pos.avgPrice)}',
                    style: t.dim(t.caption),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  signedRupees(pnl),
                  style: t.num.copyWith(color: p.changeColor(pnl)),
                ),
                Text(
                  '${Fmt.price(price)} · ${Fmt.percent(pct)}',
                  style: t.dim(t.caption),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _actions(BuildContext context, SymbolInfo info, double price) {
    final t = context.type;
    showModalBottomSheet(
      context: context,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(info.ticker, style: t.headline),
              const SizedBox(height: 16),
              GradientButton(
                label: 'Exit position (${position.quantity.abs()})',
                icon: PhosphorIconsDuotone.signOut,
                onPressed: () {
                  Navigator.pop(sheet);
                  showOrderTicket(
                    context,
                    info: info,
                    price: price,
                    side: position.isLong ? Side.sell : Side.buy,
                    product: position.product,
                    quantity: position.quantity.abs(),
                  );
                },
              ),
              const SizedBox(height: 10),
              SoftButton(
                label: position.isLong ? 'Buy more' : 'Add to short',
                icon: PhosphorIconsBold.plus,
                onPressed: () {
                  Navigator.pop(sheet);
                  showOrderTicket(
                    context,
                    info: info,
                    price: price,
                    side: position.isLong ? Side.buy : Side.sell,
                    product: position.product,
                  );
                },
              ),
              const SizedBox(height: 10),
              SoftButton(
                label: 'Open chart',
                icon: PhosphorIconsDuotone.chartBar,
                onPressed: () {
                  Navigator.pop(sheet);
                  openStock(context, info: info);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderTile extends ConsumerWidget {
  final PaperOrder order;

  const _OrderTile({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.type;
    final o = order;
    final (label, color) = switch (o.status) {
      OrderStatus.open => ('OPEN', p.warn),
      OrderStatus.executed => ('FILLED', p.gain),
      OrderStatus.cancelled => ('CANCELLED', p.textDim),
      OrderStatus.rejected => ('REJECTED', p.loss),
    };
    final priceText = switch (o.type) {
      OrderType.market =>
        o.fillPrice == null ? 'Market' : 'at ${Fmt.price(o.fillPrice)}',
      OrderType.limit => 'Limit ${Fmt.price(o.limitPrice)}',
      OrderType.stopLoss => 'Trigger ${Fmt.price(o.triggerPrice)}',
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconTile(
                  icon: o.side == Side.buy
                      ? PhosphorIconsDuotone.arrowCircleUp
                      : PhosphorIconsDuotone.arrowCircleDown,
                  color: o.side == Side.buy ? p.gain : p.loss,
                  size: 36,
                ),
                const SizedBox(width: 10),
                Text(
                  o.side == Side.buy ? 'BUY' : 'SELL',
                  style: t.label.copyWith(
                    color: o.side == Side.buy ? p.gain : p.loss,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${o.quantity} ${displayTicker(o.symbol)}',
                    style: t.titleSmall,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: p.tint(color),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    label,
                    style: t.caption.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${o.product.label} · ${o.type.label} · $priceText · '
              '${Fmt.relative(o.executedAt ?? o.createdAt)}',
              style: t.dim(t.caption),
            ),
            if (o.note != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  o.note!,
                  style: t.caption.copyWith(
                    color: o.status == OrderStatus.rejected
                        ? p.loss
                        : p.textDim,
                  ),
                ),
              ),
            if (o.isOpen)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    Haptics.tap();
                    ref.read(paperAccountProvider.notifier).cancel(o.id);
                  },
                  icon: const PhosphorIcon(PhosphorIconsBold.x, size: 18),
                  label: const Text('Cancel order'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

const journalEmotions = [
  'Calm',
  'Confident',
  'Fearful',
  'Greedy',
  'FOMO',
  'Revenge',
  'Bored',
];

class _JournalView extends ConsumerWidget {
  final List<ClosedTrade> trades;

  const _JournalView({required this.trades});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.type;
    if (trades.isEmpty) {
      return const EmptyStateView(
        art: Art.books,
        icon: PhosphorIconsRegular.bookOpenText,
        title: 'Your journal is empty',
        message:
            'When you close a trade it appears here. Tag how you felt to '
            'learn which habits cost you money.',
      );
    }
    final now = ref.read(clockProvider)();
    final week = trades.where((x) => now.difference(x.closedAt).inDays < 7);
    final s = JournalStats.of(trades);
    final w = JournalStats.of(week);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTitle(
                PhosphorIconsDuotone.chartPie,
                'Your stats',
                accent: Accent.violet,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: StatTile(
                      label: 'Win rate',
                      value: '${s.winRate.toStringAsFixed(0)}%',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatTile(
                      label: 'Net P&L',
                      value: signedRupees(s.netPnl),
                      color: p.changeColor(s.netPnl),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: StatTile(
                      label: 'Avg win / loss',
                      value: s.payoff == null
                          ? '—'
                          : '${s.payoff!.toStringAsFixed(1)}x',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatTile(
                      label: 'This week',
                      value: '${w.trades} · ${signedRupees(w.netPnl)}',
                      color: p.changeColor(w.netPnl),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                s.costliestEmotion != null
                    ? 'Most losing trades were tagged "${s.costliestEmotion}". '
                          'Watch for that feeling before you trade.'
                    : s.payoff != null && s.payoff! < 1
                    ? 'Your average loss is bigger than your average win. '
                          'Try tighter stop losses.'
                    : 'Tag your trades with how you felt to see patterns.',
                style: t.dim(t.bodySmall),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final (i, x) in trades.take(50).indexed)
          _TradeTile(trade: x).entrance(context, index: i),
      ],
    );
  }
}

class _TradeTile extends StatelessWidget {
  final ClosedTrade trade;

  const _TradeTile({required this.trade});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final x = trade;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => _JournalSheet(trade: x),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StockLogo(x.symbol, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${x.long ? 'Long' : 'Short'} ${x.quantity} '
                    '${displayTicker(x.symbol)}',
                    style: t.titleSmall,
                  ),
                ),
                Text(
                  signedRupees(x.netPnl),
                  style: t.num.copyWith(color: p.changeColor(x.netPnl)),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              '${Fmt.price(x.entry)} → ${Fmt.price(x.exit)} · '
              '${x.product.label} · ${Fmt.relative(x.closedAt)}',
              style: t.dim(t.caption),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (x.reason != null) _Tag(x.reason!, p.accent),
                if (x.emotion != null) _Tag(x.emotion!, p.warn),
                if (!x.journaled)
                  Text(
                    'Tap to add a note',
                    style: t.caption.copyWith(color: p.primaryText),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color color;

  const _Tag(this.text, this.color);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: context.palette.tint(color),
      borderRadius: BorderRadius.circular(AppRadius.pill),
    ),
    child: Text(text, style: context.type.caption.copyWith(color: color)),
  );
}

class _JournalSheet extends ConsumerStatefulWidget {
  final ClosedTrade trade;

  const _JournalSheet({required this.trade});

  @override
  ConsumerState<_JournalSheet> createState() => _JournalSheetState();
}

class _JournalSheetState extends ConsumerState<_JournalSheet> {
  late String? _reason = widget.trade.reason;
  late String? _emotion = widget.trade.emotion;
  late final _note = TextEditingController(text: widget.trade.note);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final x = widget.trade;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Journal · ${displayTicker(x.symbol)}', style: t.headline),
            Text(
              '${signedRupees(x.netPnl)} after ${Fmt.price(x.charges)} charges',
              style: t.dim(t.bodySmall),
            ),
            const SizedBox(height: 16),
            Text('Why did you take it?', style: t.dim(t.label)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in tradeReasons)
                  ChoiceChip(
                    label: Text(r),
                    selected: _reason == r,
                    onSelected: (v) => setState(() => _reason = v ? r : null),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text('How did you feel?', style: t.dim(t.label)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in journalEmotions)
                  ChoiceChip(
                    label: Text(e),
                    selected: _emotion == e,
                    onSelected: (v) => setState(() => _emotion = v ? e : null),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _note,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'What did you learn?',
                hintText: 'e.g. Entered late after a big move',
              ),
            ),
            const SizedBox(height: 18),
            GradientButton(
              label: 'Save',
              icon: PhosphorIconsBold.check,
              onPressed: () async {
                await ref
                    .read(paperAccountProvider.notifier)
                    .journal(
                      x.id,
                      reason: _reason,
                      emotion: _emotion,
                      note: _note.text.trim(),
                    );
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
