import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '../algorithm_engine/data/models/stock_lists_model.dart';
import '../algorithm_engine/data/models/uni_stock_model.dart';
import '../algorithm_engine/data/providers/stock_lists_provider.dart';
import 'domain/repository/watchlist_provider.dart';

// Chip options
enum ChipSource {
  watchlist,
  trending,
  nseActive,
  bseActive,
  week52,
  priceShockers,
}

class WatchlistScreen extends ConsumerStatefulWidget {
  const WatchlistScreen({super.key});

  @override
  ConsumerState<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends ConsumerState<WatchlistScreen> {
  final ValueNotifier<ChipSource> _selected = ValueNotifier(
    ChipSource.trending,
  );
  final ValueNotifier<String> _search = ValueNotifier('');
  final TextEditingController _searchCtrl = TextEditingController();

  // helpers for display text
  String _chipLabel(ChipSource c) {
    switch (c) {
      case ChipSource.watchlist:
        return 'Watchlist';
      case ChipSource.trending:
        return 'Trending';
      case ChipSource.nseActive:
        return 'NSE Active';
      case ChipSource.bseActive:
        return 'BSE Active';
      case ChipSource.week52:
        return '52 Week';
      case ChipSource.priceShockers:
        return 'Price Shockers';
    }
  }

  /// Re-fetches the selected list, bypassing the cache. Errors are not lost:
  /// the provider is always invalidated, so a failure shows as an error state.
  Future<void> _refreshVisibleSource() async {
    final repo = ref.read(stockRepositoryProvider);
    try {
      switch (_selected.value) {
        case ChipSource.trending:
          await repo.fetchTrendingStocks(forceRefresh: true);
        case ChipSource.nseActive:
          await repo.fetchNseMostActiveStocks(forceRefresh: true);
        case ChipSource.bseActive:
          await repo.fetchBseMostActiveStocks(forceRefresh: true);
        case ChipSource.week52:
          await repo.fetchWeek52Data(forceRefresh: true);
        case ChipSource.priceShockers:
          await repo.fetchPriceShockers(forceRefresh: true);
        case ChipSource.watchlist:
          break; // Quotes come from Yahoo; invalidating below re-fetches them.
      }
    } catch (_) {
      // Reported by the provider below, which re-runs and fails the same way.
    } finally {
      switch (_selected.value) {
        case ChipSource.trending:
          ref.invalidate(trendingStockProvider);
        case ChipSource.nseActive:
          ref.invalidate(nseMostActiveProvider);
        case ChipSource.bseActive:
          ref.invalidate(bseMostActiveProvider);
        case ChipSource.week52:
          ref.invalidate(week52Provider);
        case ChipSource.priceShockers:
          ref.invalidate(priceShockerProvider);
        case ChipSource.watchlist:
          ref.invalidate(watchlistQuotesProvider);
      }
    }
  }

  /// Rows for symbols with no quote yet (unknown to Yahoo, or still loading).
  static StockModel _placeholderRow(String symbol) => StockModel(
    tickerId: symbol,
    companyName: symbol,
    price: '',
    percentChange: '',
    netChange: '',
    bid: '',
    ask: '',
    high: '',
    low: '',
    open: '',
    lowCircuitLimit: '',
    upCircuitLimit: '',
    volume: '',
    close: '',
    overallRating: '',
    shortTermTrends: '',
    longTermTrends: '',
    yearLow: '',
    yearHigh: '',
  );

  /// Flattens 52-week highs and lows (BSE then NSE) into display rows.
  static List<StockModel> _week52Rows(Week52Response data) {
    StockModel row(
      String ticker,
      String company,
      double price, {
      double? high,
      double? low,
    }) {
      final base = _placeholderRow(ticker);
      return StockModel(
        tickerId: ticker,
        companyName: company,
        price: price.toString(),
        percentChange: base.percentChange,
        netChange: base.netChange,
        bid: base.bid,
        ask: base.ask,
        high: high?.toString() ?? '',
        low: low?.toString() ?? '',
        open: base.open,
        lowCircuitLimit: base.lowCircuitLimit,
        upCircuitLimit: base.upCircuitLimit,
        volume: base.volume,
        close: base.close,
        overallRating: base.overallRating,
        shortTermTrends: base.shortTermTrends,
        longTermTrends: base.longTermTrends,
        yearLow: low?.toString() ?? '',
        yearHigh: high?.toString() ?? '',
      );
    }

    return [
      for (final exchange in [data.bse, data.nse]) ...[
        for (final e in exchange.high52Week)
          row(e.ticker, e.company, e.price, high: e.high52Week),
        for (final e in exchange.low52Week)
          row(e.ticker, e.company, e.price, low: e.low52Week),
      ],
    ];
  }

  // generic filter by search text
  List<StockModel> _applySearch(List<StockModel> items, String q) {
    if (q.isEmpty) return items;
    final ql = q.toLowerCase();
    return items
        .where(
          (s) =>
              s.tickerId.toLowerCase().contains(ql) ||
              s.companyName.toLowerCase().contains(ql),
        )
        .toList();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _selected.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Open on the user's own list when they have one.
    if (ref.read(watchlistProvider).isNotEmpty) {
      _selected.value = ChipSource.watchlist;
    }
  }

  static const _chipIcons = {
    ChipSource.watchlist: Icons.bookmark_rounded,
    ChipSource.trending: Icons.local_fire_department_rounded,
    ChipSource.nseActive: Icons.bolt_rounded,
    ChipSource.bseActive: Icons.flash_on_rounded,
    ChipSource.week52: Icons.calendar_month_rounded,
    ChipSource.priceShockers: Icons.electric_bolt_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ChipSource>(
      valueListenable: _selected,
      builder: (context, selectedValue, _) {
        return ValueListenableBuilder<String>(
          valueListenable: _search,
          builder: (context, searchValue, _) {
            final watchlist = ref.watch(watchlistProvider);

            // Watch only the selected source, so each chip makes one request.
            final AsyncValue<List<StockModel>> source = switch (selectedValue) {
              ChipSource.watchlist =>
                ref
                    .watch(watchlistQuotesProvider)
                    .whenData(
                      (quotes) => [
                        for (final symbol in watchlist)
                          quotes[symbol] ?? _placeholderRow(symbol),
                      ],
                    ),
              ChipSource.trending =>
                ref
                    .watch(trendingStockProvider)
                    .whenData(
                      (d) => [
                        ...d.trendingStocks.topGainers,
                        ...d.trendingStocks.topLosers,
                      ],
                    ),
              ChipSource.nseActive => ref.watch(nseMostActiveProvider),
              ChipSource.bseActive => ref.watch(bseMostActiveProvider),
              ChipSource.week52 =>
                ref.watch(week52Provider).whenData(_week52Rows),
              ChipSource.priceShockers =>
                ref
                    .watch(priceShockerProvider)
                    .whenData(
                      (d) => d.stocks.map((s) => s.toStockModel()).toList(),
                    ),
            };

            final filtered = _applySearch(
              source.value ?? const [],
              searchValue,
            );
            final isLoading = source.isLoading && !source.hasValue;
            final Object? error = source.hasError && !source.hasValue
                ? source.error
                : null;
            final isWatchlist = selectedValue == ChipSource.watchlist;

            final Widget body;
            if (isLoading) {
              body = const SingleChildScrollView(
                padding: EdgeInsets.only(top: 8),
                child: SkeletonList(count: 6, itemHeight: 84),
              );
            } else if (error != null) {
              body = _FillScrollable(
                child: ErrorStateView(
                  error: error,
                  onRetry: _refreshVisibleSource,
                ),
              );
            } else if (filtered.isEmpty) {
              body = _FillScrollable(
                child: isWatchlist && searchValue.isEmpty
                    ? EmptyStateView(
                        icon: Icons.bookmark_add_rounded,
                        title: 'Your watchlist is empty',
                        message: 'Add NSE symbols to track live prices here.',
                        actionLabel: 'Add a symbol',
                        onAction: () => _openAddSymbolDialog(context, ref),
                      )
                    : const EmptyStateView(
                        icon: Icons.search_off_rounded,
                        title: 'No results',
                        message: 'Try another list or search term.',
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
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final st = filtered[index];
                  final inWatch = watchlist.contains(st.tickerId);
                  return _StockRow(
                    stock: st,
                    inWatchlist: inWatch,
                    onToggleWatch: () async {
                      Haptics.success();
                      final notifier = ref.read(watchlistProvider.notifier);
                      if (inWatch) {
                        await notifier.remove(st.tickerId);
                      } else {
                        await notifier.add(st.tickerId);
                      }
                    },
                  ).entrance(context, index: index);
                },
              );
            }

            final t = context.type;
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
                          16,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Markets', style: t.display),
                                  Text(
                                    '${watchlist.length} on your watchlist',
                                    style: t.dim(t.bodySmall),
                                  ),
                                ],
                              ),
                            ),
                            GradientButton(
                              label: 'Add',
                              icon: Icons.add_rounded,
                              expand: false,
                              onPressed: () =>
                                  _openAddSymbolDialog(context, ref),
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
                          hint: 'Search symbol or company',
                          onChanged: (v) => _search.value = v,
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppChipBar<ChipSource>(
                        selected: selectedValue,
                        onSelected: (c) {
                          _selected.value = c;
                          _search.value = '';
                          _searchCtrl.clear();
                        },
                        options: [
                          for (final c in ChipSource.values)
                            ChipOption(c, _chipLabel(c), icon: _chipIcons[c]),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: RefreshIndicator(
                          onRefresh: _refreshVisibleSource,
                          child: AnimatedSwitcher(
                            duration: Motion.of(context, Motion.medium),
                            child: KeyedSubtree(
                              key: ValueKey(
                                '$selectedValue-$isLoading-${error != null}',
                              ),
                              child: body,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openAddSymbolDialog(BuildContext context, WidgetRef ref) async {
    final sym = await showDialog<String>(
      context: context,
      builder: (ctx) {
        String s = '';
        return AlertDialog(
          title: const Text('Add symbol'),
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
              onPressed: () => Navigator.pop(ctx, null),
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
      await ref.read(watchlistProvider.notifier).add(sym);
    }
  }
}

/// One stock: initials avatar, name, live price, change and day range.
class _StockRow extends StatelessWidget {
  final StockModel stock;
  final bool inWatchlist;
  final VoidCallback onToggleWatch;

  const _StockRow({
    required this.stock,
    required this.inWatchlist,
    required this.onToggleWatch,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final price = Fmt.parse(stock.price);
    final pct = Fmt.parse(stock.percentChange) ?? Fmt.parse(stock.netChange);
    final high = Fmt.parse(stock.high);
    final low = Fmt.parse(stock.low);
    final initials = stock.tickerId.replaceAll(RegExp(r'[^A-Za-z]'), '');
    final changeColor = p.changeColor(pct);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.tint(changeColor),
              borderRadius: BorderRadius.circular(14),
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
                const SizedBox(height: 2),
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
              PriceText(price, style: t.num),
              const SizedBox(height: 4),
              ChangePill(pct, compact: true),
            ],
          ),
          _WatchToggle(active: inWatchlist, onTap: onToggleWatch),
        ],
      ),
    );
  }
}

/// Bookmark button that pops when toggled.
class _WatchToggle extends StatelessWidget {
  final bool active;
  final VoidCallback onTap;

  const _WatchToggle({required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return IconButton(
      tooltip: active ? 'Remove from watchlist' : 'Add to watchlist',
      onPressed: onTap,
      icon: AnimatedSwitcher(
        duration: Motion.of(context, Motion.medium),
        transitionBuilder: (child, anim) => ScaleTransition(
          scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
          child: child,
        ),
        child: Icon(
          active ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
          key: ValueKey(active),
          color: active ? p.primaryText : p.textDim,
        ),
      ),
    );
  }
}

/// Makes a non-scrolling child fill the viewport and still respond to
/// pull-to-refresh.
class _FillScrollable extends StatelessWidget {
  final Widget child;

  const _FillScrollable({required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(child: child),
        ),
      ),
    );
  }
}
