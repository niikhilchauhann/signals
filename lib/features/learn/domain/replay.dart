import '/features/market/domain/market_hours.dart';
import '/features/market/domain/market_models.dart';

/// Splits intraday candles into trading sessions by IST calendar day,
/// oldest first.
List<List<Candle>> splitSessions(List<Candle> candles) {
  final out = <List<Candle>>[];
  DateTime? day;
  for (final c in candles) {
    final d = istDay(c.time);
    if (d != day) {
      out.add([]);
      day = d;
    }
    out.last.add(c);
  }
  return out;
}

/// Sessions complete enough to replay: at least [minCandles] candles
/// (a full NSE day is 75 five-minute candles), excluding [today]'s session.
List<List<Candle>> replayableSessions(
  List<Candle> candles,
  DateTime today, {
  int minCandles = 60,
}) {
  final todayKey = istDay(today);
  return [
    for (final s in splitSessions(candles))
      if (s.length >= minCandles && istDay(s.first.time) != todayKey) s,
  ];
}

/// The IST calendar day of a UTC time, as a UTC midnight.
DateTime istDay(DateTime utc) {
  final ist = MarketHours.toIst(utc);
  return DateTime.utc(ist.year, ist.month, ist.day);
}

/// One completed round trip in a replay.
class PaperTrade {
  final bool long;
  final int quantity;
  final double entry;
  final double exit;

  const PaperTrade({
    required this.long,
    required this.quantity,
    required this.entry,
    required this.exit,
  });

  double get pnl => (exit - entry) * quantity * (long ? 1 : -1);
}

/// Virtual money for a replay: one position at a time, long or short,
/// sized to use the available cash. Charges are ignored.
class PaperBook {
  static const startingCash = 100000.0;

  /// Signed quantity: positive is long, negative short, zero flat.
  final int quantity;
  final double entryPrice;
  final List<PaperTrade> trades;

  const PaperBook({
    this.quantity = 0,
    this.entryPrice = 0,
    this.trades = const [],
  });

  bool get flat => quantity == 0;
  bool get long => quantity > 0;

  double get realized => trades.fold(0.0, (a, t) => a + t.pnl);

  /// Cash to size the next position with: starting money plus realized P&L.
  double get buyingPower => startingCash + realized;

  double unrealized(double price) => flat ? 0 : (price - entryPrice) * quantity;

  double pnl(double price) => realized + unrealized(price);

  int _size(double price) =>
      price <= 0 ? 0 : (buyingPower / price).floor().clamp(0, 1 << 30);

  /// Opens a long position, or does nothing if a position is open.
  PaperBook buy(double price) => flat && _size(price) > 0
      ? PaperBook(quantity: _size(price), entryPrice: price, trades: trades)
      : this;

  /// Opens a short position (intraday only), or does nothing if a position
  /// is open.
  PaperBook short(double price) => flat && _size(price) > 0
      ? PaperBook(quantity: -_size(price), entryPrice: price, trades: trades)
      : this;

  /// Closes the open position at [price].
  PaperBook exit(double price) => flat
      ? this
      : PaperBook(
          trades: [
            ...trades,
            PaperTrade(
              long: long,
              quantity: quantity.abs(),
              entry: entryPrice,
              exit: price,
            ),
          ],
        );
}
