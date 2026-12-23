import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import 'discover_repository.dart';

enum _Kind { chart, candle }

/// Library of chart and candlestick patterns, each drawn out with a detail
/// sheet of tips and common mistakes.
class LearnChartsScreen extends ConsumerStatefulWidget {
  const LearnChartsScreen({super.key});

  @override
  ConsumerState<LearnChartsScreen> createState() => _LearnChartsScreenState();
}

class _LearnChartsScreenState extends ConsumerState<LearnChartsScreen> {
  _Kind _kind = _Kind.chart;
  TrendDirection? _direction;

  @override
  Widget build(BuildContext context) {
    final all = _kind == _Kind.chart
        ? ref.watch(chartPatternsProvider)
        : ref.watch(candlestickPatternsProvider);
    final patterns = _direction == null
        ? all
        : all.where((p) => p.direction == _direction).toList();

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              const PageHeader(
                title: 'Pattern library',
                subtitle: 'Tap a pattern to learn how to trade it',
              ),
              AppChipBar<_Kind>(
                selected: _kind,
                onSelected: (k) => setState(() => _kind = k),
                options: const [
                  ChipOption(
                    _Kind.chart,
                    'Chart patterns',
                    icon: PhosphorIconsDuotone.chartLineUp,
                  ),
                  ChipOption(
                    _Kind.candle,
                    'Candlesticks',
                    icon: PhosphorIconsDuotone.chartBar,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              AppChipBar<TrendDirection?>(
                selected: _direction,
                onSelected: (d) => setState(() => _direction = d),
                options: const [
                  ChipOption(null, 'All'),
                  ChipOption(TrendDirection.bullish, 'Bullish'),
                  ChipOption(TrendDirection.bearish, 'Bearish'),
                  ChipOption(TrendDirection.neutral, 'Neutral'),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: GridView.builder(
                  key: ValueKey('$_kind-$_direction'),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    8,
                    AppSpacing.screenPadding,
                    32,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 196,
                  ),
                  itemCount: patterns.length,
                  itemBuilder: (context, i) => _PatternCard(
                    pattern: patterns[i],
                    onTap: () => _showDetail(context, patterns[i]),
                  ).entrance(context, index: i),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDetail(BuildContext context, PatternModel pattern) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.92,
        minChildSize: 0.4,
        builder: (context, scroll) =>
            _PatternDetail(pattern: pattern, scroll: scroll),
      ),
    );
  }
}

Color directionColor(BuildContext context, TrendDirection d) {
  final p = context.palette;
  return switch (d) {
    TrendDirection.bullish => p.gain,
    TrendDirection.bearish => p.loss,
    TrendDirection.neutral => p.warn,
  };
}

SignalKind _kindOf(TrendDirection d) => switch (d) {
  TrendDirection.bullish => SignalKind.bullish,
  TrendDirection.bearish => SignalKind.bearish,
  TrendDirection.neutral => SignalKind.neutral,
};

/// A pattern drawn as a line or as candles. Lines are colored by direction
/// unless [lineColor] is given (the pattern game hides the direction).
class PatternVisual extends StatelessWidget {
  final PatternModel pattern;
  final Color? lineColor;

  const PatternVisual({super.key, required this.pattern, this.lineColor});

  @override
  Widget build(BuildContext context) {
    final color = lineColor ?? directionColor(context, pattern.direction);
    if (pattern.chartPoints != null) {
      return PatternLineVisual(points: pattern.chartPoints!, color: color);
    }
    if (pattern.candleData != null) {
      return CandlesVisual(candles: pattern.candleData!);
    }
    return const SizedBox.shrink();
  }
}

class _PatternCard extends StatelessWidget {
  final PatternModel pattern;
  final VoidCallback onTap;

  const _PatternCard({required this.pattern, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.surfaceHi,
                borderRadius: BorderRadius.circular(AppRadius.chip),
              ),
              child: PatternVisual(pattern: pattern),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            pattern.title,
            style: t.titleSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  pattern.description,
                  style: t.dim(t.caption),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (pattern.successProbability != null)
                Text(
                  '${pattern.successProbability}%',
                  style: t.numSmall.copyWith(
                    color: directionColor(context, pattern.direction),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PatternDetail extends StatelessWidget {
  final PatternModel pattern;
  final ScrollController scroll;

  const _PatternDetail({required this.pattern, required this.scroll});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final color = directionColor(context, pattern.direction);
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        Row(
          children: [
            Expanded(child: Text(pattern.title, style: t.headline)),
            SignalBadge(
              label: pattern.direction.name,
              kind: _kindOf(pattern.direction),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(pattern.description, style: t.dim(t.body)),
        const SizedBox(height: 16),
        Container(
          height: 150,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: p.surfaceHi,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: PatternVisual(pattern: pattern),
        ),
        if (pattern.successProbability != null) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Text('Typical reliability', style: t.label),
              const Spacer(),
              Text(
                '${pattern.successProbability}%',
                style: t.num.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: pattern.successProbability! / 100),
              duration: Motion.of(context, const Duration(milliseconds: 700)),
              curve: Motion.emphasized,
              builder: (_, v, _) =>
                  LinearProgressIndicator(value: v, minHeight: 8, color: color),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Rough historical estimate. Always wait for confirmation.',
            style: t.dim(t.caption),
          ),
        ],
        if (pattern.detailedDescription != null) ...[
          const SizedBox(height: 20),
          IconTitle(
            PhosphorIconsDuotone.lightbulb,
            'How it works',
            accent: Accent.amber,
          ),
          const SizedBox(height: 8),
          Text(
            pattern.detailedDescription!,
            style: t.body.copyWith(height: 1.7),
          ),
        ],
        if (pattern.tradingTips?.isNotEmpty ?? false) ...[
          const SizedBox(height: 20),
          IconTitle(
            PhosphorIconsDuotone.checkCircle,
            'Trading tips',
            accent: Accent.green,
          ),
          const SizedBox(height: 8),
          for (final tip in pattern.tradingTips!)
            _Bullet(
              text: tip,
              icon: PhosphorIconsDuotone.checkCircle,
              color: p.gain,
            ),
        ],
        if (pattern.commonMistakes?.isNotEmpty ?? false) ...[
          const SizedBox(height: 20),
          IconTitle(
            PhosphorIconsDuotone.warning,
            'Common mistakes',
            accent: Accent.red,
          ),
          const SizedBox(height: 8),
          for (final m in pattern.commonMistakes!)
            _Bullet(text: m, icon: PhosphorIconsDuotone.xCircle, color: p.loss),
        ],
      ],
    );
  }
}

class _Bullet extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;

  const _Bullet({required this.text, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PhosphorIcon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: context.type.body)),
      ],
    ),
  );
}

/// A pattern drawn as a line from normalised points (0..1, y = 0 at the top),
/// animated
/// from left to right.
class PatternLineVisual extends StatelessWidget {
  final List<Offset> points;
  final Color color;

  const PatternLineVisual({
    super.key,
    required this.points,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: context.reduceMotion ? 1 : 0, end: 1),
        duration: Motion.of(context, const Duration(milliseconds: 800)),
        curve: Motion.emphasized,
        builder: (_, progress, _) => CustomPaint(
          size: Size.infinite,
          painter: _LinePainter(points, color, progress),
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<Offset> points;
  final Color color;
  final double progress;

  _LinePainter(this.points, this.color, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    // Pattern data uses screen coordinates: y = 0 is the top.
    Offset at(Offset p) => Offset(p.dx * size.width, p.dy * size.height);
    final path = Path()..moveTo(at(points.first).dx, at(points.first).dy);
    for (final p in points.skip(1)) {
      path.lineTo(at(p).dx, at(p).dy);
    }
    final metric = path.computeMetrics().first;
    final partial = metric.extractPath(0, metric.length * progress);

    canvas.drawPath(
      partial,
      Paint()
        ..color = color.withValues(alpha: 0.25)
        ..strokeWidth = 8
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      partial,
      Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.progress != progress || old.color != color;
}

/// Candles from normalised [open, close, low, high] values (0..1, y up).
class CandlesVisual extends StatelessWidget {
  final List<List<double>> candles;

  const CandlesVisual({super.key, required this.candles});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: context.reduceMotion ? 1 : 0, end: 1),
        duration: Motion.of(context, const Duration(milliseconds: 600)),
        curve: Motion.spring,
        builder: (_, grow, _) => CustomPaint(
          size: Size.infinite,
          painter: _CandlePainter(candles, p.gain, p.loss, grow),
        ),
      ),
    );
  }
}

class _CandlePainter extends CustomPainter {
  final List<List<double>> candles;
  final Color up;
  final Color down;
  final double grow;

  _CandlePainter(this.candles, this.up, this.down, this.grow);

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty) return;
    final slot = size.width / candles.length;
    final bodyWidth = (slot * 0.45).clamp(6.0, 18.0);
    double y(double v) => (1 - v) * size.height;

    for (final (i, c) in candles.indexed) {
      final open = c[0], close = c[1], low = c[2], high = c[3];
      final color = close >= open ? up : down;
      final x = slot * (i + 0.5);
      final mid = (y(open) + y(close)) / 2;
      double grown(double v) => mid + (v - mid) * grow;

      canvas.drawLine(
        Offset(x, grown(y(high))),
        Offset(x, grown(y(low))),
        Paint()
          ..color = color
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
      final top = grown(y(open > close ? open : close));
      final bottom = grown(y(open > close ? close : open));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            x - bodyWidth / 2,
            top,
            x + bodyWidth / 2,
            bottom - top < 2 ? top + 2 : bottom,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_CandlePainter old) => old.grow != grow || old.up != up;
}
