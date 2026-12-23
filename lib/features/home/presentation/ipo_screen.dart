import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '/core/ui/ui.dart';
import '/features/algorithm_engine/data/models/ipo_model.dart';
import '../../algorithm_engine/data/providers/other_assets_provider.dart';
import 'widgets/ipos_widget.dart';

/// IPO tracker: upcoming, open, listed and closed IPOs.
class IpoScreen extends ConsumerStatefulWidget {
  const IpoScreen({super.key});

  @override
  ConsumerState<IpoScreen> createState() => _IpoScreenState();
}

class _IpoScreenState extends ConsumerState<IpoScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ipoAsync = ref.watch(ipoProvider);
    final filter = ref.watch(ipoFilterProvider);
    final query = ref.watch(searchProvider);
    final latestFirst = ref.watch(sortProvider);
    final lists = ipoAsync.value;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              PageHeader(
                title: 'IPO tracker',
                subtitle: 'Mainboard and SME issues',
                trailing: CircleIconButton(
                  icon: latestFirst
                      ? PhosphorIconsBold.arrowDown
                      : PhosphorIconsBold.arrowUp,
                  tooltip: latestFirst
                      ? 'Latest first. Show oldest first'
                      : 'Oldest first. Show latest first',
                  onPressed: () =>
                      ref.read(sortProvider.notifier).state = !latestFirst,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                child: AppSearchField(
                  controller: _search,
                  hint: 'Search name or symbol',
                  onChanged: (v) => ref.read(searchProvider.notifier).state = v,
                ),
              ),
              const SizedBox(height: 12),
              AppChipBar<String>(
                selected: filter,
                onSelected: (f) =>
                    ref.read(ipoFilterProvider.notifier).state = f,
                options: [
                  ChipOption(
                    'upcoming',
                    'Upcoming ${lists?.upcoming.length ?? ''}'.trim(),
                    icon: PhosphorIconsDuotone.clock,
                  ),
                  ChipOption(
                    'active',
                    'Open ${lists?.active.length ?? ''}'.trim(),
                    icon: PhosphorIconsDuotone.lightning,
                  ),
                  ChipOption(
                    'listed',
                    'Listed ${lists?.listed.length ?? ''}'.trim(),
                    icon: PhosphorIconsDuotone.sealCheck,
                  ),
                  ChipOption(
                    'closed',
                    'Closed ${lists?.closed.length ?? ''}'.trim(),
                    icon: PhosphorIconsDuotone.lockKey,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ipoAsync.when(
                  loading: () => const SingleChildScrollView(
                    padding: EdgeInsets.only(top: 8),
                    child: SkeletonList(count: 4, itemHeight: 190),
                  ),
                  error: (e, _) => ErrorStateView(
                    error: e,
                    onRetry: () => ref.invalidate(ipoProvider),
                  ),
                  data: (ipo) {
                    final list = applyIpoFilter(
                      ipo,
                      filter,
                      query,
                      latestFirst,
                    );
                    if (list.isEmpty) {
                      return const EmptyStateView(
                        art: Art.emptyBox,
                        icon: PhosphorIconsDuotone.calendarX,
                        title: 'Nothing here yet',
                        message: 'No IPOs match this filter right now.',
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenPadding,
                        8,
                        AppSpacing.screenPadding,
                        32,
                      ),
                      itemCount: list.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.itemGap),
                      itemBuilder: (context, i) => _IpoDetailCard(
                        item: list[i],
                      ).entrance(context, index: i),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Filters by status and search text, then sorts by listing date. Returns a
/// new list; the provider's cached lists are never mutated.
List<IPOModel> applyIpoFilter(
  IpoList ipo,
  String filter,
  String search,
  bool latestFirst,
) {
  final source = switch (filter) {
    'active' => ipo.active,
    'listed' => ipo.listed,
    'closed' => ipo.closed,
    _ => ipo.upcoming,
  };
  final q = search.toLowerCase();
  final list = source
      .where(
        (e) =>
            q.isEmpty ||
            e.name.toLowerCase().contains(q) ||
            e.symbol.toLowerCase().contains(q),
      )
      .toList();
  list.sort((a, b) {
    final aDate = a.listingDate ?? a.biddingEndDate ?? DateTime(2000);
    final bDate = b.listingDate ?? b.biddingEndDate ?? DateTime(2000);
    return latestFirst ? bDate.compareTo(aDate) : aDate.compareTo(bDate);
  });
  return list;
}

class _IpoDetailCard extends StatelessWidget {
  final IPOModel item;

  const _IpoDetailCard({required this.item});

  static String _date(DateTime? d) =>
      d == null ? '—' : DateFormat('d MMM yy').format(d);

  static String _range(DateTime? a, DateTime? b) {
    if (a == null && b == null) return '—';
    final f = DateFormat('d MMM');
    return '${a == null ? '?' : f.format(a)} – ${b == null ? '?' : f.format(b)}';
  }

  String get _band {
    if (item.minPrice != null && item.maxPrice != null) {
      return '₹${Fmt.whole(item.minPrice)}–${Fmt.whole(item.maxPrice)}';
    }
    if (item.issuePrice != null) return Fmt.price(item.issuePrice);
    return '—';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final statusColor = switch (item.status) {
      Status.active => p.gain,
      Status.upcoming => p.accent,
      Status.listed => p.primaryText,
      Status.closed => p.textDim,
    };

    return AppCard(
      glow: item.status == Status.active ? p.gain : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StockLogo(item.name, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: t.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(item.symbol, style: t.dim(t.caption)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _Pill(label: item.status.label, color: statusColor),
              const SizedBox(width: 6),
              _Pill(
                label: item.isSme ? 'SME' : 'MAIN',
                color: item.isSme ? p.accent : p.primaryText,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _Metric(
                  'Bidding',
                  _range(item.biddingStartDate, item.biddingEndDate),
                ),
              ),
              Expanded(child: _Metric('Listing', _date(item.listingDate))),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _Metric('Price band', _band)),
              Expanded(
                child: _Metric(
                  'Lot size',
                  item.lotSize != null ? '${item.lotSize} shares' : '—',
                ),
              ),
            ],
          ),
          if (item.additionalText.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              item.additionalText,
              style: t.dim(t.bodySmall),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (item.gmp != null ||
              item.sentiment != null ||
              item.listingGains != null) ...[
            const SizedBox(height: 12),
            Divider(color: p.border),
            const SizedBox(height: 10),
            Row(
              children: [
                if (item.listingGains != null) ...[
                  Text('Listing gain ', style: t.dim(t.caption)),
                  ChangePill(item.listingGains, compact: true),
                ] else ...[
                  Text('GMP ', style: t.dim(t.caption)),
                  Text(
                    item.gmp ?? IpoAIAnalysis.gmpUnavailable,
                    style: t.numSmall,
                  ),
                ],
                const Spacer(),
                if (item.sentiment != null)
                  SignalBadge(
                    label: item.sentiment!,
                    kind: IpoCard.sentimentKind(item.sentiment),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;

  const _Pill({required this.label, required this.color});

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
        fontWeight: FontWeight.w800,
        letterSpacing: 0.6,
      ),
    ),
  );
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;

  const _Metric(this.label, this.value);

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
