import '/core/ui/phosphor_icons.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '/config/theme/design_constants.dart';
import '/config/theme/theme_context.dart';
import '/core/utils/format.dart';
import 'surfaces.dart';

/// A price in tabular figures that briefly flashes green or red when it
/// changes, so live updates are easy to notice.
class PriceText extends StatefulWidget {
  final double? value;
  final TextStyle? style;
  final bool currency;

  const PriceText(this.value, {super.key, this.style, this.currency = true});

  @override
  State<PriceText> createState() => _PriceTextState();
}

class _PriceTextState extends State<PriceText> {
  Color? _flash;
  int _flashId = 0;

  @override
  void didUpdateWidget(PriceText old) {
    super.didUpdateWidget(old);
    final before = old.value;
    final now = widget.value;
    if (before == null || now == null || before == now) return;
    if (context.reduceMotion) return;
    final p = context.palette;
    final id = ++_flashId;
    setState(() => _flash = p.tint(now > before ? p.gain : p.loss));
    Future.delayed(const Duration(milliseconds: 450), () {
      if (mounted && id == _flashId) setState(() => _flash = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.currency
        ? Fmt.price(widget.value)
        : Fmt.decimal(widget.value);
    return AnimatedContainer(
      duration: Motion.of(context, Motion.slow),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: _flash ?? Colors.transparent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: widget.style ?? context.type.num),
    );
  }
}

/// ▲ +1.23% / ▼ −0.45% on a tinted pill. Direction is shown by the arrow
/// and sign as well as color, so it reads for color-blind users too.
class ChangePill extends StatelessWidget {
  final double? percent;
  final bool compact;

  const ChangePill(this.percent, {super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // Round first so a tiny move shows as a neutral 0.00%, not "−0.00%".
    final raw = percent;
    final v = raw == null ? null : (raw * 100).round() / 100;
    final color = p.changeColor(v);
    final arrow = v == null || v == 0 ? '' : (v > 0 ? '▲ ' : '▼ ');
    final semantic = v == null
        ? 'change unavailable'
        : '${v >= 0 ? 'up' : 'down'} ${v.abs().toStringAsFixed(2)} percent';
    return Semantics(
      label: semantic,
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 6 : 8,
          vertical: compact ? 2 : 4,
        ),
        decoration: BoxDecoration(
          color: p.tint(color),
          borderRadius: BorderRadius.circular(AppRadius.pill - 2),
        ),
        child: Text(
          '$arrow${Fmt.percent(v)}',
          style: (compact ? context.type.caption : context.type.numSmall)
              .copyWith(color: color, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

enum SignalKind { bullish, neutral, bearish }

/// Colored verdict badge, e.g. BUY / WATCH / AVOID.
class SignalBadge extends StatelessWidget {
  final String label;
  final SignalKind kind;

  const SignalBadge({super.key, required this.label, required this.kind});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (color, icon) = switch (kind) {
      SignalKind.bullish => (p.gain, PhosphorIconsDuotone.trendUp),
      SignalKind.neutral => (p.warn, PhosphorIconsDuotone.eye),
      SignalKind.bearish => (p.loss, PhosphorIconsDuotone.trendDown),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: p.tint(color),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PhosphorIcon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label.toUpperCase(),
            style: context.type.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small label/value tile used for key levels and stats.
class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData? icon;
  final Color? color;

  /// Color for the value text, e.g. green or red for P&L.
  final Color? valueColor;

  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.color,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final c = color ?? p.primaryText;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surfaceHi,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            IconTile(icon: icon!, color: c, size: 34),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: t.dim(t.caption)),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: t.num.copyWith(color: valueColor ?? p.text),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Mini line chart that draws itself in from left to right.
class Sparkline extends StatelessWidget {
  final List<double> values;
  final Color? color;
  final double height;
  final double strokeWidth;

  const Sparkline(
    this.values, {
    super.key,
    this.color,
    this.height = 40,
    this.strokeWidth = 2,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c =
        color ??
        (values.length >= 2
            ? p.changeColor(values.last - values.first)
            : p.textDim);
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: context.reduceMotion ? 1 : 0, end: 1),
        duration: Motion.of(context, const Duration(milliseconds: 700)),
        curve: Motion.emphasized,
        builder: (context, progress, _) => CustomPaint(
          size: Size.fromHeight(height),
          painter: _SparklinePainter(values, c, strokeWidth, progress),
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> values;
  final Color color;
  final double strokeWidth;
  final double progress;

  _SparklinePainter(this.values, this.color, this.strokeWidth, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final lo = values.reduce(math.min);
    final hi = values.reduce(math.max);
    final span = hi - lo == 0 ? 1 : hi - lo;
    final dx = size.width / (values.length - 1);
    final pad = strokeWidth;

    Offset point(int i) => Offset(
      i * dx,
      pad + (1 - (values[i] - lo) / span) * (size.height - 2 * pad),
    );

    final count = (values.length * progress).clamp(2, values.length).toInt();
    final line = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < count; i++) {
      final a = point(i - 1);
      final b = point(i);
      final mid = (a.dx + b.dx) / 2;
      line.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
    }

    final fill = Path.from(line)
      ..lineTo(point(count - 1).dx, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.values != values || old.color != color || old.progress != progress;
}

/// Semicircle gauge from bearish (left) to bullish (right). The needle
/// springs into place when [value] changes.
class MarketGauge extends StatelessWidget {
  /// -1 (bearish) to 1 (bullish); 0 is neutral.
  final double value;
  final String label;

  /// Label color. Defaults to gain/warn/loss from [value]; pass the bias
  /// color when the label comes from a separate bias calculation.
  final Color? color;
  final double size;

  const MarketGauge({
    super.key,
    required this.value,
    required this.label,
    this.color,
    this.size = 150,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final v = value.clamp(-1.0, 1.0);
    final labelColor =
        color ?? (v > 0.15 ? p.gain : (v < -0.15 ? p.loss : p.warn));
    return Semantics(
      label: 'Market bias gauge: $label',
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: size,
              height: size / 2 + 6,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: v),
                duration: Motion.of(context, const Duration(milliseconds: 900)),
                curve: Curves.easeOutBack,
                builder: (context, animated, _) => CustomPaint(
                  painter: _GaugePainter(
                    value: animated,
                    track: p.surfaceHi,
                    // Decorative arc: always the vivid hues, in both themes.
                    colors: const [
                      Color(0xFFFF4D6D),
                      Color(0xFFFFB547),
                      Color(0xFF00E19B),
                    ],
                    needle: p.text,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: t.label.copyWith(
                color: labelColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double value;
  final Color track;
  final List<Color> colors;
  final Color needle;

  _GaugePainter({
    required this.value,
    required this.track,
    required this.colors,
    required this.needle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 12.0;
    final radius = size.width / 2 - stroke / 2;
    final center = Offset(size.width / 2, radius + stroke / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(
      rect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      rect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..shader = SweepGradient(
          startAngle: math.pi,
          endAngle: 2 * math.pi,
          colors: colors,
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );

    // Needle: -1 points left (180°), 1 points right (360°).
    final angle = math.pi + (value.clamp(-1.2, 1.2) + 1) / 2 * math.pi;
    final tip =
        center + Offset(math.cos(angle), math.sin(angle)) * (radius - 18);
    canvas.drawLine(
      center,
      tip,
      Paint()
        ..color = needle
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(center, 6, Paint()..color = needle);
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.value != value || old.track != track;
}
