import 'package:flutter_test/flutter_test.dart';
import 'package:signals/features/alerts/domain/alerts.dart';
import 'package:signals/features/portfolio/domain/paper_trading.dart';

void main() {
  // 10:00 IST on a weekday is 04:30 UTC.
  final t0 = DateTime.utc(2026, 3, 2, 4, 30);
  var n = 0;

  PaperOrder order(
    Side side,
    int qty, {
    OrderType type = OrderType.market,
    Product product = Product.delivery,
    double? limit,
    double? trigger,
    String symbol = 'TCS.NS',
  }) => PaperOrder(
    id: 'o${n++}',
    symbol: symbol,
    name: symbol,
    side: side,
    type: type,
    product: product,
    quantity: qty,
    limitPrice: limit,
    triggerPrice: trigger,
    createdAt: t0,
  );

  PaperAccount fresh() => PaperAccount.fresh(t0);

  group('Charges', () {
    test('delivery buy has STT and stamp duty but no brokerage', () {
      final c = Charges.estimate(
        side: Side.buy,
        product: Product.delivery,
        value: 100000,
      );
      // STT 100 + exchange ~2.97 + SEBI 0.1 + GST ~0.55 + stamp 15.
      expect(c, closeTo(118.6, 0.2));
    });

    test('intraday brokerage is capped at ₹20', () {
      final small = Charges.estimate(
        side: Side.buy,
        product: Product.intraday,
        value: 10000,
      );
      final big = Charges.estimate(
        side: Side.sell,
        product: Product.intraday,
        value: 1000000,
      );
      expect(small, lessThan(5));
      // ₹20 brokerage + STT 250 + exchange 29.7 + SEBI 1 + GST ~9.1.
      expect(big, closeTo(309.8, 0.5));
    });
  });

  group('PaperEngine', () {
    test('market buy fills at once and debits cash plus charges', () {
      final r = PaperEngine.place(fresh(), order(Side.buy, 10), 3000, t0);
      expect(r.error, isNull);
      expect(r.filled.single.fillPrice, 3000);
      final p = r.account.positions.values.single;
      expect(p.quantity, 10);
      expect(p.avgPrice, 3000);
      final charges = Charges.estimate(
        side: Side.buy,
        product: Product.delivery,
        value: 30000,
      );
      expect(r.account.cash, closeTo(1000000 - 30000 - charges, 1e-6));
    });

    test('selling closes the position and books net P&L', () {
      var a = PaperEngine.place(fresh(), order(Side.buy, 10), 100, t0).account;
      a = PaperEngine.place(a, order(Side.sell, 4), 110, t0).account;
      expect(a.positions.values.single.quantity, 6);
      final trade = a.trades.single;
      expect(trade.quantity, 4);
      expect(trade.grossPnl, 40);
      expect(trade.netPnl, lessThan(40));
      expect(trade.charges, greaterThan(0));
      a = PaperEngine.place(a, order(Side.sell, 6), 90, t0).account;
      expect(a.positions, isEmpty);
      expect(a.trades.first.grossPnl, -60);
      // Cash equals start plus gross P&L minus every charge paid.
      final allCharges = a.trades.fold(0.0, (s, t) => s + t.charges);
      expect(a.cash, closeTo(1000000 - 20 - allCharges, 1e-6));
      expect(a.equity({}), closeTo(a.cash, 1e-6));
    });

    test('averages the price when adding to a position', () {
      var a = PaperEngine.place(fresh(), order(Side.buy, 10), 100, t0).account;
      a = PaperEngine.place(a, order(Side.buy, 10), 120, t0).account;
      expect(a.positions.values.single.avgPrice, 110);
    });

    test('rejects delivery short selling and overselling', () {
      final r = PaperEngine.place(fresh(), order(Side.sell, 1), 100, t0);
      expect(r.error, contains('Short selling'));
      expect(r.account.orders.single.status, OrderStatus.rejected);
      var a = PaperEngine.place(fresh(), order(Side.buy, 2), 100, t0).account;
      final over = PaperEngine.place(a, order(Side.sell, 3), 100, t0);
      expect(over.error, contains('only 2'));
    });

    test('rejects orders the cash cannot pay for, including charges', () {
      final r = PaperEngine.place(fresh(), order(Side.buy, 1000), 1000, t0);
      expect(r.error, startsWith('Not enough funds'));
      expect(r.account.cash, PaperAccount.startingCash);
    });

    test('intraday uses 20% margin and allows shorts', () {
      final r = PaperEngine.place(
        fresh(),
        order(Side.sell, 100, product: Product.intraday),
        1000,
        t0,
      );
      expect(r.error, isNull);
      final p = r.account.positions.values.single;
      expect(p.quantity, -100);
      expect(PaperAccount.blocked(p), 20000);
      expect(p.unrealized(990), 1000);
      final closed = PaperEngine.place(
        r.account,
        order(Side.buy, 100, product: Product.intraday),
        990,
        t0,
      ).account;
      expect(closed.trades.single.long, isFalse);
      expect(closed.trades.single.grossPnl, 1000);
    });

    test('limit orders wait for their price and fill at the better price', () {
      var r = PaperEngine.place(
        fresh(),
        order(Side.buy, 5, type: OrderType.limit, limit: 95),
        100,
        t0,
      );
      expect(r.filled, isEmpty);
      expect(r.account.openOrders, hasLength(1));
      r = PaperEngine.onPrice(r.account, 'TCS.NS', 97, t0);
      expect(r.filled, isEmpty);
      r = PaperEngine.onPrice(r.account, 'TCS.NS', 94, t0);
      expect(r.filled.single.fillPrice, 94);
      expect(r.account.openOrders, isEmpty);
    });

    test('stop-loss sell triggers when price falls to the trigger', () {
      var a = PaperEngine.place(fresh(), order(Side.buy, 10), 100, t0).account;
      var r = PaperEngine.place(
        a,
        order(Side.sell, 10, type: OrderType.stopLoss, trigger: 95),
        100,
        t0,
      );
      expect(r.filled, isEmpty);
      r = PaperEngine.onPrice(r.account, 'TCS.NS', 96, t0);
      expect(r.filled, isEmpty);
      r = PaperEngine.onPrice(r.account, 'TCS.NS', 93, t0);
      expect(r.filled.single.fillPrice, 93);
      expect(r.account.positions, isEmpty);
      a = r.account;
      expect(a.trades.single.grossPnl, -70);
    });

    test('cancel marks an open order cancelled', () {
      final r = PaperEngine.place(
        fresh(),
        order(Side.buy, 1, type: OrderType.limit, limit: 50),
        100,
        t0,
      );
      final a = PaperEngine.cancel(r.account, r.account.orders.first.id);
      expect(a.orders.first.status, OrderStatus.cancelled);
      expect(a.openOrders, isEmpty);
    });

    test('squares off intraday positions after 3:20 pm IST', () {
      final a = PaperEngine.place(
        fresh(),
        order(Side.buy, 10, product: Product.intraday),
        100,
        t0,
      ).account;
      // 15:00 IST: still open.
      final before = PaperEngine.squareOff(
        a,
        DateTime.utc(2026, 3, 2, 9, 30),
        (_) => 105,
      );
      expect(before.filled, isEmpty);
      // 15:21 IST: closed at the last price.
      final after = PaperEngine.squareOff(
        a,
        DateTime.utc(2026, 3, 2, 9, 51),
        (_) => 105,
      );
      expect(after.filled.single.note, contains('square-off'));
      expect(after.account.positions, isEmpty);
      expect(after.account.trades.single.grossPnl, 50);
    });

    test('next-day square-off also catches positions left open overnight', () {
      final a = PaperEngine.place(
        fresh(),
        order(Side.buy, 10, product: Product.intraday),
        100,
        t0,
      ).account;
      final r = PaperEngine.squareOff(
        a,
        DateTime.utc(2026, 3, 3, 4, 0),
        (_) => null,
      );
      expect(r.account.positions, isEmpty);
      expect(r.account.trades.single.exit, 100, reason: 'avg when no price');
    });

    test('delivery positions are never squared off', () {
      final a = PaperEngine.place(fresh(), order(Side.buy, 1), 100, t0).account;
      final r = PaperEngine.squareOff(
        a,
        DateTime.utc(2026, 3, 9, 12),
        (_) => 100,
      );
      expect(r.account.positions, hasLength(1));
    });

    test('account survives a JSON round trip; junk gives a fresh account', () {
      var a = PaperEngine.place(fresh(), order(Side.buy, 10), 100, t0).account;
      a = PaperEngine.place(a, order(Side.sell, 5), 110, t0).account;
      final back = PaperAccount.fromJson(a.toJson(), t0);
      expect(back.toJson(), a.toJson());
      final junk = PaperAccount.fromJson({'cash': 'x'}, t0);
      expect(junk.cash, PaperAccount.startingCash);
    });
  });

  group('JournalStats', () {
    ClosedTrade t(double pnl, {String? emotion}) => ClosedTrade(
      id: 't${n++}',
      symbol: 'X',
      name: 'X',
      product: Product.delivery,
      long: true,
      quantity: 1,
      entry: 100,
      exit: 100 + pnl,
      openedAt: t0,
      closedAt: t0,
      emotion: emotion,
    );

    test('win rate, payoff and costliest emotion', () {
      final s = JournalStats.of([
        t(30),
        t(10),
        t(-10, emotion: 'FOMO'),
        t(-20, emotion: 'FOMO'),
        t(-5, emotion: 'Calm'),
      ]);
      expect(s.trades, 5);
      expect(s.winRate, 40);
      expect(s.netPnl, 5);
      expect(s.payoff, closeTo(20 / (35 / 3), 1e-9));
      expect(s.costliestEmotion, 'FOMO');
      expect(s.best!.netPnl, 30);
      expect(s.worst!.netPnl, -20);
    });

    test('no payoff without both wins and losses', () {
      expect(JournalStats.of([t(-5)]).payoff, isNull);
      expect(JournalStats.of([t(5)]).payoff, isNull);
      expect(JournalStats.of([]).winRate, 0);
    });
  });

  group('Alerts', () {
    PriceAlert alert(AlertKind kind, double value) => PriceAlert(
      id: 'a${n++}',
      symbol: 'INFY.NS',
      name: 'Infosys',
      kind: kind,
      value: value,
      createdAt: t0,
    );

    test('each kind fires on the right side', () {
      expect(alert(AlertKind.above, 100).hits(100, 0), isTrue);
      expect(alert(AlertKind.above, 100).hits(99.9, 0), isFalse);
      expect(alert(AlertKind.below, 100).hits(99, 0), isTrue);
      expect(alert(AlertKind.moveUp, 2).hits(0, 2.1), isTrue);
      expect(alert(AlertKind.moveUp, 2).hits(0, 1.9), isFalse);
      expect(alert(AlertKind.moveDown, 2).hits(0, -2.5), isTrue);
      expect(alert(AlertKind.moveDown, 2).hits(0, 2.5), isFalse);
    });

    test('checkAlerts fires once and only for the matching symbol', () {
      final list = [alert(AlertKind.above, 100), alert(AlertKind.below, 50)];
      final r = checkAlerts(list, 'INFY.NS', 120, 1, t0);
      expect(r.fired, hasLength(1));
      expect(r.alerts.first.active, isFalse);
      expect(r.alerts.first.triggeredPrice, 120);
      final again = checkAlerts(r.alerts, 'INFY.NS', 130, 1, t0);
      expect(again.fired, isEmpty);
      final other = checkAlerts(list, 'TCS.NS', 120, 1, t0);
      expect(other.fired, isEmpty);
    });

    test('round trip and bad data', () {
      final a = alert(AlertKind.moveDown, 3).trigger(90, t0).markRead();
      final back = PriceAlert.fromJson(a.toJson())!;
      expect(back.toJson(), a.toJson());
      expect(PriceAlert.fromJson({'id': 1}), isNull);
    });

    test('describe reads naturally', () {
      String rs(double v) => '₹${v.toStringAsFixed(0)}';
      expect(
        alert(AlertKind.above, 2500).describe(rs),
        'Price rises above ₹2500',
      );
      expect(
        alert(AlertKind.moveDown, 3).describe(rs),
        'Day fall reaches 3.0%',
      );
    });
  });
}
