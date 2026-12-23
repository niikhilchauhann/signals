import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/notifications.dart';
import '/core/ui/ui.dart';
import '/features/market/domain/market_models.dart';
import '/features/market/market_providers.dart';
import '/features/market/presentation/stock_detail_screen.dart';
import '/features/portfolio/portfolio_providers.dart';
import '../domain/alerts.dart';

/// Opens the "new alert" sheet for [info], prefilled around [price].
Future<void> showAlertSheet(
  BuildContext context, {
  required SymbolInfo info,
  required double price,
}) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _AlertSheet(info: info, price: price),
);

class _AlertSheet extends ConsumerStatefulWidget {
  final SymbolInfo info;
  final double price;

  const _AlertSheet({required this.info, required this.price});

  @override
  ConsumerState<_AlertSheet> createState() => _AlertSheetState();
}

class _AlertSheetState extends ConsumerState<_AlertSheet> {
  AlertKind _kind = AlertKind.above;
  late final _value = TextEditingController(text: _suggest(AlertKind.above));

  String _suggest(AlertKind k) => switch (k) {
    AlertKind.above => (widget.price * 1.02).toStringAsFixed(2),
    AlertKind.below => (widget.price * 0.98).toStringAsFixed(2),
    _ => '2',
  };

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final v = double.tryParse(_value.text);
    if (v == null || v <= 0) return;
    final now = ref.read(clockProvider)();
    await ref
        .read(alertsProvider.notifier)
        .add(
          PriceAlert(
            id: 'a${now.microsecondsSinceEpoch}',
            symbol: widget.info.symbol,
            name: widget.info.name,
            kind: _kind,
            value: v,
            createdAt: now,
          ),
        );
    // Ask once for notification permission (Android 13+).
    await ref.read(notificationsProvider).requestPermission();
    Haptics.success();
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Alert set. You\'ll be notified while Signals is running.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('New alert · ${widget.info.ticker}', style: t.headline),
            Text('Now ${Fmt.price(widget.price)}', style: t.dim(t.bodySmall)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in AlertKind.values)
                  ChoiceChip(
                    label: Text(k.label),
                    selected: _kind == k,
                    onSelected: (_) => setState(() {
                      _kind = k;
                      _value.text = _suggest(k);
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _value,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: InputDecoration(
                labelText: _kind.isPercent ? 'Percent' : 'Price (₹)',
                suffixText: _kind.isPercent ? '%' : null,
              ),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 20),
            GradientButton(
              label: 'Set alert',
              icon: PhosphorIconsDuotone.bellRinging,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}

/// Active alerts and the inbox of alerts that have fired.
class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({super.key});

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> {
  @override
  void initState() {
    super.initState();
    // Opening the inbox marks fired alerts as read.
    Future.microtask(() => ref.read(alertsProvider.notifier).markAllRead());
  }

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final alerts = ref.watch(alertsProvider);
    final active = alerts.where((a) => a.active).toList();
    final fired = alerts.where((a) => !a.active).toList();

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              const PageHeader(
                title: 'Alerts',
                subtitle: 'Price alerts and what has triggered',
              ),
              Expanded(
                child: alerts.isEmpty
                    ? const EmptyStateView(
                        art: Art.bell,
                        icon: PhosphorIconsDuotone.bell,
                        title: 'No alerts yet',
                        message:
                            'Open any stock and tap the bell to be told when '
                            'it reaches your price.',
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenPadding,
                          8,
                          AppSpacing.screenPadding,
                          40,
                        ),
                        children: [
                          if (active.isNotEmpty) ...[
                            SectionHeader(
                              icon: PhosphorIconsDuotone.eye,
                              accent: Accent.blue,
                              title: 'Watching',
                              subtitle:
                                  '${active.length} active · checked every '
                                  '30 s in market hours while the app runs',
                            ),
                            const SizedBox(height: 10),
                            for (final (i, a) in active.indexed)
                              _AlertTile(alert: a).entrance(context, index: i),
                            const SizedBox(height: AppSpacing.sectionGap),
                          ],
                          if (fired.isNotEmpty) ...[
                            const SectionHeader(
                              icon: PhosphorIconsDuotone.bellRinging,
                              accent: Accent.orange,
                              title: 'Triggered',
                            ),
                            const SizedBox(height: 10),
                            for (final (i, a) in fired.indexed)
                              _AlertTile(alert: a).entrance(context, index: i),
                          ],
                          const SizedBox(height: 12),
                          Text(
                            'Alerts run on this phone while Signals is open or '
                            'in the background. Swipe an alert to delete it.',
                            style: t.dim(t.caption),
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

class _AlertTile extends ConsumerWidget {
  final PriceAlert alert;

  const _AlertTile({required this.alert});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.type;
    final a = alert;
    final color = a.active
        ? p.primaryText
        : (a.kind == AlertKind.above || a.kind == AlertKind.moveUp
              ? p.gain
              : p.loss);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey(a.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            color: p.tint(p.loss),
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: PhosphorIcon(PhosphorIconsRegular.trash, color: p.loss),
        ),
        onDismissed: (_) => ref.read(alertsProvider.notifier).remove(a.id),
        child: AppCard(
          onTap: () => openStock(context, symbol: a.symbol),
          child: Row(
            children: [
              IconTile(
                icon: a.active
                    ? PhosphorIconsRegular.bellRinging
                    : PhosphorIconsDuotone.bell,
                color: color,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(displayTicker(a.symbol), style: t.titleSmall),
                    Text(a.describe(Fmt.price), style: t.dim(t.bodySmall)),
                    if (!a.active)
                      Text(
                        'Triggered at ${Fmt.price(a.triggeredPrice)} · '
                        '${Fmt.relative(a.triggeredAt!)}',
                        style: t.caption.copyWith(color: color),
                      ),
                  ],
                ),
              ),
              PhosphorIcon(PhosphorIconsBold.caretRight, color: p.textDim),
            ],
          ),
        ),
      ),
    );
  }
}
