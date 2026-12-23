import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '../../data/models/market_overview.dart';
import '../../providers/home_screen_providers.dart';

/// Nifty 50 hero card: level, change, intraday sparkline, bias gauge and
/// key levels.
class MarketOverviewCard extends ConsumerWidget {
  const MarketOverviewCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final market = ref.watch(marketOverviewProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: market.when(
        loading: () =>
            const SkeletonBox(height: 330, radius: AppRadius.cardLarge),
        error: (e, _) => ErrorStateView(
          error: e,
          compact: true,
          onRetry: () => ref.invalidate(marketOverviewProvider),
        ),
        data: (m) => m.bias == 'Market Closed' ? _ClosedCard(m) : _PulseCard(m),
      ),
    );
  }
}

class _PulseCard extends StatelessWidget {
  final MarketOverview m;

  const _PulseCard(this.m);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final biasColor = switch (m.bias) {
      'Bullish' => p.gain,
      'Bearish' => p.loss,
      _ => p.warn,
    };

    return AppCard(
      gradientBorder: true,
      glow: biasColor,
      radius: AppRadius.cardLarge,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _LiveDot(color: biasColor),
                        const SizedBox(width: 8),
                        Text('NIFTY 50', style: t.dim(t.label)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    PriceText(m.last, currency: false, style: t.numLarge),
                    const SizedBox(height: 6),
                    ChangePill(m.changePercent),
                  ],
                ),
              ),
              MarketGauge(
                value: m.momentum,
                label: m.bias,
                color: biasColor,
                size: 128,
              ),
            ],
          ),
          if (m.closes.length > 2) ...[
            const SizedBox(height: 14),
            Sparkline(m.closes, height: 56, color: biasColor),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'Intraday high',
                  value: Fmt.whole(m.intradayHigh),
                  icon: PhosphorIconsBold.arrowUp,
                  color: p.gain,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  label: 'Intraday low',
                  value: Fmt.whole(m.intradayLow),
                  icon: PhosphorIconsBold.arrowDown,
                  color: p.loss,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'Upper level',
                  value: Fmt.whole(m.buyAbove),
                  icon: PhosphorIconsDuotone.trendUp,
                  color: p.gain,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  label: 'Lower level',
                  value: Fmt.whole(m.sellBelow),
                  icon: PhosphorIconsDuotone.trendDown,
                  color: p.loss,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.tint(biasColor),
              borderRadius: BorderRadius.circular(AppRadius.chip),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PhosphorIcon(
                  PhosphorIconsDuotone.lightbulb,
                  size: 18,
                  color: biasColor,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(m.note, style: t.bodySmall)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClosedCard extends StatelessWidget {
  final MarketOverview m;

  const _ClosedCard(this.m);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return AppCard(
      child: Row(
        children: [
          IconTile(icon: PhosphorIconsDuotone.moon, color: p.accent, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Market closed', style: t.titleSmall),
                const SizedBox(height: 4),
                Text(
                  'NSE trades 9:15 am to 3:30 pm IST on weekdays. Levels will '
                  'appear once trading starts.',
                  style: t.dim(t.bodySmall),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Pulsing status dot.
class _LiveDot extends StatefulWidget {
  final Color color;

  const _LiveDot({required this.color});

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 14,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 6 + 8 * _c.value,
              height: 6 + 8 * _c.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(alpha: 0.4 * (1 - _c.value)),
              ),
            ),
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
