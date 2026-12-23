import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '../../domain/market_hours.dart';
import '../../domain/market_models.dart';
import '../../domain/technical_analysis.dart';
import '../../market_providers.dart';
import '../stock_detail_screen.dart';

const _pad = EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding);

/// Market status line plus the headline index cards with sparklines.
class IndexStrip extends ConsumerWidget {
  const IndexStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.type;
    final open = MarketHours.isOpen(DateTime.now());
    final rows = ref.watch(indexStripProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: _pad,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: p.tint(open ? p.gain : p.textDim),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                open
                    ? Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: p.gain,
                          shape: BoxShape.circle,
                        ),
                      ).glowPulse(context)
                    : PhosphorIcon(
                        PhosphorIconsDuotone.moon,
                        size: 14,
                        color: p.textDim,
                      ),
                const SizedBox(width: 6),
                Text(
                  MarketHours.status(DateTime.now()),
                  style: t.label.copyWith(color: open ? p.gain : p.textDim),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 128,
          child: rows.when(
            loading: () => ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: _pad,
              itemCount: 3,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, _) => const SkeletonBox(
                width: 160,
                height: 128,
                radius: AppRadius.card,
              ),
            ),
            error: (e, _) => Padding(
              padding: _pad,
              child: ErrorStateView(
                error: e,
                compact: true,
                onRetry: () => ref.invalidate(indexStripProvider),
              ),
            ),
            data: (list) => ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: _pad,
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final (q, closes) = list[i];
                return SizedBox(
                  width: 160,
                  child: AppCard(
                    padding: const EdgeInsets.all(12),
                    onTap: () => openStock(context, symbol: q.symbol),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            MarketBadge(q.name, size: 22),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                q.name,
                                style: t.dim(t.label),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(Fmt.decimal(q.price), style: t.num),
                        const SizedBox(height: 2),
                        ChangePill(q.changePercent, compact: true),
                        const Spacer(),
                        if (closes.length > 2)
                          // Colour by the day's change, so a stock that is down
                          // never shows a green line.
                          Sparkline(
                            closes,
                            height: 22,
                            strokeWidth: 1.5,
                            color: context.palette.changeColor(q.changePercent),
                          ),
                      ],
                    ),
                  ).entrance(context, index: i, offset: 0.1),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Grid of sector indices coloured by today's change.
class SectorHeatmap extends ConsumerWidget {
  const SectorHeatmap({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotes = ref.watch(sectorQuotesProvider);
    return Padding(
      padding: _pad,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            icon: PhosphorIconsDuotone.squaresFour,
            iconColor: context.palette.blue,
            title: 'Sectors today',
            subtitle: 'NSE sector indices',
          ),
          const SizedBox(height: 12),
          quotes.when(
            loading: () =>
                const SkeletonBox(height: 220, radius: AppRadius.card),
            error: (e, _) => ErrorStateView(
              error: e,
              compact: true,
              onRetry: () => ref.invalidate(sectorQuotesProvider),
            ),
            data: (list) {
              final sorted = List<Quote>.of(list)
                ..sort(
                  (a, b) =>
                      (b.changePercent ?? 0).compareTo(a.changePercent ?? 0),
                );
              return GridView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  mainAxisExtent: 78,
                ),
                itemCount: sorted.length,
                itemBuilder: (context, i) => HeatTile(
                  label: sorted[i].name,
                  change: sorted[i].changePercent,
                  onTap: () => openStock(context, symbol: sorted[i].symbol),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// A tile whose background strength follows the size of the move.
class HeatTile extends StatelessWidget {
  final String label;
  final double? change;
  final VoidCallback onTap;

  const HeatTile({
    super.key,
    required this.label,
    required this.change,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final c = change ?? 0;
    final color = p.changeColor(c);
    final strength = (c.abs() / 3).clamp(0.08, 1.0);
    return Semantics(
      button: true,
      label: '$label ${Fmt.percent(change)}',
      excludeSemantics: true,
      child: PressableScale(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              color.withValues(alpha: 0.10 + 0.32 * strength),
              p.surface,
            ),
            borderRadius: BorderRadius.circular(AppRadius.chip),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  PhosphorIcon(
                    sectorVisual(p, label).icon,
                    size: 16,
                    color: sectorVisual(p, label).color,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      label,
                      style: t.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${c > 0 ? '▲' : (c < 0 ? '▼' : '')} ${Fmt.percent(change)}',
                style: t.numSmall.copyWith(color: p.text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _Movers { gainers, losers }

/// Top gainers and losers among the 50 large caps.
class LargeCapMovers extends ConsumerStatefulWidget {
  const LargeCapMovers({super.key});

  @override
  ConsumerState<LargeCapMovers> createState() => _LargeCapMoversState();
}

class _LargeCapMoversState extends ConsumerState<LargeCapMovers> {
  _Movers _tab = _Movers.gainers;

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final universe = ref.watch(universeProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: _pad,
          child: SectionHeader(
            icon: PhosphorIconsDuotone.rocketLaunch,
            iconColor: context.palette.orange,
            title: 'Large-cap movers',
            subtitle: 'Biggest moves among 50 large caps',
          ),
        ),
        const SizedBox(height: 10),
        AppChipBar<_Movers>(
          selected: _tab,
          onSelected: (m) => setState(() => _tab = m),
          options: const [
            ChipOption(
              _Movers.gainers,
              'Top gainers',
              icon: PhosphorIconsDuotone.trendUp,
            ),
            ChipOption(
              _Movers.losers,
              'Top losers',
              icon: PhosphorIconsDuotone.trendDown,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Padding(
          padding: _pad,
          child: universe.when(
            loading: () =>
                const SkeletonBox(height: 280, radius: AppRadius.card),
            error: (e, _) => ErrorStateView(
              error: e,
              compact: true,
              onRetry: () => ref.invalidate(universeProvider),
            ),
            data: (list) {
              final sorted = List<TechSeries>.of(list)
                ..sort(
                  (a, b) => (b.changePercent(b.last) ?? 0).compareTo(
                    a.changePercent(a.last) ?? 0,
                  ),
                );
              final shown = (_tab == _Movers.gainers ? sorted : sorted.reversed)
                  .take(5)
                  .toList();
              return AppCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    for (final s in shown)
                      InkWell(
                        onTap: () => openStock(context, info: s.info),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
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
                                      s.info.name,
                                      style: t.dim(t.caption),
                                      maxLines: 1,
                                    ),
                                  ],
                                ),
                              ),
                              Text(Fmt.price(s.closes.last), style: t.numSmall),
                              const SizedBox(width: 10),
                              SizedBox(
                                width: 84,
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: ChangePill(
                                    s.changePercent(s.last),
                                    compact: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// World markets, commodities and the rupee.
class GlobalCues extends ConsumerWidget {
  const GlobalCues({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.type;
    final quotes = ref.watch(globalQuotesProvider);
    return Padding(
      padding: _pad,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            icon: PhosphorIconsDuotone.globeHemisphereEast,
            iconColor: context.palette.teal,
            title: 'Global cues',
            subtitle: 'World markets, oil, gold and the rupee',
          ),
          const SizedBox(height: 12),
          quotes.when(
            loading: () =>
                const SkeletonBox(height: 200, radius: AppRadius.card),
            error: (e, _) => ErrorStateView(
              error: e,
              compact: true,
              onRetry: () => ref.invalidate(globalQuotesProvider),
            ),
            data: (list) => GridView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                mainAxisExtent: 92,
              ),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final q = list[i];
                return AppCard(
                  padding: const EdgeInsets.all(10),
                  onTap: () => openStock(context, symbol: q.symbol),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          MarketBadge(q.name, size: 20),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              q.name,
                              style: t.dim(t.caption),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(Fmt.decimal(q.price), style: t.numSmall),
                      ),
                      const Spacer(),
                      ChangePill(q.changePercent, compact: true),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
