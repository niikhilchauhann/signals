import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/notifications.dart';
import '/core/settings/app_settings.dart';
import '/core/utils/format.dart';
import '/features/alerts/domain/alerts.dart';
import '/features/market/domain/market_models.dart';
import '/features/market/market_providers.dart';
import 'domain/paper_trading.dart';

Object? _plain(Object? v) => jsonDecode(jsonEncode(v));

/// The user's paper-trading account, saved on the device.
class PaperAccountNotifier extends Notifier<PaperAccount> {
  static const _key = 'paperAccount';

  DateTime _now() => ref.read(clockProvider)();

  @override
  PaperAccount build() {
    final saved = ref.read(appSettingsProvider).json(_key);
    return saved is Map
        ? PaperAccount.fromJson(saved, _now())
        : PaperAccount.fresh(_now());
  }

  Future<void> _save(PaperAccount a) async {
    state = a;
    await ref.read(appSettingsProvider).setJson(_key, _plain(a.toJson()));
  }

  /// Places [order] using the latest price; returns an error message or
  /// null when the order was accepted.
  Future<String?> place(PaperOrder order) async {
    final quote = await ref.read(marketDataSourceProvider).quote(order.symbol);
    final r = PaperEngine.place(state, order, quote.price ?? 0, _now());
    await _save(r.account);
    return r.error;
  }

  Future<void> cancel(String orderId) =>
      _save(PaperEngine.cancel(state, orderId));

  /// Runs fills for [symbol] at [price]; returns orders that filled.
  Future<List<PaperOrder>> onPrice(String symbol, double price) async {
    final r = PaperEngine.onPrice(state, symbol, price, _now());
    if (r.filled.isNotEmpty || !identical(r.account, state)) {
      await _save(r.account);
    }
    return r.filled;
  }

  Future<List<PaperOrder>> squareOff(Map<String, double> prices) async {
    final r = PaperEngine.squareOff(state, _now().toUtc(), (s) => prices[s]);
    if (r.filled.isNotEmpty || r.account.orders != state.orders) {
      await _save(r.account);
    }
    return r.filled;
  }

  Future<void> journal(
    String tradeId, {
    String? reason,
    String? emotion,
    String? note,
  }) => _save(
    state.copyWith(
      trades: [
        for (final t in state.trades)
          t.id == tradeId
              ? t.withJournal(reason: reason, emotion: emotion, note: note)
              : t,
      ],
    ),
  );

  /// Starts again with ₹10 lakh.
  Future<void> reset() => _save(PaperAccount.fresh(_now()));
}

final paperAccountProvider =
    NotifierProvider<PaperAccountNotifier, PaperAccount>(
      PaperAccountNotifier.new,
    );

/// Price alerts and the alert inbox, saved on the device.
class AlertsNotifier extends Notifier<List<PriceAlert>> {
  static const _key = 'alerts';

  @override
  List<PriceAlert> build() {
    final saved = ref.read(appSettingsProvider).json(_key);
    return [
      if (saved is List)
        for (final m in saved.whereType<Map>()) ?PriceAlert.fromJson(m),
    ];
  }

  Future<void> _save(List<PriceAlert> list) async {
    state = list;
    await ref
        .read(appSettingsProvider)
        .setJson(_key, _plain([for (final a in list) a.toJson()]));
  }

  Future<void> add(PriceAlert a) => _save([a, ...state]);

  Future<void> remove(String id) => _save([
    for (final a in state)
      if (a.id != id) a,
  ]);

  Future<void> markAllRead() =>
      _save([for (final a in state) a.active || a.read ? a : a.markRead()]);

  Future<List<PriceAlert>> check(Quote q) async {
    final price = q.price;
    if (price == null) return const [];
    final r = checkAlerts(
      state,
      q.symbol,
      price,
      q.changePercent,
      ref.read(clockProvider)(),
    );
    if (r.fired.isNotEmpty) await _save(r.alerts);
    return r.fired;
  }
}

final alertsProvider = NotifierProvider<AlertsNotifier, List<PriceAlert>>(
  AlertsNotifier.new,
);

/// Unread fired alerts, for the bell badge.
final unreadAlertsProvider = Provider<int>(
  (ref) => ref.watch(alertsProvider).where((a) => !a.active && !a.read).length,
);

/// Something the monitor wants to tell the user while the app is open.
class MonitorEvent {
  final String title;
  final String body;
  const MonitorEvent(this.title, this.body);
}

/// Latest monitor message; screens show it as a snackbar.
final monitorEventProvider =
    NotifierProvider<MonitorEventNotifier, MonitorEvent?>(
      MonitorEventNotifier.new,
    );

class MonitorEventNotifier extends Notifier<MonitorEvent?> {
  @override
  MonitorEvent? build() => null;
  void emit(MonitorEvent e) => state = e;
}

/// Watches prices for open orders, positions and alerts while the app is
/// running: fills paper orders, fires alerts and squares off intraday
/// positions. Polls every 30 seconds in market hours, once otherwise.
final marketMonitorProvider = Provider<MarketMonitor>((ref) {
  final m = MarketMonitor(ref);
  ref.onDispose(m.dispose);
  m.start();
  return m;
});

class MarketMonitor {
  final Ref ref;
  Timer? _timer;
  bool _busy = false;

  MarketMonitor(this.ref);

  void start() {
    // A short delay keeps the first check out of the app's startup work.
    _timer = Timer(const Duration(seconds: 5), _tick);
  }

  void dispose() => _timer?.cancel();

  Future<void> _tick() async {
    await runOnce();
    final open = marketOpenNow(ref);
    _timer = Timer(Duration(seconds: open ? 30 : 300), _tick);
  }

  /// One pass over every watched symbol. Public for tests and pull-to-refresh.
  Future<void> runOnce() async {
    if (_busy) return;
    _busy = true;
    try {
      final account = ref.read(paperAccountProvider);
      final alerts = ref.read(alertsProvider);
      final symbols = {
        for (final o in account.openOrders) o.symbol,
        for (final p in account.positions.values) p.symbol,
        for (final a in alerts)
          if (a.active) a.symbol,
      };
      final prices = <String, double>{};
      final source = ref.read(marketDataSourceProvider);
      for (final s in symbols) {
        try {
          final q = await source.quote(s);
          if (q.price == null) continue;
          prices[s] = q.price!;
          final filled = await ref
              .read(paperAccountProvider.notifier)
              .onPrice(s, q.price!);
          for (final o in filled) {
            _tell(
              'Order filled: ${o.side == Side.buy ? 'Bought' : 'Sold'} '
                  '${o.quantity} ${displayTicker(o.symbol)}',
              '${o.type.label} order filled at ${Fmt.price(o.fillPrice)} '
                  '(paper trade).',
            );
          }
          for (final a in await ref.read(alertsProvider.notifier).check(q)) {
            _tell(
              '${displayTicker(a.symbol)} alert',
              '${a.describe(Fmt.price)}: now ${Fmt.price(q.price)}.',
            );
          }
        } catch (e) {
          debugPrint('Monitor $s: $e');
        }
      }
      for (final o
          in await ref.read(paperAccountProvider.notifier).squareOff(prices)) {
        _tell(
          'Intraday square-off',
          '${displayTicker(o.symbol)} closed at ${Fmt.price(o.fillPrice)}.',
        );
      }
    } finally {
      _busy = false;
    }
  }

  void _tell(String title, String body) {
    ref.read(monitorEventProvider.notifier).emit(MonitorEvent(title, body));
    ref.read(notificationsProvider).show(title, body);
  }
}
