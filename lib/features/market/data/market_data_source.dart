import '/config/api/yahoo_client.dart';
import '../domain/market_models.dart';

/// Where prices come from. The app talks only to this interface, so a
/// licensed data vendor can replace Yahoo later (see DEVELOPMENT_PLAN S5).
abstract interface class MarketDataSource {
  Future<Quote> quote(String symbol);
  Future<List<Candle>> candles(String symbol, Timeframe timeframe);

  /// Candles for an explicit Yahoo range/interval, e.g. ('1y', '1d').
  Future<(Quote, List<Candle>)> history(
    String symbol, {
    required String range,
    required String interval,
  });
  Future<List<SymbolInfo>> search(String query);
}

class YahooMarketDataSource implements MarketDataSource {
  YahooMarketDataSource({YahooClient? client})
    : _yahoo = client ?? YahooClient();

  final YahooClient _yahoo;

  static Quote _quoteOf(YahooChart c, String symbol) => Quote(
    symbol: symbol,
    name: c.name ?? displayTicker(symbol),
    price: c.price,
    previousClose: c.previousClose,
    open: c.opens.isEmpty ? null : c.opens.last,
    dayHigh: c.dayHigh,
    dayLow: c.dayLow,
    yearHigh: c.yearHigh,
    yearLow: c.yearLow,
    volume: c.volume,
  );

  static List<Candle> _candlesOf(YahooChart c) => [
    for (var i = 0; i < c.closes.length; i++)
      Candle(
        time: i < c.times.length
            ? c.times[i]
            : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        open: c.opens[i],
        high: c.highs[i],
        low: c.lows[i],
        close: c.closes[i],
        volume: c.volumes[i],
      ),
  ];

  @override
  Future<Quote> quote(String symbol) async {
    final c = await _yahoo.chart(symbol, range: '1d', interval: '1d');
    final q = _quoteOf(c, symbol);
    // With a 1d/1d request the only candle is today's, so its open is the
    // session open.
    return q;
  }

  @override
  Future<List<Candle>> candles(String symbol, Timeframe tf) async =>
      (await history(symbol, range: tf.range, interval: tf.interval)).$2;

  @override
  Future<(Quote, List<Candle>)> history(
    String symbol, {
    required String range,
    required String interval,
  }) async {
    final c = await _yahoo.chart(symbol, range: range, interval: interval);
    return (_quoteOf(c, symbol), _candlesOf(c));
  }

  @override
  Future<List<SymbolInfo>> search(String query) async {
    final hits = await _yahoo.search(query);
    return [
      for (final h in hits)
        SymbolInfo(
          symbol: h.symbol,
          name: h.name,
          exchange: h.exchange,
          type: h.type,
          sector: h.sector,
          industry: h.industry,
        ),
    ];
  }
}
