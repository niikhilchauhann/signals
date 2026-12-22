import 'package:hive_flutter/hive_flutter.dart';

/// Named watchlists stored in Hive.
///
/// Layout: `lists` holds `{name: [ticker, …]}` and `order` the list names.
/// The original single list (key `symbols`) is migrated into "My watchlist"
/// the first time this runs.
class WatchlistRepository {
  static const boxName = 'watchlist_box';
  static const defaultList = 'My watchlist';
  static const _legacyKey = 'symbols';
  static const _listsKey = 'lists';
  static const _orderKey = 'order';
  static const _activeKey = 'active';

  final Box<List> _box;

  WatchlistRepository([Box<List>? box])
    : _box = box ?? Hive.box<List>(boxName) {
    _migrate();
  }

  void _migrate() {
    if (_box.get(_orderKey) != null) return;
    final legacy = List<String>.from(_box.get(_legacyKey) ?? const []);
    _box.put(_orderKey, [defaultList]);
    _box.put(_listsKey, [
      {'name': defaultList, 'symbols': legacy},
    ]);
    _box.put(_activeKey, [defaultList]);
  }

  List<String> names() =>
      List<String>.from(_box.get(_orderKey) ?? const [defaultList]);

  Map<String, List<String>> lists() => {
    for (final m in (_box.get(_listsKey) ?? const []).cast<Map>())
      m['name'] as String: List<String>.from(m['symbols'] as List),
  };

  String active() {
    final a = (_box.get(_activeKey) ?? const []).cast<String>();
    final n = names();
    return a.isNotEmpty && n.contains(a.first) ? a.first : n.first;
  }

  Future<void> save(
    List<String> order,
    Map<String, List<String>> lists,
    String active,
  ) async {
    await _box.put(_orderKey, order);
    await _box.put(_listsKey, [
      for (final name in order)
        {'name': name, 'symbols': lists[name] ?? const <String>[]},
    ]);
    await _box.put(_activeKey, [active]);
  }
}
