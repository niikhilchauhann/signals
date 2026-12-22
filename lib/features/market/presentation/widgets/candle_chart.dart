import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '/core/indicators/indicators.dart';
import '/core/ui/ui.dart';
import '../../domain/market_hours.dart';
import '../../domain/market_models.dart';

enum ChartMode { candles, line }

enum ChartOverlay { ema20, ema50, ema200, bollinger, vwap }

enum LowerPane { none, volume, rsi, macd }

extension OverlayLabel on ChartOverlay {
  String get label => switch (this) {
    ChartOverlay.ema20 => 'EMA 20',
    ChartOverlay.ema50 => 'EMA 50',
    ChartOverlay.ema200 => 'EMA 200',
    ChartOverlay.bollinger => 'Bollinger',
    ChartOverlay.vwap => 'VWAP',
  };
}

/// Interactive price chart: candles or line, indicator overlays, a lower
/// indicator pane, and a press-and-drag crosshair with an OHLC tooltip.
class CandleChart extends StatefulWidget {
  final List<Candle> candles;
  final ChartMode mode;
  final Set<ChartOverlay> overlays;
  final LowerPane lowerPane;
  final bool intraday;
  final ValueChanged<Candle?>? onSelect;
  final double height;

  /// Reserve room for at least this many candles, so the chart does not
  /// stretch while candles are revealed one at a time (market replay).
  final int minSlots;

  /// Whether new data plays the left-to-right draw-in animation.
  final bool animate;

  const CandleChart({
    super.key,
    required this.candles,
    this.mode = ChartMode.candles,
    this.overlays = const {},
    this.lowerPane = LowerPane.volume,
    this.intraday = false,
    this.onSelect,
    this.height = 300,
    this.minSlots = 0,
    this.animate = true,
  });

  @override
  State<CandleChart> createState() => _CandleChartState();
}

class _Series {
  final Map<ChartOverlay, List<List<double?>>> overlays;
  final List<double?> rsi;
  final List<double?> macd;
  final List<double?> macdSignal;
  final List<double?> macdHist;

  _Series(this.overlays, this.rsi, this.macd, this.macdSignal, this.macdHist);

  factory _Series.of(List<Candle> c, bool intraday) {
    final closes = [for (final x in c) x.close];
    final bb = Indicators.bollinger(closes);
    final m = Indicators.macd(closes);
    return _Series(
      {
        ChartOverlay.ema20: [Indicators.emaSeries(closes, 20)],
        ChartOverlay.ema50: [Indicators.emaSeries(closes, 50)],
        ChartOverlay.ema200: [Indicators.emaSeries(closes, 200)],
        ChartOverlay.bollinger: [bb.upper, bb.middle, bb.lower],
        ChartOverlay.vwap: [
          Indicators.vwapSeries(
            [for (final x in c) x.high],
            [for (final x in c) x.low],
            closes,
            [for (final x in c) x.volume],
            sessionOf: (i) {
              final ist = MarketHours.toIst(c[i].time);
              return intraday
                  ? ist.year * 10000 + ist.month * 100 + ist.day
                  : 0;
            },
          ),
        ],
      },
      Indicators.rsiSeries(closes),
      m.macd,
      m.signal,
      m.histogram,
    );
  }
}

class _CandleChartState extends State<CandleChart> {
  late _Series _series = _Series.of(widget.candles, widget.intraday);
  int? _selected;

  @override
  void didUpdateWidget(CandleChart old) {
    super.didUpdateWidget(old);
    if (!identical(old.candles, widget.candles)) {
      _series = _Series.of(widget.candles, widget.intraday);
      _selected = null;
    }
  }

  void _select(Offset local, double width) {
    final n = widget.candles.length;
    if (n == 0) return;
    const rightAxis = _ChartPainter.axisWidth;
    final i = ((local.dx / (width - rightAxis)) * math.max(n, widget.minSlots))
        .floor()
        .clamp(0, n - 1);
    if (i != _selected) {
      Haptics.tap();
      setState(() => _selected = i);
      widget.onSelect?.call(widget.candles[i]);
    }
  }

  void _clear() {
    setState(() => _selected = null);
    widget.onSelect?.call(null);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    if (widget.candles.length < 2) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: Text(
            'Not enough data for this range',
            style: t.dim(t.bodySmall),
          ),
        ),
      );
    }

    return Semantics(
      label:
          'Price chart, ${widget.candles.length} candles. Press and drag to inspect.',
      child: LayoutBuilder(
        builder: (context, box) => GestureDetector(
          onLongPressStart: (d) => _select(d.localPosition, box.maxWidth),
          onLongPressMoveUpdate: (d) => _select(d.localPosition, box.maxWidth),
          onLongPressEnd: (_) => _clear(),
          onTapDown: (d) => _select(d.localPosition, box.maxWidth),
          onTapUp: (_) =>
              Future.delayed(const Duration(milliseconds: 1200), () {
                if (mounted) _clear();
              }),
          child: TweenAnimationBuilder<double>(
            key: ValueKey(identityHashCode(widget.candles)),
            tween: Tween(
              begin: context.reduceMotion || !widget.animate ? 1 : 0,
              end: 1,
            ),
            duration: Motion.of(context, const Duration(milliseconds: 700)),
            curve: Motion.emphasized,
            builder: (context, progress, _) => CustomPaint(
              size: Size(box.maxWidth, widget.height),
              painter: _ChartPainter(
                candles: widget.candles,
                series: _series,
                mode: widget.mode,
                overlays: widget.overlays,
                lowerPane: widget.lowerPane,
                intraday: widget.intraday,
                minSlots: widget.minSlots,
                selected: _selected,
                progress: progress,
                palette: p,
                labelStyle: t.caption.copyWith(color: p.textDim, fontSize: 10),
                tooltipStyle: t.caption.copyWith(color: p.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  static const axisWidth = 52.0;
  static const timeAxisHeight = 18.0;

  final List<Candle> candles;
  final _Series series;
  final ChartMode mode;
  final Set<ChartOverlay> overlays;
  final LowerPane lowerPane;
  final bool intraday;
  final int minSlots;
  final int? selected;
  final double progress;
  final AppPalette palette;
  final TextStyle labelStyle;
  final TextStyle tooltipStyle;

  _ChartPainter({
    required this.candles,
    required this.series,
    required this.mode,
    required this.overlays,
    required this.lowerPane,
    required this.intraday,
    required this.minSlots,
    required this.selected,
    required this.progress,
    required this.palette,
    required this.labelStyle,
    required this.tooltipStyle,
  });

  static const _overlayColors = {
    ChartOverlay.ema20: Color(0xFF22D3EE),
    ChartOverlay.ema50: Color(0xFFFFB547),
    ChartOverlay.ema200: Color(0xFFA594FF),
    ChartOverlay.bollinger: Color(0xFF8A93AD),
    ChartOverlay.vwap: Color(0xFFFF7AC6),
  };

  void _text(
    Canvas canvas,
    String s,
    Offset at,
    TextStyle style, {
    bool alignRight = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, alignRight ? at - Offset(tp.width, 0) : at);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final n = candles.length;
    final plotW = size.width - axisWidth;
    final lowerH = lowerPane == LowerPane.none ? 0.0 : size.height * 0.24;
    final mainH = size.height - lowerH - timeAxisHeight - (lowerH > 0 ? 8 : 0);
    final slot = plotW / math.max(n, minSlots);
    double x(int i) => slot * (i + 0.5);

    // Price range including visible overlays.
    var lo = double.infinity, hi = -double.infinity;
    for (final c in candles) {
      lo = math.min(lo, mode == ChartMode.line ? c.close : c.low);
      hi = math.max(hi, mode == ChartMode.line ? c.close : c.high);
    }
    for (final o in overlays) {
      for (final line in series.overlays[o]!) {
        for (final v in line) {
          if (v != null) {
            lo = math.min(lo, v);
            hi = math.max(hi, v);
          }
        }
      }
    }
    final pad = (hi - lo) * 0.06 + 1e-9;
    lo -= pad;
    hi += pad;
    double y(double v) => (1 - (v - lo) / (hi - lo)) * mainH;

    final grid = Paint()
      ..color = palette.border.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    for (var g = 0; g <= 4; g++) {
      final v = lo + (hi - lo) * g / 4;
      final gy = y(v);
      canvas.drawLine(Offset(0, gy), Offset(plotW, gy), grid);
      _text(canvas, Fmt.decimal(v), Offset(plotW + 6, gy - 7), labelStyle);
    }

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, plotW * progress, size.height));

    if (mode == ChartMode.line) {
      final path = Path()..moveTo(x(0), y(candles[0].close));
      for (var i = 1; i < n; i++) {
        path.lineTo(x(i), y(candles[i].close));
      }
      final up = candles.last.close >= candles.first.close;
      final color = up ? palette.gain : palette.loss;
      final fill = Path.from(path)
        ..lineTo(x(n - 1), mainH)
        ..lineTo(x(0), mainH)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.25), color.withValues(alpha: 0)],
          ).createShader(Rect.fromLTWH(0, 0, plotW, mainH)),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round,
      );
    } else {
      final bodyW = math.max(1.0, slot * 0.62);
      for (var i = 0; i < n; i++) {
        final c = candles[i];
        final color = c.isUp ? palette.gain : palette.loss;
        final paint = Paint()..color = color;
        canvas.drawLine(
          Offset(x(i), y(c.high)),
          Offset(x(i), y(c.low)),
          paint..strokeWidth = math.max(1, slot * 0.12),
        );
        final top = y(math.max(c.open, c.close));
        final bottom = y(math.min(c.open, c.close));
        canvas.drawRect(
          Rect.fromLTRB(
            x(i) - bodyW / 2,
            top,
            x(i) + bodyW / 2,
            math.max(bottom, top + 1),
          ),
          paint,
        );
      }
    }

    for (final o in overlays) {
      final color = _overlayColors[o]!;
      for (final (k, line) in series.overlays[o]!.indexed) {
        final path = Path();
        var started = false;
        for (var i = 0; i < n; i++) {
          final v = line[i];
          if (v == null) continue;
          if (!started) {
            path.moveTo(x(i), y(v));
            started = true;
          } else {
            path.lineTo(x(i), y(v));
          }
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = color.withValues(
              alpha: o == ChartOverlay.bollinger && k == 1 ? 0.5 : 0.95,
            )
            ..strokeWidth = 1.4
            ..style = PaintingStyle.stroke,
        );
      }
    }

    // Lower pane.
    if (lowerH > 0) {
      final top = mainH + 8;
      canvas.drawLine(Offset(0, top), Offset(plotW, top), grid);
      switch (lowerPane) {
        case LowerPane.volume:
          final maxV = candles.map((c) => c.volume).reduce(math.max).toDouble();
          for (var i = 0; i < n; i++) {
            final h = maxV == 0 ? 0.0 : candles[i].volume / maxV * (lowerH - 4);
            canvas.drawRect(
              Rect.fromLTWH(
                x(i) - slot * 0.31,
                top + lowerH - h,
                math.max(1, slot * 0.62),
                h,
              ),
              Paint()
                ..color = (candles[i].isUp ? palette.gain : palette.loss)
                    .withValues(alpha: 0.45),
            );
          }
          _text(canvas, 'Vol', Offset(plotW + 6, top + 2), labelStyle);
        case LowerPane.rsi:
          double ry(double v) => top + (1 - v / 100) * lowerH;
          for (final level in [30.0, 70.0]) {
            canvas.drawLine(
              Offset(0, ry(level)),
              Offset(plotW, ry(level)),
              grid,
            );
            _text(
              canvas,
              level.toStringAsFixed(0),
              Offset(plotW + 6, ry(level) - 7),
              labelStyle,
            );
          }
          _line(canvas, series.rsi, x, ry, palette.primaryText);
        case LowerPane.macd:
          final vals = [
            ...series.macd,
            ...series.macdSignal,
            ...series.macdHist,
          ].whereType<double>();
          if (vals.isNotEmpty) {
            final m = vals.map((v) => v.abs()).reduce(math.max) + 1e-9;
            double my(double v) => top + lowerH / 2 - v / m * (lowerH / 2 - 2);
            for (var i = 0; i < n; i++) {
              final h = series.macdHist[i];
              if (h == null) continue;
              canvas.drawLine(
                Offset(x(i), my(0)),
                Offset(x(i), my(h)),
                Paint()
                  ..color = (h >= 0 ? palette.gain : palette.loss).withValues(
                    alpha: 0.5,
                  )
                  ..strokeWidth = math.max(1, slot * 0.6),
              );
            }
            _line(canvas, series.macd, x, my, palette.accent);
            _line(canvas, series.macdSignal, x, my, palette.warn);
          }
          _text(canvas, 'MACD', Offset(plotW + 6, top + 2), labelStyle);
        case LowerPane.none:
          break;
      }
    }
    canvas.restore();

    // Time axis.
    final spanDays = candles.last.time.difference(candles.first.time).inDays;
    final fmt = intraday
        ? DateFormat('d MMM HH:mm')
        : DateFormat(spanDays > 370 ? 'MMM yyyy' : 'd MMM');
    var lastX = -double.infinity;
    for (final i in {0, n ~/ 2, n - 1}) {
      final label = fmt.format(MarketHours.toIst(candles[i].time));
      final tx = (x(i) - 30).clamp(0.0, plotW - 60);
      // Skip labels that would overlap, e.g. while few candles are shown.
      if (tx - lastX < 76) continue;
      lastX = tx;
      _text(
        canvas,
        label,
        Offset(tx, size.height - timeAxisHeight + 3),
        labelStyle,
      );
    }

    // Crosshair and tooltip.
    final s = selected;
    if (s != null) {
      final c = candles[s];
      final cross = Paint()
        ..color = palette.text.withValues(alpha: 0.6)
        ..strokeWidth = 1;
      canvas.drawLine(
        Offset(x(s), 0),
        Offset(x(s), size.height - timeAxisHeight),
        cross,
      );
      canvas.drawLine(Offset(0, y(c.close)), Offset(plotW, y(c.close)), cross);
      canvas.drawCircle(
        Offset(x(s), y(c.close)),
        4,
        Paint()..color = palette.primaryText,
      );

      final lines = [
        DateFormat(
          intraday ? 'EEE d MMM, HH:mm' : 'EEE d MMM yyyy',
        ).format(MarketHours.toIst(c.time)),
        'O ${Fmt.decimal(c.open)}   H ${Fmt.decimal(c.high)}',
        'L ${Fmt.decimal(c.low)}   C ${Fmt.decimal(c.close)}',
        if (c.volume > 0) 'Vol ${Fmt.compact(c.volume)}',
      ];
      const w = 170.0;
      final h = 14.0 * lines.length + 12;
      final left = x(s) > plotW / 2 ? 8.0 : plotW - w - 8;
      final box = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, 8, w, h),
        const Radius.circular(10),
      );
      canvas.drawRRect(
        box,
        Paint()..color = palette.surfaceHi.withValues(alpha: 0.95),
      );
      canvas.drawRRect(
        box,
        Paint()
          ..color = palette.border
          ..style = PaintingStyle.stroke,
      );
      for (final (k, line) in lines.indexed) {
        _text(canvas, line, Offset(left + 10, 14 + k * 14.0), tooltipStyle);
      }
    }
  }

  void _line(
    Canvas canvas,
    List<double?> values,
    double Function(int) x,
    double Function(double) y,
    Color color,
  ) {
    final path = Path();
    var started = false;
    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      if (v == null) continue;
      if (!started) {
        path.moveTo(x(i), y(v));
        started = true;
      } else {
        path.lineTo(x(i), y(v));
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.candles != candles ||
      old.mode != mode ||
      old.overlays != overlays ||
      old.lowerPane != lowerPane ||
      old.selected != selected ||
      old.progress != progress ||
      old.palette != palette;
}
