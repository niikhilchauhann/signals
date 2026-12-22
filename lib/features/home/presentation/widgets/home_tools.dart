import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '/features/alerts/presentation/alerts_screen.dart';
import '/features/copilot/copilot_screen.dart';
import '/features/learn/presentation/replay_screen.dart';
import '/features/lens/lens_screen.dart';
import '/features/market/presentation/screener_screen.dart';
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
              ? Icons.notifications_active_rounded
              : Icons.notifications_none_rounded,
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

/// A row of shortcuts to the app's tools.
class HomeTools extends StatelessWidget {
  const HomeTools({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    void go(Widget screen) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    final tools = [
      (
        Icons.auto_awesome_rounded,
        'Ask AI',
        p.warn,
        () => go(const CopilotScreen()),
      ),
      (
        Icons.center_focus_strong_rounded,
        'Chart Lens',
        p.primaryText,
        () => go(const LensScreen()),
      ),
      (
        Icons.filter_alt_rounded,
        'Screener',
        p.accent,
        () => go(const ScreenerScreen()),
      ),
      (Icons.history_rounded, 'Replay', p.gain, () => go(const ReplayScreen())),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: Row(
        children: [
          for (final (i, (icon, label, color, onTap)) in tools.indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: _Tool(
                icon: icon,
                label: label,
                color: color,
                onTap: onTap,
              ).entrance(context, index: i + 1),
            ),
          ],
        ],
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
    final p = context.palette;
    final t = context.type;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: PressableScale(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: p.border),
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: p.tint(color),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: t.caption.copyWith(fontWeight: FontWeight.w700),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
