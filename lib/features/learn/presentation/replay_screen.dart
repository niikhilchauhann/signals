import '/core/ui/phosphor_icons.dart';
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import '/core/ui/ui.dart';
import '/features/market/domain/market_hours.dart';
import '/features/market/domain/market_models.dart';
import '/features/market/domain/universe.dart';
import '/features/market/market_providers.dart';
import '/features/market/presentation/widgets/candle_chart.dart';
import '../domain/replay.dart';
import '../learn_providers.dart';

/// Market replay: a real past trading day revealed one 5-minute candle at a
/// time, traded with ₹1,00,000 of virtual money.
class ReplayScreen extends ConsumerStatefulWidget {
  const ReplayScreen({super.key});

  @override
  ConsumerState<ReplayScreen> createState() => _ReplayScreenState();
}

class _ReplayScreenState extends ConsumerState<ReplayScreen> {
  static const _startCandles = 6; // The first half hour is shown.
  static const _speeds = [1, 2, 4];

  final _rng = Random();
  late SymbolInfo _stock = _randomStock();
  List<Candle>? _session;
  int _revealed = _startCandles;
  PaperBook _book = const PaperBook();
  Timer? _timer;
  int _speed = 1;
  bool _finished = false;

  SymbolInfo _randomStock() =>
      largeCapUniverse[_rng.nextInt(largeCapUniverse.length)];

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _reset({bool newStock = false}) {
    _timer?.cancel();
    setState(() {
      _timer = null;
      if (newStock) _stock = _randomStock();
      _session = null;
      _revealed = _startCandles;
      _book = const PaperBook();
      _finished = false;
    });
  }

  void _pickSession(List<Candle> candles) {
    final now = ref.read(clockProvider)();
    final sessions = replayableSessions(candles, now);
    if (sessions.isEmpty) return;
    _session = sessions[_rng.nextInt(sessions.length)];
  }

  double get _price => _session![_revealed - 1].close;

  void _step() {
    final s = _session;
    if (s == null || _finished) return;
    if (_revealed >= s.length) {
      _finish();
      return;
    }
    setState(() => _revealed++);
    if (_revealed >= s.length) _finish();
  }

  void _togglePlay() {
    Haptics.tap();
    if (_timer != null) {
      _timer!.cancel();
      setState(() => _timer = null);
      return;
    }
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() {
      _timer = Timer.periodic(
        Duration(milliseconds: 700 ~/ _speed),
        (_) => _step(),
      );
    });
  }

  void _cycleSpeed() {
    Haptics.tap();
    setState(() => _speed = _speeds[(_speeds.indexOf(_speed) + 1) % 3]);
    if (_timer != null) _startTimer();
  }

  void _trade(PaperBook Function(PaperBook) action) {
    Haptics.success();
    setState(() => _book = action(_book));
  }

  Future<void> _finish() async {
    _timer?.cancel();
    final s = _session!;
    // Intraday positions are squared off at the close.
    final closed = _book.exit(s.last.close);
    setState(() {
      _timer = null;
      _revealed = s.length;
      _book = closed;
      _finished = true;
    });
    await ref
        .read(learnProgressProvider.notifier)
        .recordReplay(closed.realized);
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(replayCandlesProvider(_stock.symbol));

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              PageHeader(
                title: 'Market replay',
                subtitle: _stock.name,
                trailing: CircleIconButton(
                  icon: PhosphorIconsBold.shuffle,
                  tooltip: 'Another stock',
                  onPressed: () => _reset(newStock: true),
                ),
              ),
              Expanded(
                child: data.when(
                  loading: () => const SkeletonList(),
                  error: (e, _) => ErrorStateView(
                    error: e,
                    onRetry: () =>
                        ref.invalidate(replayCandlesProvider(_stock.symbol)),
                  ),
                  data: (candles) {
                    if (_session == null) _pickSession(candles);
                    if (_session == null) {
                      return EmptyStateView(
                        art: Art.candles,
                        icon: PhosphorIconsDuotone.clockCountdown,
                        title: 'No full trading day found',
                        message: 'Try another stock.',
                        actionLabel: 'Shuffle',
                        onAction: () => _reset(newStock: true),
                      );
                    }
                    return _body(context, _session!);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, List<Candle> session) {
    final p = context.palette;
    final t = context.type;
    final visible = session.sublist(0, _revealed);
    final current = visible.last;
    final open = session.first.open;
    final change = (current.close - open) / open * 100;
    final pnl = _book.pnl(_price);
    final day = DateFormat(
      'EEE d MMM yyyy',
    ).format(MarketHours.toIst(session.first.time));
    final clock = DateFormat('h:mm a').format(MarketHours.toIst(current.time));

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        4,
        AppSpacing.screenPadding,
        40,
      ),
      children: [
        Row(
          children: [
            PhosphorIcon(
              PhosphorIconsDuotone.clockCounterClockwise,
              size: 16,
              color: p.textDim,
            ),
            const SizedBox(width: 6),
            Text('$day · $clock', style: t.dim(t.label)),
            const Spacer(),
            Text(
              '${(_revealed / session.length * 100).round()}% of day',
              style: t.dim(t.caption),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(Fmt.price(current.close), style: t.numLarge),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: ChangePill(change),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AppCard(
          padding: const EdgeInsets.fromLTRB(8, 12, 4, 8),
          child: CandleChart(
            candles: visible,
            intraday: true,
            minSlots: session.length,
            animate: false,
            overlays: const {ChartOverlay.vwap},
            height: 260,
          ),
        ),
        const SizedBox(height: 12),
        if (_finished)
          _Summary(
            book: _book,
            holdPercent: (session.last.close - open) / open * 100,
            onNewDay: () => _reset(),
            onNewStock: () => _reset(newStock: true),
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: SoftButton(
                  label: _timer == null ? 'Play' : 'Pause',
                  icon: _timer == null
                      ? PhosphorIconsFill.play
                      : PhosphorIconsFill.pause,
                  onPressed: _togglePlay,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 64,
                child: SoftButton(label: '${_speed}x', onPressed: _cycleSpeed),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SoftButton(
                  label: 'Next',
                  icon: PhosphorIconsFill.skipForward,
                  onPressed: _timer == null ? _step : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Position(book: _book, price: _price, pnl: pnl),
          const SizedBox(height: 12),
          if (_book.flat)
            Row(
              children: [
                Expanded(
                  child: _TradeButton(
                    label: 'Buy',
                    color: p.gain,
                    icon: PhosphorIconsBold.arrowUpRight,
                    onPressed: () => _trade((b) => b.buy(_price)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _TradeButton(
                    label: 'Sell short',
                    color: p.loss,
                    icon: PhosphorIconsBold.arrowDownRight,
                    onPressed: () => _trade((b) => b.short(_price)),
                  ),
                ),
              ],
            )
          else
            _TradeButton(
              label: 'Exit at ${Fmt.price(_price)}',
              color: p.primaryText,
              icon: PhosphorIconsDuotone.signOut,
              onPressed: () => _trade((b) => b.exit(_price)),
            ),
          const SizedBox(height: 10),
          SoftButton(
            label: 'Skip to the close',
            icon: PhosphorIconsFill.fastForward,
            onPressed: _finish,
          ),
        ],
        const SizedBox(height: 16),
        Text(
          'Practice with virtual money on real past prices. Charges and '
          'slippage are ignored. Open positions are squared off at the close.',
          style: t.dim(t.caption),
        ),
      ],
    );
  }
}

class _Position extends StatelessWidget {
  final PaperBook book;
  final double price;
  final double pnl;

  const _Position({required this.book, required this.price, required this.pnl});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.flat
                      ? 'No open position'
                      : '${book.long ? 'Long' : 'Short'} '
                            '${book.quantity.abs()} @ ${Fmt.price(book.entryPrice)}',
                  style: t.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Buying power ${Fmt.price(book.buyingPower)} · '
                  '${book.trades.length} trade${book.trades.length == 1 ? '' : 's'}',
                  style: t.dim(t.caption),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('Day P&L', style: t.dim(t.caption)),
              Text(
                _signed(pnl),
                style: t.num.copyWith(color: p.changeColor(pnl)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TradeButton extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback onPressed;

  const _TradeButton({
    required this.label,
    required this.color,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final p = context.palette;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: PressableScale(
        onTap: onPressed,
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.tint(color),
            borderRadius: BorderRadius.circular(AppRadius.button),
            border: Border.all(color: color.withValues(alpha: 0.6)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PhosphorIcon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(label, style: t.titleSmall.copyWith(color: color)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  final PaperBook book;
  final double holdPercent;
  final VoidCallback onNewDay;
  final VoidCallback onNewStock;

  const _Summary({
    required this.book,
    required this.holdPercent,
    required this.onNewDay,
    required this.onNewStock,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final pnl = book.realized;
    final wins = book.trades.where((x) => x.pnl > 0).length;
    final color = p.changeColor(pnl);

    return AppCard(
      gradientBorder: true,
      glow: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTitle(
            PhosphorIconsDuotone.trophy,
            'Day complete',
            accent: Accent.amber,
          ),
          const SizedBox(height: 12),
          Text(
            _signed(pnl),
            style: t.numLarge.copyWith(color: color),
          ).animate().scale(
            begin: const Offset(0.7, 0.7),
            duration: Motion.of(context, Motion.slow),
            curve: Motion.spring,
          ),
          Text(
            '${Fmt.percent(pnl / PaperBook.startingCash * 100)} on ₹1,00,000',
            style: t.dim(t.bodySmall),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'Trades',
                  value: '${book.trades.length}',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  label: 'Winners',
                  value: book.trades.isEmpty ? '—' : '$wins',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                  label: 'Stock moved',
                  value: Fmt.percent(holdPercent),
                  color: p.changeColor(holdPercent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            book.trades.isEmpty
                ? 'You sat this day out. Doing nothing is a valid trade too.'
                : pnl > 0
                ? 'Profitable day. Ask yourself: was it the plan, or luck?'
                : 'A losing day. Check whether you followed a stop loss.',
            style: t.dim(t.bodySmall),
          ),
          const SizedBox(height: 16),
          GradientButton(
            label: 'Replay another day',
            icon: PhosphorIconsBold.arrowCounterClockwise,
            onPressed: onNewDay,
          ),
          const SizedBox(height: 10),
          SoftButton(
            label: 'Try a different stock',
            icon: PhosphorIconsBold.shuffle,
            onPressed: onNewStock,
          ),
        ],
      ),
    );
  }
}

/// Rupees with a + or − sign, and no sign for zero.
String _signed(double v) {
  final r = (v * 100).round() / 100;
  if (r == 0) return Fmt.price(0);
  return '${r > 0 ? '+' : '−'}${Fmt.price(r.abs())}';
}
