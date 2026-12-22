import 'dart:math' as math;

/// Buy or sell.
enum Side { buy, sell }

/// How the order is priced.
enum OrderType {
  market('Market'),
  limit('Limit'),
  stopLoss('Stop-loss');

  final String label;
  const OrderType(this.label);
}

/// Intraday positions use margin and are squared off at 3:20 pm; delivery
/// needs the full amount and is held overnight.
enum Product {
  intraday('Intraday'),
  delivery('Delivery');

  final String label;
  const Product(this.label);
}

enum OrderStatus { open, executed, cancelled, rejected }

/// A paper order. Immutable; the engine returns updated copies.
class PaperOrder {
  final String id;
  final String symbol;
  final String name;
  final Side side;
  final OrderType type;
  final Product product;
  final int quantity;

  /// Limit price for limit orders.
  final double? limitPrice;

  /// Trigger price for stop-loss orders (they then execute at market).
  final double? triggerPrice;
  final OrderStatus status;
  final DateTime createdAt;
  final DateTime? executedAt;
  final double? fillPrice;

  /// Why it was rejected or cancelled, in plain words.
  final String? note;

  /// The user's reason for the trade, for the journal.
  final String? reason;

  const PaperOrder({
    required this.id,
    required this.symbol,
    required this.name,
    required this.side,
    required this.type,
    required this.product,
    required this.quantity,
    this.limitPrice,
    this.triggerPrice,
    this.status = OrderStatus.open,
    required this.createdAt,
    this.executedAt,
    this.fillPrice,
    this.note,
    this.reason,
  });

  bool get isOpen => status == OrderStatus.open;

  PaperOrder copyWith({
    OrderStatus? status,
    DateTime? executedAt,
    double? fillPrice,
    String? note,
  }) => PaperOrder(
    id: id,
    symbol: symbol,
    name: name,
    side: side,
    type: type,
    product: product,
    quantity: quantity,
    limitPrice: limitPrice,
    triggerPrice: triggerPrice,
    status: status ?? this.status,
    createdAt: createdAt,
    executedAt: executedAt ?? this.executedAt,
    fillPrice: fillPrice ?? this.fillPrice,
    note: note ?? this.note,
    reason: reason,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'symbol': symbol,
    'name': name,
    'side': side.name,
    'type': type.name,
    'product': product.name,
    'quantity': quantity,
    'limitPrice': limitPrice,
    'triggerPrice': triggerPrice,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
    'executedAt': executedAt?.toIso8601String(),
    'fillPrice': fillPrice,
    'note': note,
    'reason': reason,
  };

  factory PaperOrder.fromJson(Map j) => PaperOrder(
    id: j['id'] as String,
    symbol: j['symbol'] as String,
    name: j['name'] as String? ?? j['symbol'] as String,
    side: Side.values.byName(j['side'] as String),
    type: OrderType.values.byName(j['type'] as String),
    product: Product.values.byName(j['product'] as String),
    quantity: (j['quantity'] as num).toInt(),
    limitPrice: (j['limitPrice'] as num?)?.toDouble(),
    triggerPrice: (j['triggerPrice'] as num?)?.toDouble(),
    status: OrderStatus.values.byName(j['status'] as String),
    createdAt: DateTime.parse(j['createdAt'] as String),
    executedAt: DateTime.tryParse(j['executedAt'] as String? ?? ''),
    fillPrice: (j['fillPrice'] as num?)?.toDouble(),
    note: j['note'] as String?,
    reason: j['reason'] as String?,
  );
}

/// An open position in one symbol and product. Quantity is signed:
/// negative is an intraday short.
class Position {
  final String symbol;
  final String name;
  final Product product;
  final int quantity;
  final double avgPrice;
  final DateTime openedAt;
  final String? reason;

  const Position({
    required this.symbol,
    required this.name,
    required this.product,
    required this.quantity,
    required this.avgPrice,
    required this.openedAt,
    this.reason,
  });

  String get key => positionKey(symbol, product);
  bool get isLong => quantity > 0;
  double get invested => avgPrice * quantity.abs();
  double unrealized(double price) => (price - avgPrice) * quantity;

  Map<String, dynamic> toJson() => {
    'symbol': symbol,
    'name': name,
    'product': product.name,
    'quantity': quantity,
    'avgPrice': avgPrice,
    'openedAt': openedAt.toIso8601String(),
    'reason': reason,
  };

  factory Position.fromJson(Map j) => Position(
    symbol: j['symbol'] as String,
    name: j['name'] as String? ?? j['symbol'] as String,
    product: Product.values.byName(j['product'] as String),
    quantity: (j['quantity'] as num).toInt(),
    avgPrice: (j['avgPrice'] as num).toDouble(),
    openedAt: DateTime.parse(j['openedAt'] as String),
    reason: j['reason'] as String?,
  );
}

String positionKey(String symbol, Product product) => '$symbol|${product.name}';

/// A finished round trip (or part of one), with journal fields.
class ClosedTrade {
  final String id;
  final String symbol;
  final String name;
  final Product product;
  final bool long;
  final int quantity;
  final double entry;
  final double exit;
  final DateTime openedAt;
  final DateTime closedAt;

  /// Estimated charges for both legs of this trade.
  final double charges;
  final String? reason;
  final String? emotion;
  final String? note;

  const ClosedTrade({
    required this.id,
    required this.symbol,
    required this.name,
    required this.product,
    required this.long,
    required this.quantity,
    required this.entry,
    required this.exit,
    required this.openedAt,
    required this.closedAt,
    this.charges = 0,
    this.reason,
    this.emotion,
    this.note,
  });

  double get grossPnl => (exit - entry) * quantity * (long ? 1 : -1);
  double get netPnl => grossPnl - charges;

  /// Return on the money put in, as a percentage.
  double get returnPercent =>
      entry == 0 ? 0 : (exit - entry) / entry * 100 * (long ? 1 : -1);

  bool get journaled => emotion != null || (note?.isNotEmpty ?? false);

  ClosedTrade withJournal({String? reason, String? emotion, String? note}) =>
      ClosedTrade(
        id: id,
        symbol: symbol,
        name: name,
        product: product,
        long: long,
        quantity: quantity,
        entry: entry,
        exit: exit,
        openedAt: openedAt,
        closedAt: closedAt,
        charges: charges,
        reason: reason ?? this.reason,
        emotion: emotion ?? this.emotion,
        note: note ?? this.note,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'symbol': symbol,
    'name': name,
    'product': product.name,
    'long': long,
    'quantity': quantity,
    'entry': entry,
    'exit': exit,
    'openedAt': openedAt.toIso8601String(),
    'closedAt': closedAt.toIso8601String(),
    'charges': charges,
    'reason': reason,
    'emotion': emotion,
    'note': note,
  };

  factory ClosedTrade.fromJson(Map j) => ClosedTrade(
    id: j['id'] as String,
    symbol: j['symbol'] as String,
    name: j['name'] as String? ?? j['symbol'] as String,
    product: Product.values.byName(j['product'] as String),
    long: j['long'] as bool,
    quantity: (j['quantity'] as num).toInt(),
    entry: (j['entry'] as num).toDouble(),
    exit: (j['exit'] as num).toDouble(),
    openedAt: DateTime.parse(j['openedAt'] as String),
    closedAt: DateTime.parse(j['closedAt'] as String),
    charges: (j['charges'] as num?)?.toDouble() ?? 0,
    reason: j['reason'] as String?,
    emotion: j['emotion'] as String?,
    note: j['note'] as String?,
  );
}

/// Approximate Indian equity charges for one leg, in rupees. Based on a
/// typical discount broker; real charges vary by broker and change over time.
abstract final class Charges {
  static double estimate({
    required Side side,
    required Product product,
    required double value,
  }) {
    final intraday = product == Product.intraday;
    // Brokerage: ₹20 or 0.03% (lower) intraday, free for delivery.
    final brokerage = intraday ? math.min(20.0, value * 0.0003) : 0.0;
    // Securities transaction tax.
    final stt = intraday
        ? (side == Side.sell ? value * 0.00025 : 0.0)
        : value * 0.001;
    final exchange = value * 0.0000297; // NSE transaction charge
    final sebi = value * 0.000001; // ₹10 per crore
    final gst = (brokerage + exchange + sebi) * 0.18;
    final stamp = side == Side.buy
        ? value * (intraday ? 0.00003 : 0.00015)
        : 0.0;
    return brokerage + stt + exchange + sebi + gst + stamp;
  }
}

/// The whole paper account. Immutable: every action returns a new account.
class PaperAccount {
  static const startingCash = 1000000.0; // ₹10 lakh

  /// Intraday positions block this share of their value (5x leverage).
  static const intradayMargin = 0.2;

  final double cash;
  final List<PaperOrder> orders;
  final Map<String, Position> positions;
  final List<ClosedTrade> trades;
  final DateTime createdAt;

  const PaperAccount({
    required this.cash,
    this.orders = const [],
    this.positions = const {},
    this.trades = const [],
    required this.createdAt,
  });

  factory PaperAccount.fresh(DateTime now) =>
      PaperAccount(cash: startingCash, createdAt: now);

  double get realizedPnl => trades.fold(0.0, (a, t) => a + t.netPnl);
  double get totalCharges => trades.fold(0.0, (a, t) => a + t.charges);
  List<PaperOrder> get openOrders => [
    for (final o in orders)
      if (o.isOpen) o,
  ];
  Iterable<Position> get holdings =>
      positions.values.where((p) => p.product == Product.delivery);
  Iterable<Position> get intradayPositions =>
      positions.values.where((p) => p.product == Product.intraday);

  /// Cash locked in a position: full value for delivery, margin for intraday.
  static double blocked(Position p) =>
      p.invested * (p.product == Product.intraday ? intradayMargin : 1);

  /// Account value at current [prices] (missing prices use the average).
  double equity(Map<String, double> prices) {
    var v = cash;
    for (final p in positions.values) {
      final price = prices[p.symbol] ?? p.avgPrice;
      v += blocked(p) + p.unrealized(price);
    }
    return v;
  }

  double unrealized(Map<String, double> prices) => positions.values.fold(
    0.0,
    (a, p) => a + p.unrealized(prices[p.symbol] ?? p.avgPrice),
  );

  PaperAccount copyWith({
    double? cash,
    List<PaperOrder>? orders,
    Map<String, Position>? positions,
    List<ClosedTrade>? trades,
  }) => PaperAccount(
    cash: cash ?? this.cash,
    orders: orders ?? this.orders,
    positions: positions ?? this.positions,
    trades: trades ?? this.trades,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'cash': cash,
    'orders': [for (final o in orders) o.toJson()],
    'positions': [for (final p in positions.values) p.toJson()],
    'trades': [for (final t in trades) t.toJson()],
    'createdAt': createdAt.toIso8601String(),
  };

  factory PaperAccount.fromJson(Map j, DateTime now) {
    try {
      final positions = [
        for (final p in (j['positions'] as List? ?? const []))
          Position.fromJson(p as Map),
      ];
      return PaperAccount(
        cash: (j['cash'] as num).toDouble(),
        orders: [
          for (final o in (j['orders'] as List? ?? const []))
            PaperOrder.fromJson(o as Map),
        ],
        positions: {for (final p in positions) p.key: p},
        trades: [
          for (final t in (j['trades'] as List? ?? const []))
            ClosedTrade.fromJson(t as Map),
        ],
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? now,
      );
    } catch (_) {
      return PaperAccount.fresh(now);
    }
  }
}

/// Result of placing or processing orders.
class EngineResult {
  final PaperAccount account;

  /// Orders that filled during this step (for notifications).
  final List<PaperOrder> filled;

  /// Set when the order was rejected, in plain words.
  final String? error;

  const EngineResult(this.account, {this.filled = const [], this.error});
}

/// Paper order matching. Pure functions over [PaperAccount] so they are easy
/// to test; prices come from the caller.
abstract final class PaperEngine {
  /// Intraday positions are squared off at 3:20 pm IST.
  static const squareOffMinute = 15 * 60 + 20;

  /// Validates and places [order]. Market orders fill at once at
  /// [lastPrice]; marketable limit orders fill at the better price; other
  /// limit and stop-loss orders wait for [onPrice].
  static EngineResult place(
    PaperAccount a,
    PaperOrder order,
    double lastPrice,
    DateTime now,
  ) {
    final error = _validate(a, order, lastPrice);
    if (error != null) {
      return EngineResult(
        a.copyWith(
          orders: [
            order.copyWith(status: OrderStatus.rejected, note: error),
            ...a.orders,
          ],
        ),
        error: error,
      );
    }
    final placed = a.copyWith(orders: [order, ...a.orders]);
    return onPrice(placed, order.symbol, lastPrice, now);
  }

  static String? _validate(PaperAccount a, PaperOrder o, double price) {
    if (o.quantity <= 0) return 'Enter a quantity of at least 1.';
    if (price <= 0) return 'No price available for this stock right now.';
    if (o.type == OrderType.limit && (o.limitPrice ?? 0) <= 0) {
      return 'Enter a limit price.';
    }
    if (o.type == OrderType.stopLoss && (o.triggerPrice ?? 0) <= 0) {
      return 'Enter a trigger price.';
    }
    final pos = a.positions[positionKey(o.symbol, o.product)];
    final held = pos?.quantity ?? 0;
    if (o.product == Product.delivery && o.side == Side.sell) {
      if (held < o.quantity) {
        return held == 0
            ? 'You don\'t hold this stock. Short selling is only allowed '
                  'intraday.'
            : 'You hold only $held shares.';
      }
      return null;
    }
    // Opening or adding: check buying power.
    final opening = switch (o.side) {
      Side.buy => held >= 0 ? o.quantity : math.max(0, o.quantity + held),
      Side.sell => held <= 0 ? o.quantity : math.max(0, o.quantity - held),
    };
    final estPrice = o.limitPrice ?? o.triggerPrice ?? price;
    final need =
        opening *
            estPrice *
            (o.product == Product.intraday ? PaperAccount.intradayMargin : 1) +
        Charges.estimate(
          side: o.side,
          product: o.product,
          value: opening * estPrice,
        );
    if (opening > 0 && need > a.cash + 1e-6) {
      return 'Not enough funds: this needs ₹${need.toStringAsFixed(0)} '
          'but ₹${a.cash.toStringAsFixed(0)} is available.';
    }
    return null;
  }

  /// Checks open orders for [symbol] against [price] and fills those that
  /// should execute.
  static EngineResult onPrice(
    PaperAccount a,
    String symbol,
    double price,
    DateTime now,
  ) {
    if (price <= 0) return EngineResult(a);
    var acc = a;
    final filled = <PaperOrder>[];
    for (final o in a.orders) {
      if (!o.isOpen || o.symbol != symbol) continue;
      final fillAt = switch (o.type) {
        OrderType.market => price,
        OrderType.limit =>
          o.side == Side.buy
              ? (price <= o.limitPrice! ? math.min(price, o.limitPrice!) : null)
              : (price >= o.limitPrice!
                    ? math.max(price, o.limitPrice!)
                    : null),
        OrderType.stopLoss =>
          o.side == Side.buy
              ? (price >= o.triggerPrice! ? price : null)
              : (price <= o.triggerPrice! ? price : null),
      };
      if (fillAt == null) continue;
      // Re-check funds at fill time; prices may have moved.
      final error = _validate(
        acc.copyWith(
          orders: [
            for (final x in acc.orders)
              if (x.id != o.id) x,
          ],
        ),
        o.type == OrderType.market ? o : _asMarket(o),
        fillAt,
      );
      if (error != null) {
        acc = _replace(
          acc,
          o.copyWith(status: OrderStatus.rejected, note: error),
        );
        continue;
      }
      final done = o.copyWith(
        status: OrderStatus.executed,
        executedAt: now,
        fillPrice: fillAt,
      );
      acc = _apply(_replace(acc, done), done, now);
      filled.add(done);
    }
    return EngineResult(acc, filled: filled);
  }

  static PaperOrder _asMarket(PaperOrder o) => PaperOrder(
    id: o.id,
    symbol: o.symbol,
    name: o.name,
    side: o.side,
    type: OrderType.market,
    product: o.product,
    quantity: o.quantity,
    createdAt: o.createdAt,
  );

  static PaperAccount _replace(PaperAccount a, PaperOrder o) =>
      a.copyWith(orders: [for (final x in a.orders) x.id == o.id ? o : x]);

  /// Applies a fill to cash, positions and closed trades.
  static PaperAccount _apply(PaperAccount a, PaperOrder o, DateTime now) {
    final price = o.fillPrice!;
    final key = positionKey(o.symbol, o.product);
    final pos = a.positions[key];
    final held = pos?.quantity ?? 0;
    final signed = o.side == Side.buy ? o.quantity : -o.quantity;
    final margin = o.product == Product.intraday
        ? PaperAccount.intradayMargin
        : 1.0;
    final legCharges = Charges.estimate(
      side: o.side,
      product: o.product,
      value: price * o.quantity,
    );

    var cash = a.cash;
    final positions = {...a.positions};
    final trades = [...a.trades];

    // Part of the fill that closes an existing opposite position.
    final closing = held == 0 || held.sign == signed.sign
        ? 0
        : math.min(held.abs(), signed.abs());
    final opening = signed.abs() - closing;

    if (closing > 0) {
      final p = pos!;
      final pnl = (price - p.avgPrice) * closing * (p.isLong ? 1 : -1);
      // Release the blocked money plus the profit or loss.
      cash += p.avgPrice * closing * margin + pnl;
      final entryCharges = Charges.estimate(
        side: p.isLong ? Side.buy : Side.sell,
        product: p.product,
        value: p.avgPrice * closing,
      );
      final exitCharges = legCharges * closing / o.quantity;
      cash -= exitCharges;
      trades.insert(
        0,
        ClosedTrade(
          id: '${o.id}-c',
          symbol: p.symbol,
          name: p.name,
          product: p.product,
          long: p.isLong,
          quantity: closing,
          entry: p.avgPrice,
          exit: price,
          openedAt: p.openedAt,
          closedAt: now,
          charges: entryCharges + exitCharges,
          reason: p.reason,
        ),
      );
      final left = held + (p.isLong ? -closing : closing);
      if (left == 0) {
        positions.remove(key);
      } else {
        positions[key] = Position(
          symbol: p.symbol,
          name: p.name,
          product: p.product,
          quantity: left,
          avgPrice: p.avgPrice,
          openedAt: p.openedAt,
          reason: p.reason,
        );
      }
    }

    if (opening > 0) {
      final current = positions[key];
      final q0 = current?.quantity.abs() ?? 0;
      final avg = current == null
          ? price
          : (current.avgPrice * q0 + price * opening) / (q0 + opening);
      cash -= price * opening * margin;
      cash -= legCharges * opening / o.quantity;
      positions[key] = Position(
        symbol: o.symbol,
        name: o.name,
        product: o.product,
        quantity: (q0 + opening) * signed.sign,
        avgPrice: avg,
        openedAt: current?.openedAt ?? now,
        reason: current?.reason ?? o.reason,
      );
    }

    return a.copyWith(cash: cash, positions: positions, trades: trades);
  }

  /// Cancels an open order.
  static PaperAccount cancel(PaperAccount a, String orderId) => _replace(
    a,
    a.orders
        .firstWhere((o) => o.id == orderId)
        .copyWith(status: OrderStatus.cancelled, note: 'Cancelled by you'),
  );

  /// Squares off intraday positions and cancels intraday orders left from an
  /// earlier session, or from today after 3:20 pm IST. [priceOf] gives the
  /// last price; positions without one close at their average price.
  static EngineResult squareOff(
    PaperAccount a,
    DateTime nowUtc,
    double? Function(String symbol) priceOf,
  ) {
    final ist = nowUtc.toUtc().add(const Duration(hours: 5, minutes: 30));
    final today = DateTime.utc(ist.year, ist.month, ist.day);
    final afterCutoff = ist.hour * 60 + ist.minute >= squareOffMinute;

    bool expired(DateTime opened) {
      final o = opened.toUtc().add(const Duration(hours: 5, minutes: 30));
      final day = DateTime.utc(o.year, o.month, o.day);
      return day.isBefore(today) || afterCutoff;
    }

    var acc = a;
    for (final o in a.orders) {
      if (o.isOpen && o.product == Product.intraday && expired(o.createdAt)) {
        acc = _replace(
          acc,
          o.copyWith(
            status: OrderStatus.cancelled,
            note: 'Intraday orders expire at 3:20 pm',
          ),
        );
      }
    }
    final filled = <PaperOrder>[];
    for (final p in a.intradayPositions.toList()) {
      if (!expired(p.openedAt)) continue;
      final price = priceOf(p.symbol) ?? p.avgPrice;
      final o = PaperOrder(
        id: 'sq-${p.symbol}-${nowUtc.millisecondsSinceEpoch}',
        symbol: p.symbol,
        name: p.name,
        side: p.isLong ? Side.sell : Side.buy,
        type: OrderType.market,
        product: Product.intraday,
        quantity: p.quantity.abs(),
        createdAt: nowUtc,
        status: OrderStatus.executed,
        executedAt: nowUtc,
        fillPrice: price,
        note: 'Auto square-off at 3:20 pm',
      );
      acc = _apply(acc.copyWith(orders: [o, ...acc.orders]), o, nowUtc);
      filled.add(o);
    }
    return EngineResult(acc, filled: filled);
  }
}

/// Weekly or all-time trading statistics for the journal.
class JournalStats {
  final int trades;
  final int wins;
  final double netPnl;
  final double avgWin;
  final double avgLoss;
  final ClosedTrade? best;
  final ClosedTrade? worst;

  /// Emotion most often tagged on losing trades.
  final String? costliestEmotion;

  const JournalStats({
    required this.trades,
    required this.wins,
    required this.netPnl,
    required this.avgWin,
    required this.avgLoss,
    this.best,
    this.worst,
    this.costliestEmotion,
  });

  double get winRate => trades == 0 ? 0 : wins / trades * 100;

  /// Average win divided by average loss.
  double? get payoff =>
      avgLoss == 0 || avgWin == 0 ? null : avgWin / avgLoss.abs();

  factory JournalStats.of(Iterable<ClosedTrade> list) {
    final t = list.toList();
    final winners = t.where((x) => x.netPnl > 0).toList();
    final losers = t.where((x) => x.netPnl <= 0).toList();
    double avg(List<ClosedTrade> xs) =>
        xs.isEmpty ? 0 : xs.fold(0.0, (a, x) => a + x.netPnl) / xs.length;
    final counts = <String, int>{};
    for (final x in losers) {
      if (x.emotion != null) counts[x.emotion!] = (counts[x.emotion!] ?? 0) + 1;
    }
    String? top;
    for (final e in counts.entries) {
      if (top == null || e.value > counts[top]!) top = e.key;
    }
    ClosedTrade? pick(bool Function(ClosedTrade, ClosedTrade) better) {
      ClosedTrade? r;
      for (final x in t) {
        if (r == null || better(x, r)) r = x;
      }
      return r;
    }

    return JournalStats(
      trades: t.length,
      wins: winners.length,
      netPnl: t.fold(0.0, (a, x) => a + x.netPnl),
      avgWin: avg(winners),
      avgLoss: avg(losers),
      best: pick((a, b) => a.netPnl > b.netPnl),
      worst: pick((a, b) => a.netPnl < b.netPnl),
      costliestEmotion: top,
    );
  }
}
