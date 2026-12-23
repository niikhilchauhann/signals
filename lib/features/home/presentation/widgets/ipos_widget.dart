import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '/core/ui/ui.dart';
import 'ipo_allotment.dart';
import '/features/algorithm_engine/data/models/ipo_model.dart';
import '/features/home/presentation/ipo_screen.dart';
import '../../../algorithm_engine/data/providers/other_assets_provider.dart';

/// Open IPOs with AI-read GMP and sentiment, as a horizontal carousel.
class TopIPOsSection extends ConsumerWidget {
  const TopIPOsSection({super.key});

  void _openAll(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const IpoScreen()),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ipos = ref.watch(enrichedActiveIposProvider);
    const pad = EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: pad,
          child: SectionHeader(
            icon: PhosphorIconsDuotone.rocketLaunch,
            accent: Accent.green,
            title: 'Open IPOs',
            subtitle: 'Live subscriptions with news sentiment',
            actionLabel: 'See all',
            onAction: () => _openAll(context),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: TextButton.icon(
            onPressed: () => showAllotmentChecker(context),
            icon: const PhosphorIcon(PhosphorIconsRegular.listChecks, size: 18),
            label: const Text('Check your IPO allotment'),
          ),
        ),
        ipos.when(
          loading: () => SizedBox(
            height: 212,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: pad,
              itemCount: 2,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, _) => const SkeletonBox(
                width: 270,
                height: 212,
                radius: AppRadius.card,
              ),
            ),
          ),
          error: (error, _) => Padding(
            padding: pad,
            child: ErrorStateView(
              error: error,
              compact: true,
              onRetry: () => ref.invalidate(ipoProvider),
            ),
          ),
          data: (data) {
            if (data.isEmpty) {
              return Padding(
                padding: pad,
                child: AppCard(
                  onTap: () => _openAll(context),
                  child: Row(
                    children: [
                      const IconTile(icon: PhosphorIconsDuotone.calendarCheck),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'No IPOs are open right now. Tap to see upcoming and '
                          'recent listings.',
                          style: context.type.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            return SizedBox(
              height: 212,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: pad,
                itemCount: data.length.clamp(0, 6),
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, i) => IpoCard(
                  ipo: data[i],
                  onTap: () => _openAll(context),
                ).entrance(context, index: i, offset: 0.12),
              ),
            );
          },
        ),
      ],
    );
  }
}

class IpoCard extends StatelessWidget {
  final IPOModel ipo;
  final VoidCallback? onTap;

  const IpoCard({super.key, required this.ipo, this.onTap});

  static SignalKind sentimentKind(String? s) => switch (s?.toLowerCase()) {
    'positive' => SignalKind.bullish,
    'negative' => SignalKind.bearish,
    _ => SignalKind.neutral,
  };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final band = ipo.minPrice != null && ipo.maxPrice != null
        ? '₹${Fmt.whole(ipo.minPrice)}–${Fmt.whole(ipo.maxPrice)}'
        : '—';
    final closes = ipo.biddingEndDate == null
        ? '—'
        : DateFormat('d MMM').format(ipo.biddingEndDate!);

    return SizedBox(
      width: 270,
      child: AppCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StockLogo(ipo.name, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    ipo.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleSmall,
                  ),
                ),
                const SizedBox(width: 8),
                _Tag(
                  label: ipo.isSme ? 'SME' : 'Mainboard',
                  color: ipo.isSme ? p.accent : p.primaryText,
                ),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: _KeyValue(label: 'Price band', value: band),
                ),
                Expanded(
                  child: _KeyValue(label: 'Closes', value: closes),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _KeyValue(
                    label: 'GMP',
                    value: ipo.gmp ?? IpoAIAnalysis.gmpUnavailable,
                  ),
                ),
                SignalBadge(
                  label: ipo.sentiment ?? 'Neutral',
                  kind: sentimentKind(ipo.sentiment),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;

  const _Tag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: context.palette.tint(color),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      label,
      style: context.type.caption.copyWith(
        color: color,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _KeyValue extends StatelessWidget {
  final String label;
  final String value;

  const _KeyValue({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: t.dim(t.caption)),
        const SizedBox(height: 2),
        Text(
          value,
          style: t.numSmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
