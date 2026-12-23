import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';

import '/core/ui/ui.dart';
import '../../domain/technical_analysis.dart';

SignalKind signalKindOf(Bias b) => switch (b) {
  Bias.bullish => SignalKind.bullish,
  Bias.neutral => SignalKind.neutral,
  Bias.bearish => SignalKind.bearish,
};

Color biasColor(BuildContext context, Bias b) {
  final p = context.palette;
  return switch (b) {
    Bias.bullish => p.gain,
    Bias.neutral => p.warn,
    Bias.bearish => p.loss,
  };
}

String biasLabel(Bias b) => switch (b) {
  Bias.bullish => 'Bullish',
  Bias.neutral => 'Neutral',
  Bias.bearish => 'Bearish',
};

/// Multi-select chip for indicators and filters.
class ToggleChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool accent;

  const ToggleChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = accent ? p.accent : p.primaryText;
    return Semantics(
      button: true,
      selected: selected,
      child: PressableScale(
        onTap: onTap,
        child: AnimatedContainer(
          duration: Motion.of(context, Motion.fast),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? p.tint(c) : p.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? c.withValues(alpha: 0.6) : p.border,
            ),
          ),
          child: Text(
            label,
            style: context.type.label.copyWith(color: selected ? c : p.textDim),
          ),
        ),
      ),
    );
  }
}

/// Gauge, verdict, reasons and ATR levels for one stock.
class TechnicalReadCard extends StatelessWidget {
  final TechnicalSummary summary;

  const TechnicalReadCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final color = biasColor(context, summary.bias);
    final matched = presetScans
        .where((s) => s.matchesNow(summary.series))
        .toList();
    final rr = summary.rewardRisk;

    return AppCard(
      glow: summary.bias == Bias.neutral ? null : color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MarketGauge(
                value: summary.score,
                label: biasLabel(summary.bias),
                color: color,
                size: 120,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Technical strength', style: t.dim(t.caption)),
                    Text(
                      '${summary.strength}/100',
                      style: t.numLarge.copyWith(color: color),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${summary.insights.where((i) => i.bias == Bias.bullish).length} bullish · '
                      '${summary.insights.where((i) => i.bias == Bias.bearish).length} bearish signals',
                      style: t.dim(t.caption),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final insight in summary.insights)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PhosphorIcon(
                    switch (insight.bias) {
                      Bias.bullish => PhosphorIconsDuotone.arrowCircleUp,
                      Bias.bearish => PhosphorIconsDuotone.arrowCircleDown,
                      Bias.neutral => PhosphorIconsRegular.minusCircle,
                    },
                    size: 18,
                    color: biasColor(context, insight.bias),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(insight.text, style: t.bodySmall)),
                ],
              ),
            ),
          if (summary.stop != null) ...[
            Divider(color: p.border),
            const SizedBox(height: 10),
            Row(
              children: [
                _Level('Entry', summary.entry, p.text),
                _Level('Stop', summary.stop, p.loss),
                _Level('Target', summary.target, p.gain),
                if (rr != null)
                  _Level(
                    'Reward : risk',
                    null,
                    p.primaryText,
                    text: '${rr.toStringAsFixed(1)} : 1',
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              summary.bias == Bias.bearish
                  ? 'Levels for a short setup: stop 1.5× and target 3× the 14-day average range (ATR).'
                  : 'Stop 1.5× and target 3× the 14-day average daily range (ATR). For learning, not advice.',
              style: t.dim(t.caption),
            ),
          ],
          if (matched.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final s in matched)
                  SignalBadge(label: s.title, kind: signalKindOf(s.bias)),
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
  final Color color;
  final String? text;

  const _Level(this.label, this.value, this.color, {this.text});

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
