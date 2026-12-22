import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '/features/home/domain/trade_scorer.dart';
import '/features/market/domain/market_hours.dart';
import '/features/market/presentation/stock_detail_screen.dart';
import '../algorithm_engine/data/models/stock_lists_model.dart';
import '../algorithm_engine/data/models/uni_stock_model.dart';
import '../algorithm_engine/data/providers/stock_lists_provider.dart';
import 'domain/repository/watchlist_provider.dart';

/// Market lists from IndianAPI (need a key).
enum ExploreList { trending, nseActive, bseActive, week52, priceShockers }

extension on ExploreList {
  String get label => switch (this) {
    ExploreList.trending => 'Trending',
    ExploreList.nseActive => 'NSE active',
    ExploreList.bseActive => 'BSE active',
    ExploreList.week52 => '52-week',
    ExploreList.priceShockers => 'Price shockers',
  };
}

enum _Sort { custom, name, change, price }

const _explorePrefix = 'explore:';

/// Your named watchlists with live prices, plus IndianAPI explore lists.
class WatchlistScreen extends ConsumerStatefulWidget {
  const WatchlistScreen({super.key});

  @override
  ConsumerState<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends ConsumerState<WatchlistScreen> {
  final _searchCtrl = TextEditingController();
  String _search = '';
  _Sort _sort = _Sort.custom;
  ExploreList? _explore;
  Timer? _live;

  @override
  void initState() {
    super.initState();
    // Refresh prices every 15 s while the market is open.
    _live = Timer.periodic(const Duration(seconds: 15), (_) {
      if (_explore == null && MarketHours.isOpen(DateTime.now())) {
        ref.invalidate(watchlistQuotesProvider);
      }
    });
  }

  @override
  void dispose() {
    _live?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Explore lists (IndianAPI) ───────────────────────────────────────────

  AsyncValue<List<StockModel>> _exploreSource(ExploreList e) => switch (e) {
    ExploreList.trending =>
      ref
          .watch(trendingStockProvider)
          .whenData(
            (d) => [
              ...d.trendingStocks.topGainers,
              ...d.trendingStocks.topLosers,
            ],
          ),
    ExploreList.nseActive => ref.watch(nseMostActiveProvider),
    ExploreList.bseActive => ref.watch(bseMostActiveProvider),
    ExploreList.week52 => ref.watch(week52Provider).whenData(_week52Rows),
    ExploreList.priceShockers =>
      ref
          .watch(priceShockerProvider)
          .whenData((d) => d.stocks.map((s) => s.toStockModel()).toList()),
  };

  void _invalidateExplore(ExploreList e) => switch (e) {
    ExploreList.trending => ref.invalidate(trendingStockProvider),
    ExploreList.nseActive => ref.invalidate(nseMostActiveProvider),
    ExploreList.bseActive => ref.invalidate(bseMostActiveProvider),
    ExploreList.week52 => ref.invalidate(week52Provider),
    ExploreList.priceShockers => ref.invalidate(priceShockerProvider),
  };

  static StockModel _row(
    String ticker,
    String name, {
    String price = '',
    String high = '',
    String low = '',
  }) => StockModel(
    tickerId: ticker,
    companyName: name,
    price: price,
    percentChange: '',
    netChange: '',
    bid: '',
    ask: '',
    high: high,
    low: low,
    open: '',
    lowCircuitLimit: '',
    upCircuitLimit: '',
    volume: '',
    close: '',
    overallRating: '',
    shortTermTrends: '',
    longTermTrends: '',
    yearLow: low,
    yearHigh: high,
  );

  static List<StockModel> _week52Rows(Week52Response data) => [
    for (final exchange in [data.bse, data.nse]) ...[
      for (final e in exchange.high52Week)
        _row(e.ticker, e.company, price: '${e.price}', high: '${e.high52Week}'),
      for (final e in exchange.low52Week)
        _row(e.ticker, e.company, price: '${e.price}', low: '${e.low52Week}'),
    ],
  ];

  // ── Actions ────────────────────────────────────────────────────────────

  Future<String?> _askName(String title, {String initial = ''}) =>
      showDialog<String>(
        context: context,
        builder: (ctx) {
          var value = initial;
          return AlertDialog(
            title: Text(title),
            content: TextFormField(
              initialValue: initial,
              autofocus: true,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: 'e.g. Banks, Long term',
              ),
              onChanged: (v) => value = v,
              onFieldSubmitted: (_) => Navigator.pop(ctx, value),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, value),
                child: const Text('Save'),
              ),
            ],
          );
        },
      );

  Future<void> _addSymbol() async {
    final sym = await showDialog<String>(
      context: context,
      builder: (ctx) {
        var s = '';
        return AlertDialog(
          title: Text('Add to ${ref.read(watchlistsProvider).active}'),
          content: TextField(
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              hintText: 'NSE symbol, e.g. RELIANCE',
            ),
            onChanged: (v) => s = v.trim().toUpperCase(),
            onSubmitted: (_) => Navigator.pop(ctx, s),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, s),
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
    if (sym != null && sym.isNotEmpty) {
      await ref.read(watchlistsProvider.notifier).add(sym);
      if (mounted) setState(() => _explore = null);
    }
  }

  Future<void> _listMenu(String choice) async {
    final n = ref.read(watchlistsProvider.notifier);
    final active = ref.read(watchlistsProvider).active;
    switch (choice) {
      case 'new':
        final name = await _askName('New watchlist');
        if (name != null && !await n.createList(name)) {
          _snack('That name is empty or already used.');
        }
        if (mounted) setState(() => _explore = null);
      case 'rename':
        final name = await _askName('Rename "$active"', initial: active);
        if (name != null &&
            name != active &&
            !await n.renameList(active, name)) {
          _snack('That name is empty or already used.');
        }
      case 'delete':
        if (ref.read(watchlistsProvider).names.length <= 1) {
          _snack('You need at least one watchlist.');
          return;
        }
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('Delete "$active"?'),
            content: const Text(
              'The stocks in this list will be removed from it.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        if (ok == true) await n.deleteList(active);
    }
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  void _open(StockModel s) {
    final yahoo = TradeScorer.toYahooSymbol(s.tickerId);
    if (yahoo == null) {
      _snack('Charts are not available for ${s.tickerId}.');
      return;
    }
    openStock(context, symbol: yahoo);
  }

  Future<void> _remove(String ticker) async {
    final n = ref.read(watchlistsProvider.notifier);
    final index = ref.read(watchlistsProvider).symbols.indexOf(ticker);
    await n.remove(ticker);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed $ticker'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => n.insert(ticker, index),
          ),
        ),
      );
  }

  // ── Build ──────────────────────────────────────────────────────────────

  List<StockModel> _sorted(List<StockModel> items) {
    final q = _search.toLowerCase();
    final out = items
        .where(
          (s) =>
              q.isEmpty ||
              s.tickerId.toLowerCase().contains(q) ||
              s.companyName.toLowerCase().contains(q),
        )
        .toList();
    double pct(StockModel s) => Fmt.parse(s.percentChange) ?? 0;
    double price(StockModel s) => Fmt.parse(s.price) ?? 0;
    switch (_sort) {
      case _Sort.custom:
        break;
      case _Sort.name:
        out.sort((a, b) => a.tickerId.compareTo(b.tickerId));
      case _Sort.change:
        out.sort((a, b) => pct(b).compareTo(pct(a)));
      case _Sort.price:
        out.sort((a, b) => price(b).compareTo(price(a)));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final p = context.palette;
    final lists = ref.watch(watchlistsProvider);
    final explore = _explore;

    final AsyncValue<List<StockModel>> source = explore != null
        ? _exploreSource(explore)
        : ref
              .watch(watchlistQuotesProvider)
              .whenData(
                (quotes) => [
                  for (final s in lists.symbols) quotes[s] ?? _row(s, s),
                ],
              );
    final items = _sorted(source.value ?? const []);
    final loading = source.isLoading && !source.hasValue;
    final Object? error = source.hasError && !source.hasValue
        ? source.error
        : null;
    final reorderable =
        explore == null && _sort == _Sort.custom && _search.isEmpty;

    final selectedKey = explore != null
        ? '$_explorePrefix${explore.name}'
        : lists.active;

    Widget body;
    if (loading) {
      body = const SingleChildScrollView(
        child: SkeletonList(count: 6, itemHeight: 76),
      );
    } else if (error != null) {
      body = _Fill(
        child: ErrorStateView(
          error: error,
          onRetry: () => explore != null
              ? _invalidateExplore(explore)
              : ref.invalidate(watchlistQuotesProvider),
        ),
      );
    } else if (items.isEmpty) {
      body = _Fill(
        child: explore == null && _search.isEmpty
            ? EmptyStateView(
                icon: Icons.bookmark_add_rounded,
                title: '${lists.active} is empty',
                message:
                    'Add NSE symbols, or tap the bookmark on any stock page.',
                actionLabel: 'Add a symbol',
                onAction: _addSymbol,
              )
            : const EmptyStateView(
                icon: Icons.search_off_rounded,
                title: 'No results',
                message: 'Try another search.',
              ),
      );
    } else if (reorderable) {
      body = ReorderableListView.builder(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          8,
          AppSpacing.screenPadding,
          AppSpacing.navClearance,
        ),
        buildDefaultDragHandles: false,
        itemCount: items.length,
        onReorderItem: (a, b) {
          Haptics.tap();
          ref.read(watchlistsProvider.notifier).reorder(a, b);
        },
        proxyDecorator: (child, _, _) =>
            Material(color: Colors.transparent, child: child),
        itemBuilder: (context, i) => Padding(
          key: ValueKey(items[i].tickerId),
          padding: const EdgeInsets.only(bottom: 10),
          child: _dismissible(
            items[i],
            _StockRow(
              stock: items[i],
              onTap: () => _open(items[i]),
              dragIndex: i,
            ),
          ),
        ),
      );
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          8,
          AppSpacing.screenPadding,
          AppSpacing.navClearance,
        ),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final row = _StockRow(
            stock: items[i],
            onTap: () => _open(items[i]),
            bookmarked: explore != null
                ? lists.symbols.contains(items[i].tickerId)
                : null,
            onBookmark: explore == null
                ? null
                : () {
                    Haptics.success();
                    final n = ref.read(watchlistsProvider.notifier);
                    lists.symbols.contains(items[i].tickerId)
                        ? n.remove(items[i].tickerId)
                        : n.add(items[i].tickerId);
                  },
          ).entrance(context, index: i);
          return explore == null ? _dismissible(items[i], row) : row;
        },
      );
    }

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  8,
                  AppSpacing.screenPadding,
                  12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Watchlist', style: t.display),
                          Text(
                            explore != null
                                ? '${explore.label} · from IndianAPI'
                                : '${lists.symbols.length} stocks · ${MarketHours.isOpen(DateTime.now()) ? 'live every 15 s' : 'market closed'}',
                            style: t.dim(t.bodySmall),
                          ),
                        ],
                      ),
                    ),
                    if (explore == null)
                      PopupMenuButton<_Sort>(
                        tooltip: 'Sort',
                        icon: Icon(Icons.sort_rounded, color: p.text),
                        initialValue: _sort,
                        onSelected: (s) => setState(() => _sort = s),
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: _Sort.custom,
                            child: Text('My order (drag to reorder)'),
                          ),
                          PopupMenuItem(value: _Sort.name, child: Text('Name')),
                          PopupMenuItem(
                            value: _Sort.change,
                            child: Text('Change %'),
                          ),
                          PopupMenuItem(
                            value: _Sort.price,
                            child: Text('Price'),
                          ),
                        ],
                      ),
                    PopupMenuButton<String>(
                      tooltip: 'List options',
                      icon: Icon(Icons.more_vert_rounded, color: p.text),
                      onSelected: _listMenu,
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'new',
                          child: Text('New list'),
                        ),
                        if (explore == null) ...[
                          const PopupMenuItem(
                            value: 'rename',
                            child: Text('Rename list'),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete list'),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(width: 4),
                    GradientButton(
                      label: 'Add',
                      icon: Icons.add_rounded,
                      expand: false,
                      onPressed: _addSymbol,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                child: AppSearchField(
                  controller: _searchCtrl,
                  hint: 'Filter this list',
                  onChanged: (v) => setState(() => _search = v),
                ),
              ),
              const SizedBox(height: 12),
              AppChipBar<String>(
                selected: selectedKey,
                onSelected: (key) {
                  _searchCtrl.clear();
                  setState(() {
                    _search = '';
                    if (key.startsWith(_explorePrefix)) {
                      _explore = ExploreList.values.byName(
                        key.substring(_explorePrefix.length),
                      );
                    } else {
                      _explore = null;
                      ref.read(watchlistsProvider.notifier).select(key);
                    }
                  });
                },
                options: [
                  for (final name in lists.names)
                    ChipOption(name, name, icon: Icons.bookmark_rounded),
                  for (final e in ExploreList.values)
                    ChipOption(
                      '$_explorePrefix${e.name}',
                      e.label,
                      icon: Icons.travel_explore_rounded,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => explore != null
                      ? _invalidateExplore(explore)
                      : ref.invalidate(watchlistQuotesProvider),
                  child: body,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dismissible(StockModel s, Widget child) {
    final p = context.palette;
    return Dismissible(
      key: ValueKey('dismiss-${s.tickerId}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _remove(s.tickerId),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: p.tint(p.loss),
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Icon(Icons.delete_rounded, color: p.loss),
      ),
      child: child,
    );
  }
}

class _StockRow extends StatelessWidget {
  final StockModel stock;
  final VoidCallback onTap;
  final int? dragIndex;
  final bool? bookmarked;
  final VoidCallback? onBookmark;

  const _StockRow({
    required this.stock,
    required this.onTap,
    this.dragIndex,
    this.bookmarked,
    this.onBookmark,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final pct = Fmt.parse(stock.percentChange);
    final high = Fmt.parse(stock.high);
    final low = Fmt.parse(stock.low);
    final initials = stock.tickerId.replaceAll(RegExp(r'[^A-Za-z]'), '');
    final changeColor = p.changeColor(pct);

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.tint(changeColor),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(
              initials.isEmpty
                  ? '•'
                  : initials
                        .substring(0, initials.length.clamp(1, 2))
                        .toUpperCase(),
              style: t.label.copyWith(
                color: changeColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stock.companyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleSmall,
                ),
                Text(
                  high != null && low != null
                      ? '${stock.tickerId}  ·  L ${Fmt.decimal(low)}  H ${Fmt.decimal(high)}'
                      : stock.tickerId,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.dim(t.caption),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              PriceText(Fmt.parse(stock.price), style: t.numSmall),
              const SizedBox(height: 4),
              ChangePill(pct, compact: true),
            ],
          ),
          if (onBookmark != null)
            IconButton(
              tooltip: bookmarked == true
                  ? 'Remove from watchlist'
                  : 'Add to watchlist',
              onPressed: onBookmark,
              icon: Icon(
                bookmarked == true
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_add_outlined,
                color: bookmarked == true ? p.primaryText : p.textDim,
              ),
            )
          else if (dragIndex != null)
            ReorderableDragStartListener(
              index: dragIndex!,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Icon(Icons.drag_indicator_rounded, color: p.textDim),
              ),
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }
}

/// Makes a non-scrolling child fill the viewport and still respond to
/// pull-to-refresh.
class _Fill extends StatelessWidget {
  final Widget child;

  const _Fill({required this.child});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: Center(child: child),
      ),
    ),
  );
}
