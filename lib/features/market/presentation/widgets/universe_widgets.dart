import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';

import '/core/ui/ui.dart';
import '../../domain/technical_analysis.dart';
import '../stock_detail_screen.dart';
import 'technical_widgets.dart';

/// Compact row for a universe stock: name, price, change, RSI and bias.
class UniverseRow extends StatelessWidget {
  final TechnicalSummary summary;
  final Widget? trailing;

  const UniverseRow({super.key, required this.summary, this.trailing});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final s = summary.series;
    final i = s.last;
    final change = s.changePercent(i);
    final rsi = s.rsi[i];
    return AppCard(
      onTap: () => openStock(context, info: s.info),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          StockLogo(s.info.ticker, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.info.ticker, style: t.titleSmall),
                Text(
                  '${s.info.name}${rsi != null ? '  ·  RSI ${rsi.toStringAsFixed(0)}' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.dim(t.caption),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(Fmt.price(s.closes[i]), style: t.numSmall),
              const SizedBox(height: 4),
              ChangePill(change, compact: true),
            ],
          ),
          const SizedBox(width: 10),
          trailing ??
              Container(
                width: 8,
                height: 36,
                decoration: BoxDecoration(
                  color: biasColor(context, summary.bias),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          PhosphorIcon(PhosphorIconsBold.caretRight, color: p.textDim),
        ],
      ),
    );
  }
}

/// A setup card: verdict, top reasons and ATR levels.
class SetupCard extends StatelessWidget {
  final TechnicalSummary summary;

  const SetupCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final s = summary.series;
    final color = biasColor(context, summary.bias);
    final reasons = summary.insights
        .where((x) => x.bias == summary.bias)
        .take(2)
        .toList();
    final rr = summary.rewardRisk;
    return AppCard(
      onTap: () => openStock(context, info: s.info),
      glow: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StockLogo(s.info.ticker, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.info.ticker, style: t.titleSmall),
                    Text(
                      s.info.name,
                      style: t.dim(t.caption),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(Fmt.price(s.closes.last), style: t.numSmall),
                  const SizedBox(height: 4),
                  ChangePill(s.changePercent(s.last), compact: true),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              SignalBadge(
                label: biasLabel(summary.bias),
                kind: signalKindOf(summary.bias),
              ),
              const SizedBox(width: 8),
              Text(
                'Strength ${summary.strength}/100',
                style: t.label.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final r in reasons)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PhosphorIcon(PhosphorIconsBold.check, size: 16, color: color),
                  const SizedBox(width: 8),
                  Expanded(child: Text(r.text, style: t.dim(t.bodySmall))),
                ],
              ),
            ),
          if (summary.stop != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                _Mini('Entry', Fmt.decimal(summary.entry), p.text),
                _Mini('Stop', Fmt.decimal(summary.stop), p.loss),
                _Mini('Target', Fmt.decimal(summary.target), p.gain),
                if (rr != null)
                  _Mini('R:R', '${rr.toStringAsFixed(1)}:1', p.primaryText),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _Mini(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.dim(t.caption)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: t.numSmall.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}
