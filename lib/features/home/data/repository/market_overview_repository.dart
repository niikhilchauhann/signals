import '/config/api/yahoo_client.dart';
import '../models/market_overview.dart';

class MarketRepository {
  MarketRepository({YahooClient? yahoo}) : _yahoo = yahoo ?? YahooClient();

  final YahooClient _yahoo;

  /// Nifty 50 intraday bias and key levels from today's 5-minute candles.
  Future<MarketOverview> fetchMarketOverview() async {
    final chart = await _yahoo.chart('^NSEI', range: '1d', interval: '5m');
    return MarketOverview.fromCandles(
      opens: chart.opens,
      highs: chart.highs,
      lows: chart.lows,
      closes: chart.closes,
      previousClose: chart.previousClose,
      price: chart.price,
    );
  }
}
