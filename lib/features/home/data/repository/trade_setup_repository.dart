import 'package:flutter/foundation.dart';

import '/config/api/yahoo_client.dart';
import '/core/errors/app_exception.dart';
import '/core/utils/concurrency.dart';
import '../../../algorithm_engine/data/models/uni_stock_model.dart';
import '../../../algorithm_engine/data/repository/stock_repository.dart';
import '../../domain/trade_scorer.dart';
import '../models/trade_setup_model.dart';

class TradeRepository {
  TradeRepository({StockRepository? stocks, YahooClient? yahoo})
    : _stocks = stocks ?? StockRepository(),
      _yahoo = yahoo ?? YahooClient();

  final StockRepository _stocks;
  final YahooClient _yahoo;

  /// Stocks taken from each IndianAPI list.
  static const _perList = 10;

  /// Parallel Yahoo requests; keeps us under Yahoo's rate limit.
  static const _maxConcurrent = 4;

  /// Candidates come from IndianAPI (trending gainers, NSE and BSE most
  /// active). Each is scored from 6 months of hourly Yahoo candles, falling
  /// back to the IndianAPI snapshot when Yahoo has no usable data.
  ///
  /// Throws [AppException] only when every candidate source failed.
  Future<List<TradeSetup>> fetchTopTrades() async {
    final errors = <AppException>[];

    Future<List<StockModel>> safely(
      Future<List<StockModel>> Function() load,
    ) async {
      try {
        return await load();
      } catch (e) {
        errors.add(AppException.from(e, source: 'IndianAPI'));
        return const [];
      }
    }

    final lists = await Future.wait([
      safely(
        () async =>
            (await _stocks.fetchTrendingStocks()).trendingStocks.topGainers,
      ),
      safely(_stocks.fetchNseMostActiveStocks),
      safely(_stocks.fetchBseMostActiveStocks),
    ]);

    if (errors.length == lists.length) throw errors.first;

    final candidates = <String, StockModel>{};
    for (final list in lists) {
      for (final stock in list.take(_perList)) {
        candidates.putIfAbsent(stock.tickerId, () => stock);
      }
    }

    final setups = await mapWithConcurrency(
      candidates.values.toList(),
      _maxConcurrent,
      _analyze,
      onError: (s, e, _) =>
          debugPrint('Trade analysis failed for ${s.tickerId}: $e'),
    );

    final result = setups.whereType<TradeSetup>().toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    return result;
  }

  Future<TradeSetup> _analyze(StockModel stock) async {
    final yahooSymbol = TradeScorer.toYahooSymbol(stock.tickerId);
    if (yahooSymbol != null) {
      try {
        final chart = await _yahoo.chart(
          yahooSymbol,
          range: '6mo',
          interval: '1h',
        );
        if (chart.closes.isNotEmpty) {
          return TradeScorer.scoreTechnical(
            name: stock.companyName,
            symbol: yahooSymbol,
            closes: chart.closes,
            volumes: chart.volumes,
          );
        }
      } on AppException catch (e) {
        debugPrint('Yahoo skipped for $yahooSymbol: $e');
      }
    }
    return TradeScorer.scoreFromSnapshot(stock);
  }
}
