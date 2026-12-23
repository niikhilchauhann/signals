import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '../data/models/trade_setup_model.dart';
import '../providers/home_screen_providers.dart';
import 'widgets/top_stocks_widget.dart';

enum _Filter { all, buy, watch, avoid }

/// Every scored setup, with search, verdict filters and sorting.
class AllTradesScreen extends ConsumerStatefulWidget {
  const AllTradesScreen({super.key});

  @override
  ConsumerState<AllTradesScreen> createState() => _AllTradesScreenState();
}

class _AllTradesScreenState extends ConsumerState<AllTradesScreen> {
  final _search = TextEditingController();
  _Filter _filter = _Filter.all;
  String _query = '';
  bool _byScore = true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static bool _matches(TradeSetup t, _Filter f) => switch (f) {
    _Filter.all => true,
    _Filter.buy => t.verdict == TradeVerdict.buy,
    _Filter.watch => t.verdict == TradeVerdict.watch,
    _Filter.avoid => t.verdict == TradeVerdict.avoid,
  };

  List<TradeSetup> _apply(List<TradeSetup> trades) {
    final q = _query.toLowerCase();
    final result = trades
        .where((t) => _matches(t, _filter))
        .where(
          (t) =>
              q.isEmpty ||
              t.name.toLowerCase().contains(q) ||
              t.symbol.toLowerCase().contains(q),
        )
        .toList();
    result.sort(
      _byScore
          ? (a, b) => b.score.compareTo(a.score)
          : (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return result;
  }

  Future<void> _refresh() async {
    ref.invalidate(topTradesProvider);
    try {
      await ref.read(topTradesProvider.future);
    } catch (_) {
      // Shown by the error state.
    }
  }

  @override
  Widget build(BuildContext context) {
    final trades = ref.watch(topTradesProvider);
    final all = trades.value ?? const <TradeSetup>[];
    // Counts only once data has loaded, so an error doesn't read as "0".
    String count(_Filter f) =>
        trades.hasValue ? '${all.where((t) => _matches(t, f)).length}' : '';

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              PageHeader(
                title: 'Trade setups',
                subtitle: trades.hasValue
                    ? '${all.length} stocks scored today'
                    : trades.hasError
                    ? 'Could not load setups'
                    : 'Scoring stocks…',
                trailing: CircleIconButton(
                  icon: _byScore
                      ? PhosphorIconsBold.sortAscending
                      : PhosphorIconsDuotone.textAa,
                  tooltip: _byScore
                      ? 'Sorted by score. Sort by name'
                      : 'Sorted by name. Sort by score',
                  onPressed: () => setState(() => _byScore = !_byScore),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                child: AppSearchField(
                  controller: _search,
                  hint: 'Search name or symbol',
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              const SizedBox(height: 12),
              AppChipBar<_Filter>(
                selected: _filter,
                onSelected: (f) => setState(() => _filter = f),
                options: [
                  ChipOption(_Filter.all, 'All ${count(_Filter.all)}'.trim()),
                  ChipOption(
                    _Filter.buy,
                    'Buy ${count(_Filter.buy)}'.trim(),
                    icon: PhosphorIconsDuotone.trendUp,
                  ),
                  ChipOption(
                    _Filter.watch,
                    'Watch ${count(_Filter.watch)}'.trim(),
                    icon: PhosphorIconsDuotone.eye,
                  ),
                  ChipOption(
                    _Filter.avoid,
                    'Avoid ${count(_Filter.avoid)}'.trim(),
                    icon: PhosphorIconsDuotone.trendDown,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: trades.when(
                  loading: () => const SingleChildScrollView(
                    padding: EdgeInsets.only(top: 8),
                    child: SkeletonList(count: 5, itemHeight: 150),
                  ),
                  error: (e, _) => ErrorStateView(
                    error: e,
                    onRetry: () => ref.invalidate(topTradesProvider),
                  ),
                  data: (data) {
                    final list = _apply(data);
                    return RefreshIndicator(
                      onRefresh: _refresh,
                      child: list.isEmpty
                          ? ListView(
                              children: const [
                                SizedBox(height: 60),
                                EmptyStateView(
                                  art: Art.searchEmpty,
                                  icon: PhosphorIconsDuotone.funnelX,
                                  title: 'No matching setups',
                                  message: 'Try another filter or search term.',
                                ),
                              ],
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.screenPadding,
                                8,
                                AppSpacing.screenPadding,
                                32,
                              ),
                              itemCount: list.length + 1,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: AppSpacing.itemGap),
                              itemBuilder: (context, i) {
                                if (i == list.length) {
                                  return const _Disclaimer();
                                }
                                return TradeCard(
                                  trade: list[i],
                                ).entrance(context, index: i);
                              },
                            ),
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

class _Disclaimer extends StatelessWidget {
  const _Disclaimer();

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        'Scores come from RSI, support and volume on hourly candles. They are '
        'educational signals, not investment advice.',
        textAlign: TextAlign.center,
        style: t.dim(t.caption),
      ),
    );
  }
}
