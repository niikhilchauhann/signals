import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/export.dart';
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

            return Scaffold(
              body: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFF7F9FF), Color(0xFFEFF2FF)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    children: [
                      _Header(
                        controller: _searchCtrl,
                        onSearch: (v) => _search.value = v,
                        onAddSymbol: () => _openAddSymbolDialog(context, ref),
                      ),
                      _ChipsRow(
                        selected: selectedValue,
                        labelBuilder: _chipLabel,
                        onSelected: (c) {
                          _selected.value = c;
                          _search.value = '';
                          _searchCtrl.clear();
                        },
                      ),
                      Expanded(
                        child: isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : RefreshIndicator(
                                onRefresh: _refreshVisibleSource,
                                child: error != null
                                    ? _FillScrollable(
                                        child: ErrorStateView(
                                          error: error,
                                          onRetry: _refreshVisibleSource,
                                        ),
                                      )
                                    : filtered.isEmpty
                                    ? _FillScrollable(
                                        child: _EmptyState(
                                          isWatchlist:
                                              selectedValue ==
                                              ChipSource.watchlist,
                                        ),
                                      )
                                    : ListView.separated(
                                        padding: const EdgeInsets.fromLTRB(
                                          16,
                                          10,
                                          16,
                                          18,
                                        ),
                                        itemCount: filtered.length,
                                        separatorBuilder: (_, __) =>
                                            const SizedBox(height: 12),
                                        itemBuilder: (context, index) {
                                          final st = filtered[index];
                                          final inWatch = ref
                                              .watch(watchlistProvider)
                                              .contains(st.tickerId);
                                          final chgText = st.percentChange;

                                          double? pct;
                                          try {
                                            pct =
                                                double.tryParse(
                                                  st.percentChange.replaceAll(
                                                    '%',
                                                    '',
                                                  ),
                                                ) ??
                                                double.tryParse(
                                                  st.netChange.replaceAll(
                                                    '%',
                                                    '',
                                                  ),
                                                );
                                          } catch (_) {
                                            pct = null;
                                          }

                                          final Color pctColor =
                                              (pct != null && pct < 0)
                                              ? AppColors.redLight
                                              : AppColors.green;

                                          return _StockCard(
                                            stock: st,
                                            changeText: chgText,
                                            changeColor: pctColor,
                                            inWatchlist: inWatch,
                                            onToggleWatch: () async {
                                              final notifier = ref.read(
                                                watchlistProvider.notifier,
                                              );
                                              if (inWatch) {
                                                await notifier.remove(
                                                  st.tickerId,
                                                );
                                              } else {
                                                await notifier.add(st.tickerId);
                                              }
                                            },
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

class _Header extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onSearch;
  final VoidCallback onAddSymbol;

  const _Header({
    required this.controller,
    required this.onSearch,
    required this.onAddSymbol,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Watchlist', style: AppTextTheme.size24Bold),
                  const SizedBox(height: 4),
                ],
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: onAddSymbol,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPurple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: 'Search symbol or company',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFE3E7F3)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFE3E7F3)),
              ),
            ),
            onChanged: onSearch,
          ),
        ],
      ),
    );
  }
}

class _ChipsRow extends StatelessWidget {
  final ChipSource selected;
  final String Function(ChipSource) labelBuilder;
  final ValueChanged<ChipSource> onSelected;

  const _ChipsRow({
    required this.selected,
    required this.labelBuilder,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final icons = {
      ChipSource.watchlist: Icons.bookmark_rounded,
      ChipSource.trending: Icons.trending_up_rounded,
      ChipSource.nseActive: Icons.flash_on_rounded,
      ChipSource.bseActive: Icons.electric_bolt_rounded,
      ChipSource.week52: Icons.timeline_rounded,
      ChipSource.priceShockers: Icons.warning_amber_rounded,
    };

    return SizedBox(
      height: 64,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        scrollDirection: Axis.horizontal,
        children: ChipSource.values.map((c) {
          final isSelected = c == selected;
          final color = isSelected
              ? AppColors.primaryPurple
              : const Color(0xFFE3E7F3);
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ChoiceChip(
              avatar: Icon(icons[c], size: 16),
              label: Text(labelBuilder(c)),
              selected: isSelected,
              selectedColor: color,
              backgroundColor: Colors.white,
              side: BorderSide(color: color),
              labelStyle: AppTextTheme.size12Bold.copyWith(
                color: isSelected ? Colors.white : AppColors.darkGrey,
              ),
              onSelected: (_) => onSelected(c),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _StockCard extends StatelessWidget {
  final StockModel stock;
  final String changeText;
  final Color changeColor;
  final bool inWatchlist;
  final VoidCallback onToggleWatch;

  const _StockCard({
    required this.stock,
    required this.changeText,
    required this.changeColor,
    required this.inWatchlist,
    required this.onToggleWatch,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3E7F3)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stock.companyName,
                  style: AppTextTheme.size18Bold,
                  maxLines: 2,
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF2FB),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    stock.tickerId,
                    style: AppTextTheme.size12Normal.copyWith(
                      color: AppColors.darkGrey,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _Pill(label: 'High', value: stock.high),
                    const SizedBox(width: 6),
                    _Pill(label: 'Low', value: stock.low),
                    const SizedBox(width: 6),
                    _Pill(label: 'Bid', value: stock.bid),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₹${stock.price.isNotEmpty ? stock.price : '-'}',
                style: AppTextTheme.size18Bold,
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: changeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '± ${changeText.isNotEmpty ? changeText : 'NA'}%',
                  style: AppTextTheme.size12Bold.copyWith(color: changeColor),
                ),
              ),
              // const SizedBox(height: 12),
              IconButton(
                icon: Icon(
                  inWatchlist ? Icons.check_circle : Icons.add_circle_outline,
                  color: inWatchlist ? AppColors.green : AppColors.grey,
                ),
                onPressed: onToggleWatch,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final String value;

  const _Pill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final display = (value.isNotEmpty) ? value : 'NA';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7FB),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label: $display',
        style: AppTextTheme.size12Normal.copyWith(color: AppColors.darkGrey),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool isWatchlist;

  const _EmptyState({required this.isWatchlist});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.explore_outlined,
              size: 64,
              color: Color(0xFFB0B3C5),
            ),
            const SizedBox(height: 12),
            Text(
              isWatchlist
                  ? 'Your watchlist is empty.'
                  : 'No results in this filter.',
              textAlign: TextAlign.center,
              style: AppTextTheme.size16Bold.copyWith(
                color: AppColors.darkGrey,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isWatchlist
                  ? 'Search or add symbols to start tracking moves.'
                  : 'Try another filter or search query.',
              textAlign: TextAlign.center,
              style: AppTextTheme.size14Normal.copyWith(color: AppColors.grey),
            ),
          ],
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
