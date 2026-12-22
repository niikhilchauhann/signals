import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bottom navigation tabs.
abstract final class AppTab {
  static const home = 0;
  static const learn = 1;
  static const signals = 2;
  static const portfolio = 3;
  static const watchlist = 4;
}

class TabNotifier extends Notifier<int> {
  @override
  int build() => AppTab.home;

  void go(int tab) => state = tab;
}

/// The selected bottom tab. Any screen can switch tabs with
/// `ref.read(currentTabProvider.notifier).go(AppTab.signals)`.
final currentTabProvider = NotifierProvider<TabNotifier, int>(TabNotifier.new);
