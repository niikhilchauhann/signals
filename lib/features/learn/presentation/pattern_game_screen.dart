import '/core/ui/phosphor_icons.dart';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '/features/discover/discover_repository.dart';
import '/features/discover/learn_charts_screen.dart';
import '../domain/learning.dart';
import '../learn_providers.dart';

/// "Spot the pattern": name ten chart and candlestick patterns from their
/// shape alone.
class PatternGameScreen extends ConsumerStatefulWidget {
  const PatternGameScreen({super.key});

  @override
  ConsumerState<PatternGameScreen> createState() => _PatternGameScreenState();
}

class _PatternGameScreenState extends ConsumerState<PatternGameScreen> {
  static const _rounds = 10;
  late List<GameRound<PatternModel>> _game;
  int _index = 0;
  PatternModel? _picked;
  int _hits = 0;
  int _combo = 0;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _newGame();
  }

  void _newGame() {
    final all = [
      ...ref.read(chartPatternsProvider),
      ...ref.read(candlestickPatternsProvider),
    ];
    bool isChart(PatternModel m) => m.chartPoints != null;
    _game = buildRounds(
      all,
      Random(),
      count: _rounds,
      sameKind: (a, b) => isChart(a) == isChart(b),
    );
    _index = 0;
    _picked = null;
    _hits = 0;
    _combo = 0;
    _finished = false;
  }

  void _pick(PatternModel m) {
    if (_picked != null) return;
    final right = m.id == _game[_index].answer.id;
    right ? Haptics.success() : Haptics.heavy();
    setState(() {
      _picked = m;
      if (right) {
        _hits++;
        _combo++;
      } else {
        _combo = 0;
      }
    });
  }

  Future<void> _next() async {
    if (_index < _game.length - 1) {
      setState(() {
        _index++;
        _picked = null;
      });
      return;
    }
    await ref.read(learnProgressProvider.notifier).recordGame(_hits);
    if (mounted) setState(() => _finished = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              const PageHeader(
                title: 'Spot the pattern',
                subtitle: 'Name each pattern from its shape',
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: Motion.of(context, Motion.slow),
                  child: _finished ? _summary(context) : _round(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _round(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final round = _game[_index];
    final answered = _picked != null;
    final right = _picked?.id == round.answer.id;

    return ListView(
      key: ValueKey(_index),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        8,
        AppSpacing.screenPadding,
        32,
      ),
      children: [
        Row(
          children: [
            Text(
              'ROUND ${_index + 1}/${_game.length}',
              style: t.label.copyWith(color: p.primaryText, letterSpacing: 1.2),
            ),
            const Spacer(),
            if (_combo >= 2)
              Text(
                    '🔥 $_combo in a row',
                    style: t.label.copyWith(color: p.warn),
                  )
                  .animate(key: ValueKey(_combo))
                  .scale(
                    begin: const Offset(1.3, 1.3),
                    duration: Motion.of(context, Motion.medium),
                  ),
            const SizedBox(width: 12),
            PhosphorIcon(PhosphorIconsFill.star, size: 18, color: p.warn),
            const SizedBox(width: 4),
            Text('$_hits', style: t.num),
          ],
        ),
        const SizedBox(height: 12),
        AppCard(
          radius: AppRadius.cardLarge,
          glow: answered ? (right ? p.gain : p.loss) : p.primary,
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            height: 190,
            child: Semantics(
              label: 'Pattern to identify',
              child: PatternVisual(
                pattern: round.answer,
                lineColor: answered ? null : p.accent,
              ),
            ),
          ),
        ).entrance(context),
        const SizedBox(height: 16),
        Text('Which pattern is this?', style: t.title),
        const SizedBox(height: 12),
        for (final (i, option) in round.options.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _Choice(
              label: option.title,
              state: !answered
                  ? null
                  : option.id == round.answer.id
                  ? true
                  : option.id == _picked!.id
                  ? false
                  : null,
              faded:
                  answered &&
                  option.id != round.answer.id &&
                  option.id != _picked!.id,
              onTap: () => _pick(option),
            ).entrance(context, index: i + 1),
          ),
        if (answered) ...[
          const SizedBox(height: 4),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(round.answer.title, style: t.titleSmall),
                    ),
                    SignalBadge(
                      label: round.answer.direction.name,
                      kind: switch (round.answer.direction) {
                        TrendDirection.bullish => SignalKind.bullish,
                        TrendDirection.bearish => SignalKind.bearish,
                        TrendDirection.neutral => SignalKind.neutral,
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  round.answer.detailedDescription ?? round.answer.description,
                  style: t.dim(t.bodySmall),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ).animate().fadeIn(duration: Motion.of(context, Motion.medium)),
          const SizedBox(height: 16),
          GradientButton(
            label: _index < _game.length - 1 ? 'Next pattern' : 'See score',
            icon: PhosphorIconsBold.arrowRight,
            onPressed: _next,
          ),
        ],
      ],
    );
  }

  Widget _summary(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final best = ref.watch(learnProgressProvider).bestGameScore;
    final message = switch (_hits) {
      10 => 'Flawless. You know your patterns.',
      >= 8 => 'Sharp eye! Pattern spotter badge territory.',
      >= 5 => 'Good. Review the misses in the pattern library.',
      _ => 'Keep practising: the pattern library shows each one.',
    };

    return ListView(
      key: const ValueKey('summary'),
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      children: [
        const SizedBox(height: 32),
        Center(
          child:
              Text(
                '$_hits/$_rounds',
                style: t.numLarge.copyWith(fontSize: 56),
              ).animate().scale(
                begin: const Offset(0.5, 0.5),
                duration: Motion.of(context, Motion.slow),
                curve: Motion.spring,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          style: t.title,
          textAlign: TextAlign.center,
        ).entrance(context, index: 1),
        const SizedBox(height: 8),
        Text(
          '+${_hits * Xp.perGameHit} XP · Best score $best/$_rounds',
          style: t.label.copyWith(color: p.primaryText),
          textAlign: TextAlign.center,
        ).entrance(context, index: 2),
        const SizedBox(height: 32),
        GradientButton(
          label: 'Play again',
          icon: PhosphorIconsBold.arrowCounterClockwise,
          onPressed: () => setState(_newGame),
        ),
        const SizedBox(height: 10),
        SoftButton(
          label: 'Open the pattern library',
          icon: PhosphorIconsDuotone.books,
          onPressed: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const LearnChartsScreen()),
          ),
        ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  final String label;

  /// true for the right answer, false for a wrong pick, null otherwise.
  final bool? state;
  final bool faded;
  final VoidCallback onTap;

  const _Choice({
    required this.label,
    required this.state,
    required this.faded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final accent = state == null ? null : (state! ? p.gain : p.loss);
    return AnimatedOpacity(
      opacity: faded ? 0.45 : 1,
      duration: Motion.of(context, Motion.medium),
      child: AppCard(
        onTap: state == null && !faded ? onTap : null,
        glow: accent,
        color: accent?.withValues(alpha: 0.12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(child: Text(label, style: t.body)),
            if (accent != null)
              PhosphorIcon(
                state!
                    ? PhosphorIconsDuotone.checkCircle
                    : PhosphorIconsDuotone.xCircle,
                color: accent,
              ),
          ],
        ),
      ),
    );
  }
}
