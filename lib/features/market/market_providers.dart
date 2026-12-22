import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/errors/app_exception.dart';
import '/core/utils/concurrency.dart';
import '/features/cache_service/data/repository/cache_service.dart';
import 'data/market_data_source.dart';
import 'domain/market_hours.dart';
import 'domain/market_models.dart';
import 'domain/technical_analysis.dart';
import 'domain/universe.dart';

final marketDataSourceProvider = Provider<MarketDataSource>(
  (ref) => YahooMarketDataSource(),
);

/// Current time; overridable in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

bool marketOpenNow(Ref ref) => MarketHours.isOpen(ref.read(clockProvider)());

// ── Universe (50 large caps, 2 years of daily candles) ──────────────────────

const _universeCacheKey = 'universe:2y:v1';

Map<String, dynamic> _encode(SymbolInfo s, List<Candle> c) => {
  's': s.symbol,
  't': [for (final x in c) x.time.millisecondsSinceEpoch],
  'o': [for (final x in c) x.open],
  'h': [for (final x in c) x.high],
  'l': [for (final x in c) x.low],
  'c': [for (final x in c) x.close],
  'v': [for (final x in c) x.volume],
};

List<Candle> _decode(Map m) {
  final t = (m['t'] as List).cast<num>();
  final o = (m['o'] as List).cast<num>();
  final h = (m['h'] as List).cast<num>();
  final l = (m['l'] as List).cast<num>();
  final c = (m['c'] as List).cast<num>();
  final v = (m['v'] as List).cast<num>();
  return [
    for (var i = 0; i < c.length; i++)
      Candle(
        time: DateTime.fromMillisecondsSinceEpoch(t[i].toInt(), isUtc: true),
        open: o[i].toDouble(),
        high: h[i].toDouble(),
        low: l[i].toDouble(),
        close: c[i].toDouble(),
        volume: v[i].toInt(),
      ),
  ];
}

/// Indicator series for every stock in [largeCapUniverse]. Stocks that fail
/// to load are skipped; the whole load fails only if none succeed.
final universeProvider = FutureProvider<List<TechSeries>>((ref) async {
  final open = marketOpenNow(ref);
  final ttl = open ? const Duration(minutes: 30) : const Duration(hours: 6);
  if (CacheService.isFresh(_universeCacheKey, ttl)) {
    final cached = CacheService.getAny(_universeCacheKey);
    if (cached is List && cached.isNotEmpty) {
      final bySymbol = {
        for (final m in cached.cast<Map>()) m['s'] as String: m,
      };
      return [
        for (final info in largeCapUniverse)
          if (bySymbol[info.symbol] != null)
            TechSeries.of(info, _decode(bySymbol[info.symbol]!)),
      ];
    }
  }

  final source = ref.read(marketDataSourceProvider);
  Object? firstError;
  final loaded = await mapWithConcurrency(
    largeCapUniverse,
    6,
    (info) async => (
      info,
      (await source.history(info.symbol, range: '2y', interval: '1d')).$2,
    ),
    onError: (info, e, _) {
      firstError ??= e;
      debugPrint('Universe: ${info.symbol} failed: $e');
    },
  );
  final ok = loaded
      .whereType<(SymbolInfo, List<Candle>)>()
      .where((x) => x.$2.length > 30)
      .toList();
  if (ok.isEmpty) {
    throw firstError ??
        const AppException(AppErrorKind.unknown, source: 'Yahoo Finance');
  }
  await CacheService.set(_universeCacheKey, [
    for (final x in ok) _encode(x.$1, x.$2),
  ]);
  return [for (final x in ok) TechSeries.of(x.$1, x.$2)];
});

/// Latest technical read for every universe stock, strongest first.
final universeSummariesProvider = FutureProvider<List<TechnicalSummary>>((
  ref,
) async {
  final universe = await ref.watch(universeProvider.future);
  return [for (final s in universe) TechnicalSummary.of(s)]
    ..sort((a, b) => b.score.compareTo(a.score));
});

/// Historical hit rate of each preset scan over the universe.
final backtestsProvider = FutureProvider<Map<String, BacktestResult>>((
  ref,
) async {
  final universe = await ref.watch(universeProvider.future);
  // Yield once so the first frame can paint before this CPU work runs.
  await Future<void>.delayed(Duration.zero);
  return {for (final scan in presetScans) scan.id: backtest(scan, universe)};
});

// ── Quotes ─────────────────────────────────────────────────────────────────

Future<List<Quote>> _quotes(Ref ref, List<SymbolInfo> list) async {
  final source = ref.read(marketDataSourceProvider);
  final out = await mapWithConcurrency(list, 6, (s) async {
    final q = await source.quote(s.symbol);
    return Quote(
      symbol: q.symbol,
      name: s.name,
      price: q.price,
      previousClose: q.previousClose,
      open: q.open,
      dayHigh: q.dayHigh,
      dayLow: q.dayLow,
      yearHigh: q.yearHigh,
      yearLow: q.yearLow,
      volume: q.volume,
    );
  });
  final quotes = out.whereType<Quote>().toList();
  if (quotes.isEmpty) {
    throw const AppException(AppErrorKind.offline, source: 'Yahoo Finance');
  }
  return quotes;
}

final sectorQuotesProvider = FutureProvider<List<Quote>>(
  (ref) => _quotes(ref, sectorIndices),
);
final globalQuotesProvider = FutureProvider<List<Quote>>(
  (ref) => _quotes(ref, globalCues),
);

/// Headline indices with today's intraday closes for sparklines.
final indexStripProvider = FutureProvider<List<(Quote, List<double>)>>((
  ref,
) async {
  final source = ref.read(marketDataSourceProvider);
  final out = await mapWithConcurrency(indianIndices, 4, (s) async {
    final (q, candles) = await source.history(
      s.symbol,
      range: '1d',
      interval: '5m',
    );
    return (
      Quote(
        symbol: s.symbol,
        name: s.name,
        price: q.price,
        previousClose: q.previousClose,
      ),
      [for (final c in candles) c.close],
    );
  });
  final rows = out.whereType<(Quote, List<double>)>().toList();
  if (rows.isEmpty) {
    throw const AppException(AppErrorKind.offline, source: 'Yahoo Finance');
  }
  return rows;
});

/// A quote that refreshes every 15 seconds while the NSE is open.
final liveQuoteProvider = StreamProvider.autoDispose.family<Quote, String>((
  ref,
  symbol,
) async* {
  final source = ref.read(marketDataSourceProvider);
  yield await source.quote(symbol);
  final indian =
      symbol.endsWith('.NS') ||
      symbol.endsWith('.BO') ||
      symbol.startsWith('^NSE') ||
      symbol == '^BSESN';
  while (indian && marketOpenNow(ref)) {
    await Future<void>.delayed(const Duration(seconds: 15));
    try {
      yield await source.quote(symbol);
    } catch (e) {
      debugPrint('Live quote $symbol: $e');
    }
  }
});

/// Candles for the chart on the stock detail page.
final candlesProvider = FutureProvider.autoDispose
    .family<List<Candle>, (String, Timeframe)>((ref, key) async {
      return ref.read(marketDataSourceProvider).candles(key.$1, key.$2);
    });

/// Daily candles for analysis on the detail page (1 year is enough for the
/// 200-day average).
final dailySeriesProvider = FutureProvider.autoDispose
    .family<TechSeries, SymbolInfo>((ref, info) async {
      final (_, candles) = await ref
          .read(marketDataSourceProvider)
          .history(info.symbol, range: '1y', interval: '1d');
      return TechSeries.of(info, candles);
    });

final symbolSearchProvider = FutureProvider.autoDispose
    .family<List<SymbolInfo>, String>((ref, query) async {
      final q = query.trim();
      if (q.length < 2) return const [];
      // Debounce: wait for typing to settle; a newer query disposes this one.
      var disposed = false;
      ref.onDispose(() => disposed = true);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (disposed) return const [];
      return ref.read(marketDataSourceProvider).search(q);
    });
