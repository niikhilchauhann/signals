import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '/features/market/domain/market_hours.dart';
import '/features/market/domain/market_models.dart';
import '/features/market/market_providers.dart';
import '../domain/paper_trading.dart';
import '../portfolio_providers.dart';

/// Opens the paper order ticket for [info] at [price].
Future<void> showOrderTicket(
  BuildContext context, {
  required SymbolInfo info,
  required double price,
  Side side = Side.buy,
  Product? product,
  int? quantity,
}) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _OrderTicket(
    info: info,
    price: price,
    side: side,
    product: product,
    quantity: quantity,
  ),
);

const tradeReasons = [
  'Breakout',
  'Pullback',
  'Trend',
  'Reversal',
  'News',
  'Long-term',
];

class _OrderTicket extends ConsumerStatefulWidget {
  final SymbolInfo info;
  final double price;
  final Side side;
  final Product? product;
  final int? quantity;

  const _OrderTicket({
    required this.info,
    required this.price,
    required this.side,
    this.product,
    this.quantity,
  });

  @override
  ConsumerState<_OrderTicket> createState() => _OrderTicketState();
}

class _OrderTicketState extends ConsumerState<_OrderTicket> {
  late Side _side = widget.side;
  late Product _product = widget.product ?? Product.delivery;
  OrderType _type = OrderType.market;
  late final _qty = TextEditingController(text: '${widget.quantity ?? 1}');
  late final _price = TextEditingController(
    text: widget.price.toStringAsFixed(2),
  );
  String? _reason;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _qty.dispose();
    _price.dispose();
    super.dispose();
  }

  int get _quantity => int.tryParse(_qty.text) ?? 0;
  double? get _enteredPrice => double.tryParse(_price.text);

  double get _estPrice =>
      _type == OrderType.market ? widget.price : (_enteredPrice ?? 0);

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final now = ref.read(clockProvider)();
    final order = PaperOrder(
      id: 'o${now.microsecondsSinceEpoch}',
      symbol: widget.info.symbol,
      name: widget.info.name,
      side: _side,
      type: _type,
      product: _product,
      quantity: _quantity,
      limitPrice: _type == OrderType.limit ? _enteredPrice : null,
      triggerPrice: _type == OrderType.stopLoss ? _enteredPrice : null,
      createdAt: now,
      reason: _reason,
    );
    String? error;
    try {
      error = await ref.read(paperAccountProvider.notifier).place(order);
    } catch (e) {
      error = AppException.from(e, source: 'Yahoo Finance').message;
    }
    if (!mounted) return;
    if (error != null) {
      Haptics.heavy();
      setState(() {
        _busy = false;
        _error = error;
      });
      return;
    }
    Haptics.success();
    final filled = ref
        .read(paperAccountProvider)
        .orders
        .firstWhere((o) => o.id == order.id);
    final navigator = Navigator.of(context);
    navigator.pop();
    final executed = filled.status == OrderStatus.executed;
    showCelebration(
      navigator.context,
      title: executed
          ? '${_side == Side.buy ? 'Bought' : 'Sold'} ${widget.info.ticker}'
          : 'Order placed',
      message: executed
          ? '$_quantity ${_quantity == 1 ? 'share' : 'shares'} at ${Fmt.price(filled.fillPrice)}. '
                'Paper trade: no real money moved.'
          : '${_type.label} order placed. It fills when the price '
                'reaches ${Fmt.price(_enteredPrice)}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final account = ref.watch(paperAccountProvider);
    final held =
        account
            .positions[positionKey(widget.info.symbol, _product)]
            ?.quantity ??
        0;
    final value = _estPrice * _quantity;
    final need = _product == Product.intraday
        ? value * PaperAccount.intradayMargin
        : value;
    final charges = Charges.estimate(
      side: _side,
      product: _product,
      value: value,
    );
    final color = _side == Side.buy ? p.gain : p.loss;
    final affordable = _estPrice <= 0
        ? 0
        : (account.cash *
                  0.997 /
                  (_estPrice *
                      (_product == Product.intraday
                          ? PaperAccount.intradayMargin
                          : 1)))
              .floor();
    final open = MarketHours.isOpen(ref.read(clockProvider)());

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.info.ticker, style: t.headline),
                      Text(
                        'Last price ${Fmt.price(widget.price)}',
                        style: t.dim(t.bodySmall),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: p.tint(p.warn),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    'PAPER TRADE',
                    style: t.caption.copyWith(
                      color: p.warn,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _Segmented<Side>(
              value: _side,
              onChanged: (s) => setState(() => _side = s),
              options: [(Side.buy, 'Buy', p.gain), (Side.sell, 'Sell', p.loss)],
            ),
            const SizedBox(height: 14),
            Text('Product', style: t.dim(t.label)),
            const SizedBox(height: 6),
            AppChipBar<Product>(
              padding: EdgeInsets.zero,
              selected: _product,
              onSelected: (x) => setState(() => _product = x),
              options: const [
                ChipOption(Product.delivery, 'Delivery (hold)'),
                ChipOption(Product.intraday, 'Intraday (5x)'),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _product == Product.delivery
                  ? 'Pay the full amount and hold as long as you like.'
                  : 'Uses 20% margin. Positions close automatically at 3:20 pm.',
              style: t.dim(t.caption),
            ),
            const SizedBox(height: 14),
            Text('Order type', style: t.dim(t.label)),
            const SizedBox(height: 6),
            AppChipBar<OrderType>(
              padding: EdgeInsets.zero,
              selected: _type,
              onSelected: (x) => setState(() {
                _type = x;
                _price.text = widget.price.toStringAsFixed(2);
              }),
              options: [
                for (final x in OrderType.values) ChipOption(x, x.label),
              ],
            ),
            const SizedBox(height: 6),
            Text(switch (_type) {
              OrderType.market => 'Fills now at the best available price.',
              OrderType.limit =>
                _side == Side.buy
                    ? 'Fills only at your price or lower.'
                    : 'Fills only at your price or higher.',
              OrderType.stopLoss =>
                _side == Side.sell
                    ? 'Sells at market if the price falls to the trigger. '
                          'Use it to cap a loss.'
                    : 'Buys at market if the price rises to the trigger.',
            }, style: t.dim(t.caption)),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _NumberField(
                    label: 'Quantity',
                    controller: _qty,
                    integer: true,
                    onChanged: () => setState(() {}),
                  ),
                ),
                if (_type != OrderType.market) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: _NumberField(
                      label: _type == OrderType.limit
                          ? 'Limit price'
                          : 'Trigger price',
                      controller: _price,
                      onChanged: () => setState(() {}),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final n in [1, 10, 50])
                  ActionChip(
                    label: Text('$n'),
                    onPressed: () => setState(() => _qty.text = '$n'),
                  ),
                if (_side == Side.buy && affordable > 0)
                  ActionChip(
                    label: Text('Max $affordable'),
                    onPressed: () => setState(() => _qty.text = '$affordable'),
                  ),
                if (_side == Side.sell && held > 0)
                  ActionChip(
                    label: Text('All $held'),
                    onPressed: () => setState(() => _qty.text = '$held'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Why this trade? (for your journal)', style: t.dim(t.label)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in tradeReasons)
                  ChoiceChip(
                    label: Text(r),
                    selected: _reason == r,
                    onSelected: (v) => setState(() => _reason = v ? r : null),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  _Line('Order value', Fmt.price(value)),
                  _Line(
                    _product == Product.intraday
                        ? 'Margin needed (20%)'
                        : 'Amount needed',
                    Fmt.price(
                      _side == Side.sell && _product == Product.delivery
                          ? 0
                          : need,
                    ),
                  ),
                  _Line('Charges (estimate)', Fmt.price(charges)),
                  _Line('Available funds', Fmt.price(account.cash)),
                ],
              ),
            ),
            if (!open) ...[
              const SizedBox(height: 10),
              Text(
                'The market is closed, so market orders fill at the last '
                'traded price. Real brokers would queue them for the next '
                'session.',
                style: t.dim(t.caption),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: t.bodySmall.copyWith(color: p.loss)),
            ],
            const SizedBox(height: 16),
            _PlaceButton(
              label:
                  '${_side == Side.buy ? 'Buy' : 'Sell'} $_quantity '
                  '${widget.info.ticker}',
              color: color,
              busy: _busy,
              onPressed: _quantity > 0 ? _submit : null,
            ),
            const SizedBox(height: 8),
            Text(
              'Virtual money only. No real order is sent to any exchange.',
              style: t.dim(t.caption),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _Segmented<T> extends StatelessWidget {
  final T value;
  final ValueChanged<T> onChanged;
  final List<(T, String, Color)> options;

  const _Segmented({
    required this.value,
    required this.onChanged,
    required this.options,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.surfaceHi,
        borderRadius: BorderRadius.circular(AppRadius.button),
      ),
      child: Row(
        children: [
          for (final (v, label, color) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: v == value,
                child: GestureDetector(
                  onTap: () {
                    Haptics.tap();
                    onChanged(v);
                  },
                  child: AnimatedContainer(
                    duration: Motion.of(context, Motion.fast),
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: v == value ? color : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                    child: Text(
                      label,
                      style: t.titleSmall.copyWith(
                        color: v == value ? p.bg : p.textDim,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool integer;
  final VoidCallback onChanged;

  const _NumberField({
    required this.label,
    required this.controller,
    required this.onChanged,
    this.integer = false,
  });

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    keyboardType: TextInputType.numberWithOptions(decimal: !integer),
    inputFormatters: [
      FilteringTextInputFormatter.allow(
        integer ? RegExp(r'[0-9]') : RegExp(r'[0-9.]'),
      ),
    ],
    decoration: InputDecoration(labelText: label),
    onChanged: (_) => onChanged(),
  );
}

class _Line extends StatelessWidget {
  final String label;
  final String value;

  const _Line(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: t.dim(t.bodySmall))),
          Text(value, style: t.numSmall),
        ],
      ),
    );
  }
}

class _PlaceButton extends StatelessWidget {
  final String label;
  final Color color;
  final bool busy;
  final VoidCallback? onPressed;

  const _PlaceButton({
    required this.label,
    required this.color,
    required this.busy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final enabled = onPressed != null && !busy;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: PressableScale(
        onTap: enabled ? onPressed : null,
        child: AnimatedOpacity(
          opacity: enabled ? 1 : 0.5,
          duration: Motion.of(context, Motion.fast),
          child: Container(
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadius.button),
              boxShadow: [
                BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 16),
              ],
            ),
            child: busy
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: p.bg,
                    ),
                  )
                : Text(label, style: t.title.copyWith(color: p.bg)),
          ),
        ),
      ),
    );
  }
}
