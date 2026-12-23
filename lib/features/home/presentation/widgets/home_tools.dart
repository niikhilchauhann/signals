import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '/features/alerts/presentation/alerts_screen.dart';
import '/features/copilot/copilot_screen.dart';
import '/features/learn/presentation/replay_screen.dart';
import '/features/lens/lens_screen.dart';
import '/features/market/presentation/screener_screen.dart';
import '/core/navigation.dart';
import '/features/home/presentation/ipo_screen.dart';
import '/features/market/presentation/search_screen.dart';
import '/features/news/presentation/news_widgets.dart';
import '/features/portfolio/portfolio_providers.dart';

/// The alerts bell with a count of unread triggered alerts.
class AlertsBell extends ConsumerWidget {
  const AlertsBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.type;
    final unread = ref.watch(unreadAlertsProvider);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleIconButton(
          icon: unread > 0
              ? PhosphorIconsDuotone.bellRinging
              : PhosphorIconsDuotone.bell,
          tooltip: unread > 0 ? '$unread new alerts' : 'Alerts',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AlertsScreen()),
          ),
        ),
        if (unread > 0)
          Positioned(
            right: -2,
            top: -2,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.loss,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  '$unread',
                  style: t.caption.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Big tappable search pill, the quickest way to any stock.
class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: Semantics(
        button: true,
        label: 'Search stocks',
        excludeSemantics: true,
        child: PressableScale(
          pressedScale: 0.98,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SearchScreen()),
          ),
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.border),
              boxShadow: p.cardShadow,
            ),
            child: Row(
              children: [
                PhosphorIcon(
                  PhosphorIconsBold.magnifyingGlass,
                  size: 20,
                  color: p.primaryText,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Search stocks, e.g. Reliance, TCS',
                    style: t.dim(t.body),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: p.tint(p.primaryText),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'NSE',
                    style: t.caption.copyWith(
                      color: p.primaryText,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Gradient hero card that invites people to practise, or shows their
/// virtual account once they have.
class PracticeHeroCard extends ConsumerWidget {
  const PracticeHeroCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.type;
    final account = ref.watch(paperAccountProvider);
    final started = account.orders.isNotEmpty;
    final positions = account.positions.length;
    void open() => ref.read(currentTabProvider.notifier).go(AppTab.portfolio);

    const white = Colors.white;
    final dim = Colors.white.withValues(alpha: 0.82);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: Semantics(
        button: true,
        label: started ? 'Open your paper portfolio' : 'Start paper trading',
        excludeSemantics: true,
        child: PressableScale(
          pressedScale: 0.98,
          onTap: open,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.card + 4),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF4C1D95),
                  Color(0xFF6D28D9),
                  Color(0xFF0E7490),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: context.palette.glow(const Color(0xFF6D28D9)),
            ),
            child: Stack(
              children: [
                // Soft decorative circles.
                Positioned(
                  right: -30,
                  top: -40,
                  child: _Bubble(size: 150, alpha: 0.10),
                ),
                Positioned(
                  left: -20,
                  bottom: -50,
                  child: _Bubble(size: 120, alpha: 0.07),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 6, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'PAPER TRADING · NO REAL MONEY',
                                style: t.caption.copyWith(
                                  color: white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              started
                                  ? Fmt.price(account.cash)
                                  : 'Practise with ₹10 lakh',
                              style: t.title.copyWith(
                                color: white,
                                fontSize: 21,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              started
                                  ? 'Virtual cash · $positions open '
                                        '${positions == 1 ? 'position' : 'positions'}'
                                  : 'Buy and sell real NSE stocks at live '
                                        'prices, risk-free.',
                              style: t.bodySmall.copyWith(color: dim),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: white,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    started
                                        ? 'Open portfolio'
                                        : 'Start trading',
                                    style: t.label.copyWith(
                                      color: const Color(0xFF4C1D95),
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const PhosphorIcon(
                                    PhosphorIconsBold.arrowRight,
                                    size: 16,
                                    color: Color(0xFF4C1D95),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const AppLottie(Art.trader, size: 130),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final double size;
  final double alpha;

  const _Bubble({required this.size, required this.alpha});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: alpha),
    ),
  );
}

/// Grid of colorful shortcuts to every tool, two rows of four.
class HomeTools extends ConsumerWidget {
  const HomeTools({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    void go(Widget screen) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    void tab(int i) => ref.read(currentTabProvider.notifier).go(i);
    final tools = <(IconData, String, Color, VoidCallback)>[
      (
        PhosphorIconsDuotone.sparkle,
        'Ask AI',
        p.orange,
        () => go(const CopilotScreen()),
      ),
      (
        PhosphorIconsDuotone.lightning,
        'Signals',
        p.violet,
        () => tab(AppTab.signals),
      ),
      (
        PhosphorIconsDuotone.funnel,
        'Screener',
        p.blue,
        () => go(const ScreenerScreen()),
      ),
      (
        PhosphorIconsDuotone.scan,
        'Chart Lens',
        p.pink,
        () => go(const LensScreen()),
      ),
      (
        PhosphorIconsDuotone.newspaper,
        'News',
        p.red,
        () => go(const NewsScreen()),
      ),
      (
        PhosphorIconsDuotone.rocketLaunch,
        'IPOs',
        p.green,
        () => go(const IpoScreen()),
      ),
      (
        PhosphorIconsDuotone.clockCounterClockwise,
        'Replay',
        p.teal,
        () => go(const ReplayScreen()),
      ),
      (
        PhosphorIconsDuotone.graduationCap,
        'Learn',
        p.indigo,
        () => tab(AppTab.learn),
      ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
        child: GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.92,
          children: [
            for (final (i, (icon, label, color, onTap)) in tools.indexed)
              _Tool(
                icon: icon,
                label: label,
                color: color,
                onTap: onTap,
              ).entrance(context, index: i),
          ],
        ),
      ),
    );
  }
}

class _Tool extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _Tool({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: PressableScale(
        onTap: onTap,
        pressedScale: 0.92,
        child: Column(
          children: [
            IconTile(icon: icon, color: color, size: 50, filled: true),
            const SizedBox(height: 8),
            Text(
              label,
              style: t.caption.copyWith(fontWeight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
