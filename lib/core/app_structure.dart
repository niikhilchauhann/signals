import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/discover/discover_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/portfolio/portfolio_providers.dart';
import '../features/portfolio/presentation/portfolio_screen.dart';
import '../features/market/presentation/signals_hub_screen.dart';
import '../features/watchlist/watchlist_screen.dart';
import 'navigation.dart';
import 'ui/ui.dart';

class _Tab {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const _Tab(this.label, this.icon, this.activeIcon);
}

const _tabs = [
  _Tab('Home', PhosphorIconsRegular.house, PhosphorIconsFill.house),
  _Tab(
    'Learn',
    PhosphorIconsRegular.graduationCap,
    PhosphorIconsFill.graduationCap,
  ),
  _Tab(
    'Signals',
    PhosphorIconsFill.lightning,
    PhosphorIconsFill.lightning,
  ), // centre button
  _Tab('Portfolio', PhosphorIconsRegular.wallet, PhosphorIconsFill.wallet),
  _Tab(
    'Watchlist',
    PhosphorIconsRegular.bookmarkSimple,
    PhosphorIconsFill.bookmarkSimple,
  ),
];

class AppStructure extends ConsumerStatefulWidget {
  const AppStructure({super.key});

  @override
  ConsumerState<AppStructure> createState() => _AppStructureState();
}

class _AppStructureState extends ConsumerState<AppStructure> {
  /// Tabs are built the first time they are opened (so their network calls
  /// don't all fire at launch), then kept alive by the IndexedStack.
  final Set<int> _visited = {0};

  static Widget _buildTab(int index) => switch (index) {
    0 => const HomeScreen(),
    1 => const DiscoverScreen(),
    3 => const PortfolioScreen(),
    4 => const WatchlistScreen(),
    _ => const SignalsHubScreen(),
  };

  void _onTap(int index) {
    if (index == ref.read(currentTabProvider)) return;
    index == AppTab.signals ? Haptics.heavy() : Haptics.tap();
    ref.read(currentTabProvider.notifier).go(index);
  }

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(currentTabProvider);
    // Fills paper orders, fires price alerts and squares off intraday
    // positions while the app runs.
    ref.watch(marketMonitorProvider);
    ref.listen(monitorEventProvider, (_, e) {
      if (e == null || !mounted) return;
      Haptics.success();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${e.title}\n${e.body}')));
    });
    _visited.add(index);
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: index,
        children: [
          for (var i = 0; i < _tabs.length; i++)
            _TabFade(
              active: i == index,
              child: _visited.contains(i)
                  ? _buildTab(i)
                  : const SizedBox.shrink(),
            ),
        ],
      ),
      bottomNavigationBar: _NavBar(index: index, onTap: _onTap),
    );
  }
}

/// Fades a tab in each time it becomes active, keeping its state.
class _TabFade extends StatefulWidget {
  final bool active;
  final Widget child;

  const _TabFade({required this.active, required this.child});

  @override
  State<_TabFade> createState() => _TabFadeState();
}

class _TabFadeState extends State<_TabFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Motion.medium,
    value: 1,
  );

  @override
  void didUpdateWidget(_TabFade old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active && !context.reduceMotion) {
      _c.forward(from: 0.35);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: CurvedAnimation(parent: _c, curve: Curves.easeOut),
    child: widget.child,
  );
}

class _NavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;

  const _NavBar({required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, bottom > 0 ? bottom : 12),
      child: SizedBox(
        height: 76,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Container(
              height: 66,
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: p.border),
                boxShadow: p.cardShadow,
              ),
              child: Row(
                children: [
                  for (var i = 0; i < _tabs.length; i++)
                    Expanded(
                      child: i == 2
                          ? const SizedBox.shrink()
                          : _NavItem(
                              tab: _tabs[i],
                              selected: i == index,
                              onTap: () => onTap(i),
                            ),
                    ),
                ],
              ),
            ),
            Positioned(top: 0, child: _CentreButton(onTap: () => onTap(2))),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final _Tab tab;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final color = selected ? p.primaryText : p.textDim;
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      excludeSemantics: true,
      child: PressableScale(
        onTap: onTap,
        pressedScale: 0.9,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: Motion.of(context, Motion.medium),
              curve: Motion.emphasized,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: selected ? p.tint(p.primaryText) : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: AnimatedScale(
                scale: selected ? 1.12 : 1,
                duration: Motion.of(context, Motion.slow),
                curve: Motion.spring,
                child: PhosphorIcon(
                  selected ? tab.activeIcon : tab.icon,
                  color: color,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: Motion.of(context, Motion.medium),
              style: t.caption.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
              child: Text(tab.label),
            ),
          ],
        ),
      ),
    );
  }
}

class _CentreButton extends StatelessWidget {
  final VoidCallback onTap;

  const _CentreButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: 'Signals',
      excludeSemantics: true,
      child: PressableScale(
        onTap: onTap,
        pressedScale: 0.9,
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            gradient: p.brandGradient,
            shape: BoxShape.circle,
            border: Border.all(color: p.bg, width: 4),
            boxShadow: p.glow(p.primary, strength: 1.4),
          ),
          child: const PhosphorIcon(
            PhosphorIconsFill.lightning,
            color: Colors.white,
            size: 28,
          ),
        ).glowPulse(context),
      ),
    );
  }
}
