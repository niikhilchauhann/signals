/// Plain market data types, independent of any data provider.
library;

class Candle {
  final DateTime time; // UTC
  final double open;
  final double high;
  final double low;
  final double close;
  final int volume;

  const Candle({
    required this.time,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    this.volume = 0,
  });

  bool get isUp => close >= open;
}

/// Latest price snapshot for a symbol.
class Quote {
  final String symbol;
  final String name;
  final double? price;
  final double? previousClose;
  final double? open;
  final double? dayHigh;
  final double? dayLow;
  final double? yearHigh;
  final double? yearLow;
  final int? volume;

  const Quote({
    required this.symbol,
    required this.name,
    this.price,
    this.previousClose,
    this.open,
    this.dayHigh,
    this.dayLow,
    this.yearHigh,
    this.yearLow,
    this.volume,
  });

  double? get change =>
      price != null && previousClose != null ? price! - previousClose! : null;

  double? get changePercent =>
      change != null && previousClose != null && previousClose != 0
      ? change! / previousClose! * 100
      : null;

  /// Where the price sits in its 52-week range, 0 (low) to 1 (high).
  double? get yearRangePosition {
    final p = price, lo = yearLow, hi = yearHigh;
    if (p == null || lo == null || hi == null || hi <= lo) return null;
    return ((p - lo) / (hi - lo)).clamp(0.0, 1.0);
  }
}

/// A searchable instrument.
class SymbolInfo {
  final String symbol; // Yahoo symbol, e.g. RELIANCE.NS or ^NSEI
  final String name;
  final String exchange;
  final String type; // EQUITY, INDEX, ETF, MUTUALFUND
  final String? sector;
  final String? industry;

  const SymbolInfo({
    required this.symbol,
    required this.name,
    this.exchange = 'NSE',
    this.type = 'EQUITY',
    this.sector,
    this.industry,
  });

  /// Display ticker without exchange suffix, e.g. RELIANCE or NIFTY 50.
  String get ticker => displayTicker(symbol);

  bool get isIndex => type == 'INDEX' || symbol.startsWith('^');

  Map<String, dynamic> toJson() => {
    'symbol': symbol,
    'name': name,
    'exchange': exchange,
    'type': type,
    'sector': sector,
    'industry': industry,
  };

  factory SymbolInfo.fromJson(Map j) => SymbolInfo(
    symbol: j['symbol'] as String,
    name: j['name'] as String,
    exchange: (j['exchange'] as String?) ?? 'NSE',
    type: (j['type'] as String?) ?? 'EQUITY',
    sector: j['sector'] as String?,
    industry: j['industry'] as String?,
  );
}

const _indexNames = {
  '^NSEI': 'NIFTY 50',
  '^NSEBANK': 'BANK NIFTY',
  '^BSESN': 'SENSEX',
  '^INDIAVIX': 'INDIA VIX',
};

String displayTicker(String symbol) =>
    _indexNames[symbol] ??
    symbol.replaceAll('.NS', '').replaceAll('.BO', '').replaceAll('^', '');

/// Chart ranges offered to users, mapped to Yahoo range/interval pairs.
enum Timeframe {
  d1('1D', '1d', '5m'),
  w1('1W', '5d', '30m'),
  m1('1M', '1mo', '1d'),
  m6('6M', '6mo', '1d'),
  y1('1Y', '1y', '1d'),
  y5('5Y', '5y', '1wk');

  final String label;
  final String range;
  final String interval;

  const Timeframe(this.label, this.range, this.interval);

  bool get isIntraday => this == d1 || this == w1;
}
