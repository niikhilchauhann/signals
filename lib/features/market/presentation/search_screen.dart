import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/settings/app_settings.dart';
import '/core/ui/ui.dart';
import '../domain/market_models.dart';
import '../domain/universe.dart';
import '../market_providers.dart';
import 'stock_detail_screen.dart';

class RecentSearchesNotifier extends Notifier<List<SymbolInfo>> {
  @override
  List<SymbolInfo> build() => [
    for (final m in ref.read(appSettingsProvider).recentSearches)
      SymbolInfo.fromJson(m),
  ];

  Future<void> add(SymbolInfo s) async {
    state = [s, ...state.where((x) => x.symbol != s.symbol)].take(8).toList();
    await ref.read(appSettingsProvider).setRecentSearches([
      for (final x in state) x.toJson(),
    ]);
  }

  Future<void> clear() async {
    state = const [];
    await ref.read(appSettingsProvider).setRecentSearches(const []);
  }
}

final recentSearchesProvider =
    NotifierProvider<RecentSearchesNotifier, List<SymbolInfo>>(
      RecentSearchesNotifier.new,
    );

/// Search all NSE/BSE stocks and indices.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open(SymbolInfo s) {
    ref.read(recentSearchesProvider.notifier).add(s);
    FocusScope.of(context).unfocus();
    openStock(context, info: s);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final recent = ref.watch(recentSearchesProvider);
    final searching = _query.trim().length >= 2;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  8,
                  AppSpacing.screenPadding,
                  8,
                ),
                child: Row(
                  children: [
                    CircleIconButton(
                      icon: PhosphorIconsBold.arrowLeft,
                      tooltip: 'Back',
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        autofocus: true,
                        textInputAction: TextInputAction.search,
                        textCapitalization: TextCapitalization.characters,
                        style: t.body,
                        onChanged: (v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          hintText: 'Search stocks, e.g. TCS, HDFC',
                          prefixIcon: const PhosphorIcon(
                            PhosphorIconsBold.magnifyingGlass,
                          ),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear',
                                  icon: const PhosphorIcon(PhosphorIconsBold.x),
                                  onPressed: () {
                                    _controller.clear();
                                    setState(() => _query = '');
                                  },
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: searching
                    ? ref
                          .watch(symbolSearchProvider(_query))
                          .when(
                            loading: () => const SingleChildScrollView(
                              child: SkeletonList(count: 5, itemHeight: 64),
                            ),
                            error: (e, _) => ErrorStateView(
                              error: e,
                              onRetry: () =>
                                  ref.invalidate(symbolSearchProvider(_query)),
                            ),
                            data: (hits) => hits.isEmpty
                                ? const EmptyStateView(
                                    art: Art.searchEmpty,
                                    icon: PhosphorIconsDuotone
                                        .magnifyingGlassMinus,
                                    title: 'No matches',
                                    message:
                                        'Try the NSE symbol or part of the company name.',
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(
                                      AppSpacing.screenPadding,
                                      4,
                                      AppSpacing.screenPadding,
                                      32,
                                    ),
                                    itemCount: hits.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 8),
                                    itemBuilder: (context, i) => SymbolRow(
                                      info: hits[i],
                                      onTap: () => _open(hits[i]),
                                    ).entrance(context, index: i),
                                  ),
                          )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenPadding,
                          8,
                          AppSpacing.screenPadding,
                          32,
                        ),
                        children: [
                          if (recent.isNotEmpty) ...[
                            Row(
                              children: [
                                Expanded(child: Text('Recent', style: t.title)),
                                TextButton(
                                  onPressed: () => ref
                                      .read(recentSearchesProvider.notifier)
                                      .clear(),
                                  child: const Text('Clear'),
                                ),
                              ],
                            ),
                            for (final s in recent)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: SymbolRow(
                                  info: s,
                                  onTap: () => _open(s),
                                  trailing: PhosphorIcon(
                                    PhosphorIconsDuotone.clockCounterClockwise,
                                    size: 18,
                                    color: context.palette.textDim,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 12),
                          ],
                          IconTitle(
                            PhosphorIconsDuotone.chartLineUp,
                            'Indices',
                            accent: Accent.teal,
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final s in indianIndices)
                                ActionChip(
                                  label: Text(s.name),
                                  avatar: MarketBadge(s.name, size: 22),
                                  onPressed: () => _open(s),
                                ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          IconTitle(
                            PhosphorIconsDuotone.fire,
                            'Popular stocks',
                            accent: Accent.orange,
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final s in largeCapUniverse.take(12))
                                ActionChip(
                                  avatar: StockLogo(s.ticker, size: 22),
                                  label: Text(s.ticker),
                                  onPressed: () => _open(s),
                                ),
                            ],
                          ),
                          const SizedBox(height: 28),
                          Center(
                            child: Column(
                              children: [
                                const AppLottie(Art.investor, size: 180),
                                const SizedBox(height: 8),
                                Text(
                                  'Search by company name or ticker',
                                  style: t.titleSmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Every NSE and BSE stock, with charts,'
                                  ' news and a plain-language technical read.',
                                  textAlign: TextAlign.center,
                                  style: t.dim(t.bodySmall),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A symbol row in search results and lists.
class SymbolRow extends StatelessWidget {
  final SymbolInfo info;
  final VoidCallback onTap;
  final IconData? icon;
  final Widget? trailing;

  const SymbolRow({
    super.key,
    required this.info,
    required this.onTap,
    this.icon,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          if (icon != null)
            IconTile(icon: icon!, color: p.textDim)
          else if (info.isIndex)
            MarketBadge(info.name, size: 40)
          else
            StockLogo(info.ticker, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(info.ticker, style: t.titleSmall),
                Text(
                  [
                    info.name,
                    info.exchange,
                    if (info.sector != null) info.sector!,
                  ].join('  ·  '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.dim(t.caption),
                ),
              ],
            ),
          ),
          trailing ??
              PhosphorIcon(PhosphorIconsBold.caretRight, color: p.textDim),
        ],
      ),
    );
  }
}
