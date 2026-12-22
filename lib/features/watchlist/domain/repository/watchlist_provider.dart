import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '/config/api/yahoo_client.dart';
import '/core/utils/concurrency.dart';
import '../../../algorithm_engine/data/models/uni_stock_model.dart';
import '../../../home/domain/trade_scorer.dart';
import 'watchlist_repository.dart';

final watchlistRepositoryProvider = Provider((ref) => WatchlistRepository());

class WatchlistNotifier extends StateNotifier<List<String>> {
  final WatchlistRepository repo;
  WatchlistNotifier(this.repo) : super(repo.getAll());

  Future<void> reload() async {
    state = repo.getAll();
  }

  Future<void> add(String symbol) async {
    await repo.add(symbol);
    state = repo.getAll();
  }

  Future<void> remove(String symbol) async {
    await repo.remove(symbol);
    state = repo.getAll();
  }

  bool contains(String symbol) => state.contains(symbol);
}

final watchlistProvider =
    StateNotifierProvider<WatchlistNotifier, List<String>>((ref) {
      final repo = ref.read(watchlistRepositoryProvider);
      return WatchlistNotifier(repo);
    });

final yahooClientProvider = Provider((ref) => YahooClient());

/// Latest quote for every watchlist symbol, keyed by symbol. Symbols Yahoo
/// can't resolve are simply missing from the map.
final watchlistQuotesProvider = FutureProvider<Map<String, StockModel>>((
  ref,
) async {
  final symbols = ref.watch(watchlistProvider);
  final yahoo = ref.read(yahooClientProvider);

  final quotes = await mapWithConcurrency(symbols, 4, (symbol) async {
    final yahooSymbol = TradeScorer.toYahooSymbol(symbol);
    if (yahooSymbol == null) return null;
    final chart = await yahoo.chart(yahooSymbol);
    return stockFromQuote(symbol, chart);
  }, onError: (s, e, _) => debugPrint('Watchlist quote failed for $s: $e'));

  return {for (final q in quotes.whereType<StockModel>()) q.tickerId: q};
});

/// Builds a [StockModel] row from a Yahoo quote.
StockModel stockFromQuote(String symbol, YahooChart q) {
  String fmt(double? v) => v == null ? '' : v.toStringAsFixed(2);
  return StockModel(
    tickerId: symbol,
    companyName: q.name ?? symbol,
    price: fmt(q.price),
    percentChange: fmt(q.changePercent),
    netChange: fmt(q.change),
    bid: '',
    ask: '',
    high: fmt(q.dayHigh),
    low: fmt(q.dayLow),
    open: q.opens.isEmpty ? '' : fmt(q.opens.first),
    lowCircuitLimit: '',
    upCircuitLimit: '',
    volume: q.volume?.toString() ?? '',
    close: fmt(q.previousClose),
    overallRating: '',
    shortTermTrends: '',
    longTermTrends: '',
    yearLow: fmt(q.yearLow),
    yearHigh: fmt(q.yearHigh),
  );
}
