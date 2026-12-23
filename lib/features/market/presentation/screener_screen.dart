import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '../domain/technical_analysis.dart';
import '../market_providers.dart';
import 'widgets/technical_widgets.dart';
import 'widgets/universe_widgets.dart';

const _custom = 'custom';

/// Preset scans and a custom filter builder over the 50-stock universe.
class ScreenerScreen extends ConsumerStatefulWidget {
  final String? initialScanId;

  const ScreenerScreen({super.key, this.initialScanId});

  @override
  ConsumerState<ScreenerScreen> createState() => _ScreenerScreenState();
}

class _ScreenerScreenState extends ConsumerState<ScreenerScreen> {
  late String _selected = widget.initialScanId ?? presetScans.first.id;
  CustomFilter _filter = const CustomFilter(rsiMin: 30, rsiMax: 70);

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final summaries = ref.watch(universeSummariesProvider);
    final backtests = ref.watch(backtestsProvider).value;
    final scan = presetScans.where((s) => s.id == _selected).firstOrNull;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              const PageHeader(
                title: 'Screener',
                subtitle: '50 large-cap NSE stocks, daily candles',
              ),
              AppChipBar<String>(
                selected: _selected,
                onSelected: (id) => setState(() => _selected = id),
                options: [
                  const ChipOption(
                    _custom,
                    'Custom',
                    icon: PhosphorIconsDuotone.slidersHorizontal,
                  ),
                  for (final s in presetScans) ChipOption(s.id, s.title),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: summaries.when(
                  loading: () => const SingleChildScrollView(
                    child: SkeletonList(count: 6, itemHeight: 70),
                  ),
                  error: (e, _) => ErrorStateView(
                    error: e,
                    onRetry: () => ref.invalidate(universeProvider),
                  ),
                  data: (list) {
                    final results = scan != null
                        ? list.where((s) => scan.matchesNow(s.series)).toList()
                        : list.where((s) => _filter.matches(s.series)).toList();
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenPadding,
                        8,
                        AppSpacing.screenPadding,
                        32,
                      ),
                      children: [
                        if (scan != null)
                          _ScanBanner(
                            scan: scan,
                            backtest: backtests?[scan.id],
                          ),
                        if (scan == null)
                          _FilterPanel(
                            filter: _filter,
                            onChanged: (f) => setState(() => _filter = f),
                          ),
                        const SizedBox(height: 16),
                        Text(
                          '${results.length} of ${list.length} stocks match',
                          style: t.dim(t.label),
                        ),
                        const SizedBox(height: 10),
                        if (results.isEmpty)
                          const EmptyStateView(
                            art: Art.searchEmpty,
                            icon: PhosphorIconsDuotone.funnelX,
                            title: 'No matches today',
                            message:
                                'Nothing passes this screen right now. Try another one.',
                          ),
                        for (final (i, s) in results.indexed)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: UniverseRow(
                              summary: s,
                            ).entrance(context, index: i),
                          ),
                      ],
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

class _ScanBanner extends StatelessWidget {
  final Scan scan;
  final BacktestResult? backtest;

  const _ScanBanner({required this.scan, required this.backtest});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final color = biasColor(context, scan.bias);
    final bt = backtest;
    final rate = bt?.hitRate;
    return AppCard(
      glow: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(scan.title, style: t.title)),
              SignalBadge(
                label: biasLabel(scan.bias),
                kind: signalKindOf(scan.bias),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(scan.description, style: t.dim(t.bodySmall)),
          const SizedBox(height: 14),
          if (bt == null)
            Text(
              'Checking how this scan did historically…',
              style: t.dim(t.caption),
            )
          else if (rate == null)
            Text(
              'Too few past signals to measure a hit rate.',
              style: t.dim(t.caption),
            )
          else ...[
            Row(
              children: [
                Text(
                  '${(rate * 100).round()}%',
                  style: t.numLarge.copyWith(color: color),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'of ${bt.signals} past signals moved the expected way within '
                    '${bt.horizonDays} trading days. Average move ${Fmt.percent(bt.averageReturnPercent)}.',
                    style: t.dim(t.caption),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: rate,
                minHeight: 6,
                color: color,
                backgroundColor: p.surfaceHi,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              scan.bias == Bias.neutral
                  ? 'For this neutral scan, "expected way" means up.'
                  : 'Measured on these 50 stocks over the last 2 years. Past results do not guarantee future ones.',
              style: t.dim(t.caption),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterPanel extends StatelessWidget {
  final CustomFilter filter;
  final ValueChanged<CustomFilter> onChanged;

  const _FilterPanel({required this.filter, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    Widget label(String text, String value) => Row(
      children: [
        Expanded(child: Text(text, style: t.label)),
        Text(value, style: t.numSmall),
      ],
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTitle(
            PhosphorIconsDuotone.funnel,
            'Build your screen',
            accent: Accent.blue,
          ),
          const SizedBox(height: 12),
          label(
            'RSI (14)',
            '${filter.rsiMin.round()} – ${filter.rsiMax.round()}',
          ),
          RangeSlider(
            values: RangeValues(filter.rsiMin, filter.rsiMax),
            max: 100,
            divisions: 20,
            onChanged: (v) =>
                onChanged(filter.copyWith(rsiMin: v.start, rsiMax: v.end)),
          ),
          label(
            'Day change',
            '${Fmt.percent(filter.minChangePercent, digits: 0)} to ${Fmt.percent(filter.maxChangePercent, digits: 0)}',
          ),
          RangeSlider(
            values: RangeValues(
              filter.minChangePercent,
              filter.maxChangePercent,
            ),
            min: -20,
            max: 20,
            divisions: 40,
            onChanged: (v) => onChanged(
              filter.copyWith(
                minChangePercent: v.start,
                maxChangePercent: v.end,
              ),
            ),
          ),
          label(
            'Volume vs 20-day average',
            filter.minVolumeMultiple == 0
                ? 'Any'
                : '≥ ${filter.minVolumeMultiple.toStringAsFixed(1)}×',
          ),
          Slider(
            value: filter.minVolumeMultiple,
            max: 3,
            divisions: 6,
            onChanged: (v) => onChanged(filter.copyWith(minVolumeMultiple: v)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Above 50-day average', style: t.body),
            value: filter.aboveEma50,
            onChanged: (v) => onChanged(filter.copyWith(aboveEma50: v)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Above 200-day average', style: t.body),
            value: filter.aboveEma200,
            onChanged: (v) => onChanged(filter.copyWith(aboveEma200: v)),
          ),
        ],
      ),
    );
  }
}
