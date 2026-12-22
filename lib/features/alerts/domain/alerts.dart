/// What an alert watches.
enum AlertKind {
  above('Price rises above'),
  below('Price falls below'),
  moveUp('Day gain reaches %'),
  moveDown('Day fall reaches %');

  final String label;
  const AlertKind(this.label);

  bool get isPercent => this == moveUp || this == moveDown;
}

/// A price alert on one stock. Fires once, then stays in the inbox.
class PriceAlert {
  final String id;
  final String symbol;
  final String name;
  final AlertKind kind;

  /// A price for above/below, a percentage for the move kinds.
  final double value;
  final DateTime createdAt;
  final DateTime? triggeredAt;
  final double? triggeredPrice;
  final bool read;

  const PriceAlert({
    required this.id,
    required this.symbol,
    required this.name,
    required this.kind,
    required this.value,
    required this.createdAt,
    this.triggeredAt,
    this.triggeredPrice,
    this.read = false,
  });

  bool get active => triggeredAt == null;

  /// Whether the alert fires at [price], given the day's [changePercent].
  bool hits(double price, double? changePercent) => switch (kind) {
    AlertKind.above => price >= value,
    AlertKind.below => price <= value,
    AlertKind.moveUp => (changePercent ?? 0) >= value,
    AlertKind.moveDown => (changePercent ?? 0) <= -value,
  };

  /// A one-line description, e.g. "Price rises above ₹2,500".
  String describe(String Function(double) price) => switch (kind) {
    AlertKind.above || AlertKind.below => '${kind.label} ${price(value)}',
    _ => '${kind.label.replaceAll(' %', '')} ${value.toStringAsFixed(1)}%',
  };

  PriceAlert trigger(double price, DateTime now) => PriceAlert(
    id: id,
    symbol: symbol,
    name: name,
    kind: kind,
    value: value,
    createdAt: createdAt,
    triggeredAt: now,
    triggeredPrice: price,
  );

  PriceAlert markRead() => PriceAlert(
    id: id,
    symbol: symbol,
    name: name,
    kind: kind,
    value: value,
    createdAt: createdAt,
    triggeredAt: triggeredAt,
    triggeredPrice: triggeredPrice,
    read: true,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'symbol': symbol,
    'name': name,
    'kind': kind.name,
    'value': value,
    'createdAt': createdAt.toIso8601String(),
    'triggeredAt': triggeredAt?.toIso8601String(),
    'triggeredPrice': triggeredPrice,
    'read': read,
  };

  static PriceAlert? fromJson(Map j) {
    try {
      return PriceAlert(
        id: j['id'] as String,
        symbol: j['symbol'] as String,
        name: j['name'] as String? ?? j['symbol'] as String,
        kind: AlertKind.values.byName(j['kind'] as String),
        value: (j['value'] as num).toDouble(),
        createdAt: DateTime.parse(j['createdAt'] as String),
        triggeredAt: DateTime.tryParse(j['triggeredAt'] as String? ?? ''),
        triggeredPrice: (j['triggeredPrice'] as num?)?.toDouble(),
        read: j['read'] as bool? ?? false,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Checks [alerts] for [symbol] at [price]; returns the updated list and
/// the alerts that just fired.
({List<PriceAlert> alerts, List<PriceAlert> fired}) checkAlerts(
  List<PriceAlert> alerts,
  String symbol,
  double price,
  double? changePercent,
  DateTime now,
) {
  final fired = <PriceAlert>[];
  final out = [
    for (final a in alerts)
      if (a.active && a.symbol == symbol && a.hits(price, changePercent))
        () {
          final t = a.trigger(price, now);
          fired.add(t);
          return t;
        }()
      else
        a,
  ];
  return (alerts: out, fired: fired);
}
