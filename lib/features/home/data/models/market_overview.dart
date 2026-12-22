class MarketOverview {
  final String bias; // Bullish / Bearish / Range-bound / Market Closed
  final double intradayHigh;
  final double intradayLow;
  final double buyAbove;
  final double sellBelow;
  final String note;

  /// Latest index level, if known.
  final double? last;

  /// Change versus the previous session close, in percent.
  final double? changePercent;

  /// Today's closes, oldest first, for the intraday sparkline.
  final List<double> closes;

  MarketOverview({
    required this.bias,
    required this.intradayHigh,
    required this.intradayLow,
    required this.buyAbove,
    required this.sellBelow,
    required this.note,
    this.last,
    this.changePercent,
    this.closes = const [],
  });

  /// Intraday momentum from -1 (strongly down) to 1 (strongly up): the move
  /// from today's open, where ±1% maps to the ends of the gauge.
  double get momentum {
    if (closes.length < 2 || closes.first == 0) return 0;
    final pct = (closes.last - closes.first) / closes.first * 100;
    return pct.clamp(-1.0, 1.0).toDouble();
  }

  /// Derives the bias from today's candles (oldest first): bullish if the last
  /// close is more than 0.2% above the open, bearish if more than 0.2% below.
  /// Buy and sell triggers sit 20% inside the day's range.
  factory MarketOverview.fromCandles({
    required List<double> opens,
    required List<double> highs,
    required List<double> lows,
    required List<double> closes,
    double? previousClose,

    /// The official last price; the last 5-minute close can lag it.
    double? price,
  }) {
    if (opens.isEmpty || highs.isEmpty || lows.isEmpty || closes.isEmpty) {
      return MarketOverview(
        bias: 'Market Closed',
        intradayHigh: 0,
        intradayLow: 0,
        buyAbove: 0,
        sellBelow: 0,
        note:
            'Market is closed today. Intraday levels will be available once trading starts.',
      );
    }

    final open = opens.first;
    final last = price ?? closes.last;
    final high = highs.reduce((a, b) => a > b ? a : b);
    final low = lows.reduce((a, b) => a < b ? a : b);

    final String bias;
    if (last > open * 1.002) {
      bias = 'Bullish';
    } else if (last < open * 0.998) {
      bias = 'Bearish';
    } else {
      bias = 'Range-bound';
    }

    final range = high - low;
    final buyAbove = high - range * 0.2;
    final sellBelow = low + range * 0.2;

    final note = switch (bias) {
      'Bullish' =>
        'Nifty is above its open: buyers have the upper hand. Holding above '
            '${buyAbove.toStringAsFixed(0)} would confirm strength.',
      'Bearish' =>
        'Nifty is below its open: sellers have the upper hand. A move below '
            '${sellBelow.toStringAsFixed(0)} would confirm weakness.',
      _ =>
        'Nifty is near its open. Watch ${buyAbove.toStringAsFixed(0)} above '
            'and ${sellBelow.toStringAsFixed(0)} below for a breakout.',
    };

    return MarketOverview(
      bias: bias,
      intradayHigh: high,
      intradayLow: low,
      buyAbove: buyAbove,
      sellBelow: sellBelow,
      note: note,
      last: last,
      changePercent: previousClose == null || previousClose == 0
          ? null
          : (last - previousClose) / previousClose * 100,
      closes: closes,
    );
  }
}
