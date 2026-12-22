import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '../../data/models/trade_setup_model.dart';
import '../../providers/home_screen_providers.dart';
import '../all_trades_screen.dart';

/// The three highest-scoring trade setups, with a link to the full list.
class TopTradesSection extends ConsumerWidget {
  const TopTradesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trades = ref.watch(topTradesProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Top trade setups',
            subtitle: 'Highest-scoring technical signals today',
            actionLabel: 'See all',
            onAction: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AllTradesScreen()),
            ),
          ),
          const SizedBox(height: AppSpacing.itemGap),
          trades.when(
            loading: () => const SkeletonList(
              count: 3,
              itemHeight: 150,
              padding: EdgeInsets.zero,
            ),
            error: (error, _) => ErrorStateView(
              error: error,
              compact: true,
              onRetry: () => ref.invalidate(topTradesProvider),
            ),
            data: (data) {
              if (data.isEmpty) {
                return const AppCard(
                  child: EmptyStateView(
                    icon: Icons.hourglass_empty_rounded,
                    title: 'No strong setups today',
                    message:
                        'Nothing passed the filters. Check back after the next session.',
                  ),
                );
              }
              final top = (List<TradeSetup>.of(
                data,
              )..sort((a, b) => b.score.compareTo(a.score))).take(3).toList();
              return Column(
                children: [
                  for (final (i, trade) in top.indexed)
                    Padding(
                      padding: const EdgeInsets.only(
                        bottom: AppSpacing.itemGap,
                      ),
                      child: TradeCard(
                        trade: trade,
                      ).entrance(context, index: i),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// One scored trade setup: score ring, verdict, reasons and levels.
class TradeCard extends StatelessWidget {
  final TradeSetup trade;

  const TradeCard({super.key, required this.trade});

  static (String, SignalKind) verdictOf(TradeVerdict v) => switch (v) {
    TradeVerdict.buy => ('Buy', SignalKind.bullish),
    TradeVerdict.watch => ('Watch', SignalKind.neutral),
    TradeVerdict.avoid => ('Avoid', SignalKind.bearish),
  };

  /// Reward ÷ risk, when entry, target and stop make sense.
  double? get riskReward {
    final e = trade.entry, tg = trade.target, s = trade.stopLoss;
    if (e == null || tg == null || s == null) return null;
    final risk = e - s;
    final reward = tg - e;
    if (risk <= 0 || reward <= 0) return null;
    return reward / risk;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final (label, kind) = verdictOf(trade.verdict);
    final color = switch (kind) {
      SignalKind.bullish => p.gain,
      SignalKind.neutral => p.warn,
      SignalKind.bearish => p.loss,
    };
    final rr = riskReward;

    return AppCard(
      glow: trade.verdict == TradeVerdict.buy ? p.gain : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ScoreRing(score: trade.score, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trade.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${trade.symbol}  ·  ${trade.horizon}'
                      '${trade.source == TradeSource.fallback ? '  ·  snapshot' : ''}',
                      style: t.dim(t.caption),
                    ),
                  ],
                ),
              ),
              SignalBadge(label: label, kind: kind),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.insights_rounded, size: 16, color: p.textDim),
              const SizedBox(width: 8),
              Expanded(child: Text(trade.signals, style: t.dim(t.bodySmall))),
            ],
          ),
          if (trade.entry != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                _Level(label: 'Entry', value: trade.entry, color: p.text),
                _Level(label: 'Target', value: trade.target, color: p.gain),
                _Level(label: 'Stop', value: trade.stopLoss, color: p.loss),
                if (rr != null)
                  _Level(
                    label: 'Reward : risk',
                    text: '${rr.toStringAsFixed(1)} : 1',
                    color: p.primaryText,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Level extends StatelessWidget {
  final String label;
  final double? value;
  final String? text;
  final Color color;

  const _Level({
    required this.label,
    this.value,
    this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.dim(t.caption), maxLines: 1),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              text ?? Fmt.decimal(value),
              style: t.numSmall.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Circular score out of 100 that fills in on first build.
class _ScoreRing extends StatelessWidget {
  final int score;
  final Color color;

  const _ScoreRing({required this.score, required this.color});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: 'Score $score out of 100',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: 48,
        child: TweenAnimationBuilder<double>(
          tween: Tween(
            begin: context.reduceMotion ? score / 100 : 0,
            end: score / 100,
          ),
          duration: Motion.of(context, const Duration(milliseconds: 800)),
          curve: Motion.emphasized,
          builder: (context, v, _) => CustomPaint(
            painter: _RingPainter(v, color, p.surfaceHi),
            child: Center(
              child: Text(
                '$score',
                style: context.type.numSmall.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final Color color;
  final Color track;

  _RingPainter(this.value, this.color, this.track);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 4.5;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, paint..color = track);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * value,
      false,
      paint..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.color != color;
}
