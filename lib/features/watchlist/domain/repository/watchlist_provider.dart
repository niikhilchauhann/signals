import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/config/api/yahoo_client.dart';
import '/core/utils/concurrency.dart';
import '../../../algorithm_engine/data/models/uni_stock_model.dart';
import '../../../home/domain/trade_scorer.dart';
import 'watchlist_repository.dart';

final watchlistRepositoryProvider = Provider((ref) => WatchlistRepository());

@immutable
class WatchlistsState {
  final List<String> names;
  final Map<String, List<String>> lists;
  final String active;

  const WatchlistsState(this.names, this.lists, this.active);

  List<String> get symbols => lists[active] ?? const [];
}

class WatchlistsNotifier extends Notifier<WatchlistsState> {
  WatchlistRepository get _repo => ref.read(watchlistRepositoryProvider);

  @override
  WatchlistsState build() =>
      WatchlistsState(_repo.names(), _repo.lists(), _repo.active());

  Future<void> _set(
    List<String> names,
    Map<String, List<String>> lists,
    String active,
  ) async {
    state = WatchlistsState(names, lists, active);
    await _repo.save(names, lists, active);
  }

  Map<String, List<String>> _copy() => {
    for (final e in state.lists.entries) e.key: List.of(e.value),
  };

  /// Adds [ticker] to [list] (default: the active list), if not already there.
  Future<void> add(String ticker, {String? list}) async {
    final name = list ?? state.active;
    final lists = _copy();
    final items = lists.putIfAbsent(name, () => []);
    if (!items.contains(ticker)) items.add(ticker);
    await _set(state.names, lists, state.active);
  }

  Future<void> remove(String ticker, {String? list}) async {
    final lists = _copy();
    lists[list ?? state.active]?.remove(ticker);
    await _set(state.names, lists, state.active);
  }

  /// Puts [ticker] back at [index] (used by undo).
  Future<void> insert(String ticker, int index) async {
    final lists = _copy();
    final items = lists.putIfAbsent(state.active, () => []);
    if (!items.contains(ticker)) {
      items.insert(index.clamp(0, items.length), ticker);
    }
    await _set(state.names, lists, state.active);
  }

  /// Moves the item at [oldIndex] so it ends up at [newIndex] (the final
  /// position, as ReorderableListView.onReorderItem reports it).
  Future<void> reorder(int oldIndex, int newIndex) async {
    final lists = _copy();
    final items = lists[state.active] ?? [];
    items.insert(newIndex, items.removeAt(oldIndex));
    await _set(state.names, lists, state.active);
  }

  Future<void> select(String name) => _set(state.names, state.lists, name);

  /// Creates a list and makes it active. Returns false if the name is taken
  /// or empty.
  Future<bool> createList(String name) async {
    final n = name.trim();
    if (n.isEmpty || state.names.contains(n)) return false;
    final lists = _copy()..[n] = [];
    await _set([...state.names, n], lists, n);
    return true;
  }

  Future<bool> renameList(String from, String to) async {
    final n = to.trim();
    if (n.isEmpty || state.names.contains(n)) return false;
    final lists = _copy();
    lists[n] = lists.remove(from) ?? [];
    final names = [for (final x in state.names) x == from ? n : x];
    await _set(names, lists, state.active == from ? n : state.active);
    return true;
  }

  /// Deletes a list. The last remaining list can't be deleted.
  Future<void> deleteList(String name) async {
    if (state.names.length <= 1) return;
    final lists = _copy()..remove(name);
    final names = state.names.where((x) => x != name).toList();
    await _set(names, lists, state.active == name ? names.first : state.active);
  }

  bool containsAnywhere(String ticker) =>
      state.lists.values.any((l) => l.contains(ticker));
}

final watchlistsProvider =
    NotifierProvider<WatchlistsNotifier, WatchlistsState>(
      WatchlistsNotifier.new,
    );

/// Tickers in the active list.
final watchlistProvider = Provider<List<String>>(
  (ref) => ref.watch(watchlistsProvider).symbols,
);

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
