class MarketOverview {
  final String bias; // Bullish / Bearish / Range-bound / Market Closed
  final double intradayHigh;
  final double intradayLow;
  final double buyAbove;
  final double sellBelow;
  final String note;

  MarketOverview({
    required this.bias,
    required this.intradayHigh,
    required this.intradayLow,
    required this.buyAbove,
    required this.sellBelow,
    required this.note,
  });

  /// Derives the bias from today's candles (oldest first): bullish if the last
  /// close is more than 0.2% above the open, bearish if more than 0.2% below.
  /// Buy and sell triggers sit 20% inside the day's range.
  factory MarketOverview.fromCandles({
    required List<double> opens,
    required List<double> highs,
    required List<double> lows,
    required List<double> closes,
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
    final last = closes.last;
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
        'Bullish bias. Buy only above ${buyAbove.toStringAsFixed(0)}. Avoid shorts.',
      'Bearish' =>
        'Bearish bias. Sell only below ${sellBelow.toStringAsFixed(0)}. Avoid longs.',
      _ =>
        'Range-bound market. Trade only breakout above ${buyAbove.toStringAsFixed(0)} '
            'or breakdown below ${sellBelow.toStringAsFixed(0)}.',
    };

    return MarketOverview(
      bias: bias,
      intradayHigh: high,
      intradayLow: low,
      buyAbove: buyAbove,
      sellBelow: sellBelow,
      note: note,
    );
  }
}
