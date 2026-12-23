import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/ui/ui.dart';
import '../domain/learning.dart';
import '../learn_providers.dart';

/// The quiz at the end of a lesson: one question at a time, with the answer
/// and an explanation shown after each pick, then a score and XP.
class QuizScreen extends ConsumerStatefulWidget {
  final Lesson lesson;
  final String title;

  const QuizScreen({super.key, required this.lesson, required this.title});

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  int _index = 0;
  int? _picked;
  int _correct = 0;
  ({int xpGained, bool passedNow})? _result;

  List<QuizQuestion> get _quiz => widget.lesson.quiz;

  void _pick(int option) {
    if (_picked != null) return;
    final right = option == _quiz[_index].answer;
    right ? Haptics.success() : Haptics.heavy();
    setState(() {
      _picked = option;
      if (right) _correct++;
    });
  }

  Future<void> _next() async {
    if (_index < _quiz.length - 1) {
      setState(() {
        _index++;
        _picked = null;
      });
      return;
    }
    final r = await ref
        .read(learnProgressProvider.notifier)
        .recordQuiz(widget.lesson, _correct);
    if (mounted) setState(() => _result = r);
  }

  void _retry() => setState(() {
    _index = 0;
    _picked = null;
    _correct = 0;
    _result = null;
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              PageHeader(title: 'Quiz', subtitle: widget.title),
              Expanded(
                child: AnimatedSwitcher(
                  duration: Motion.of(context, Motion.slow),
                  child: _result == null
                      ? _question(context)
                      : _summary(context, _result!),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _question(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final q = _quiz[_index];
    final answered = _picked != null;

    return ListView(
      key: ValueKey(_index),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        12,
        AppSpacing.screenPadding,
        32,
      ),
      children: [
        Semantics(
          label: 'Question ${_index + 1} of ${_quiz.length}',
          child: Row(
            children: [
              for (var i = 0; i < _quiz.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: AnimatedContainer(
                    duration: Motion.of(context, Motion.medium),
                    height: 6,
                    decoration: BoxDecoration(
                      gradient: i <= _index ? p.brandGradient : null,
                      color: i <= _index ? null : p.surfaceHi,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'QUESTION ${_index + 1} OF ${_quiz.length}',
          style: t.label.copyWith(color: p.primaryText, letterSpacing: 1.2),
        ),
        const SizedBox(height: 8),
        Text(q.question, style: t.headline).entrance(context),
        const SizedBox(height: 20),
        for (final (i, option) in q.options.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _OptionTile(
              label: option,
              letter: String.fromCharCode(65 + i),
              state: !answered
                  ? _OptionState.idle
                  : i == q.answer
                  ? _OptionState.correct
                  : i == _picked
                  ? _OptionState.wrong
                  : _OptionState.faded,
              onTap: () => _pick(i),
            ).entrance(context, index: i + 1),
          ),
        if (answered) ...[
          const SizedBox(height: 6),
          AppCard(
                color: (_picked == q.answer ? p.gain : p.loss).withValues(
                  alpha: 0.1,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PhosphorIcon(
                      _picked == q.answer
                          ? PhosphorIconsDuotone.checkCircle
                          : PhosphorIconsDuotone.lightbulb,
                      color: _picked == q.answer ? p.gain : p.warn,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _picked == q.answer ? 'Correct' : 'Not quite',
                            style: t.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(q.explanation, style: t.dim(t.bodySmall)),
                        ],
                      ),
                    ),
                  ],
                ),
              )
              .animate()
              .fadeIn(duration: Motion.of(context, Motion.medium))
              .slideY(
                begin: 0.15,
                end: 0,
                duration: Motion.of(context, Motion.medium),
                curve: Motion.emphasized,
              ),
          const SizedBox(height: 18),
          GradientButton(
            label: _index < _quiz.length - 1 ? 'Next question' : 'See result',
            icon: PhosphorIconsBold.arrowRight,
            onPressed: _next,
          ),
        ],
      ],
    );
  }

  Widget _summary(BuildContext context, ({int xpGained, bool passedNow}) r) {
    final p = context.palette;
    final t = context.type;
    final total = _quiz.length;
    final passed = _correct >= widget.lesson.passMark;
    final color = passed ? p.gain : p.warn;

    return ListView(
      key: const ValueKey('summary'),
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      children: [
        Center(
          child: SizedBox(
            height: 150,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (passed)
                  const AppLottie(Art.confetti, size: 180, repeat: false),
                AppLottie(passed ? Art.trophy : Art.books, size: 130),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: SizedBox(
            width: 120,
            height: 120,
            child: TweenAnimationBuilder<double>(
              tween: Tween(
                begin: context.reduceMotion ? _correct / total : 0,
                end: _correct / total,
              ),
              duration: Motion.of(context, const Duration(milliseconds: 900)),
              curve: Motion.emphasized,
              builder: (context, v, _) => Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: v,
                    strokeWidth: 10,
                    strokeCap: StrokeCap.round,
                    color: color,
                    backgroundColor: p.surfaceHi,
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$_correct/$total', style: t.numLarge),
                        Text('correct', style: t.dim(t.label)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          passed
              ? (_correct == total ? 'Perfect score!' : 'Lesson passed')
              : 'Almost there',
          style: t.headline,
          textAlign: TextAlign.center,
        ).entrance(context, index: 1),
        const SizedBox(height: 8),
        Text(
          passed
              ? (r.passedNow
                    ? 'The next lesson is now unlocked.'
                    : 'Nice revision. Your best score is saved.')
              : 'You need ${widget.lesson.passMark} of $total to pass. '
                    'Re-read the guide and try again.',
          style: t.dim(t.body),
          textAlign: TextAlign.center,
        ).entrance(context, index: 2),
        const SizedBox(height: 20),
        if (r.xpGained > 0)
          Center(
            child:
                Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        gradient: p.buttonGradient,
                        borderRadius: BorderRadius.circular(AppRadius.pill * 3),
                        boxShadow: [
                          BoxShadow(
                            color: p.primary.withValues(alpha: 0.4),
                            blurRadius: 18,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PhosphorIcon(
                            PhosphorIconsDuotone.lightning,
                            color: p.onPrimary,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '+${r.xpGained} XP',
                            style: t.titleSmall.copyWith(color: p.onPrimary),
                          ),
                        ],
                      ),
                    )
                    .animate()
                    .scale(
                      begin: const Offset(0.6, 0.6),
                      duration: Motion.of(context, Motion.slow),
                      curve: Motion.spring,
                    )
                    .fadeIn(),
          ),
        const SizedBox(height: 32),
        GradientButton(
          label: passed ? 'Continue' : 'Back to the guide',
          icon: passed
              ? PhosphorIconsBold.check
              : PhosphorIconsDuotone.bookOpenText,
          onPressed: () => Navigator.pop(context, passed),
        ),
        const SizedBox(height: 10),
        SoftButton(
          label: 'Retake quiz',
          icon: PhosphorIconsBold.arrowsClockwise,
          onPressed: _retry,
        ),
      ],
    );
  }
}

enum _OptionState { idle, correct, wrong, faded }

class _OptionTile extends StatelessWidget {
  final String label;
  final String letter;
  final _OptionState state;
  final VoidCallback onTap;

  const _OptionTile({
    required this.label,
    required this.letter,
    required this.state,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final accent = switch (state) {
      _OptionState.correct => p.gain,
      _OptionState.wrong => p.loss,
      _ => null,
    };
    final faded = state == _OptionState.faded;

    return Semantics(
      button: state == _OptionState.idle,
      label: switch (state) {
        _OptionState.correct => '$label, correct answer',
        _OptionState.wrong => '$label, your answer, wrong',
        _ => label,
      },
      excludeSemantics: true,
      child: AnimatedOpacity(
        opacity: faded ? 0.45 : 1,
        duration: Motion.of(context, Motion.medium),
        child: AppCard(
          onTap: state == _OptionState.idle ? onTap : null,
          glow: accent,
          color: accent?.withValues(alpha: 0.12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              AnimatedContainer(
                duration: Motion.of(context, Motion.medium),
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent ?? p.surfaceHi,
                  shape: BoxShape.circle,
                ),
                child: accent == null
                    ? Text(letter, style: t.label)
                    : PhosphorIcon(
                        state == _OptionState.correct
                            ? PhosphorIconsBold.check
                            : PhosphorIconsBold.x,
                        size: 18,
                        color: p.bg,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: t.body)),
            ],
          ),
        ),
      ),
    );
  }
}
