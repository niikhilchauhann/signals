import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/settings/app_settings.dart';
import '/core/ui/ui.dart';
import '/features/settings/legal.dart';
import '/features/settings/settings_screen.dart' show LegalScreen;

class _Option {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;

  const _Option(this.id, this.title, this.subtitle, this.icon);
}

class _Step {
  final String title;
  final String subtitle;
  final List<_Option> options;
  final bool multi;
  final Art art;

  const _Step(
    this.title,
    this.subtitle,
    this.options, {
    this.multi = false,
    this.art = Art.trader,
  });
}

const _steps = [
  _Step(
    'How much trading experience do you have?',
    'We will tune explanations to your level.',
    [
      _Option(
        'beginner',
        'Just starting',
        'New to stocks and charts',
        PhosphorIconsDuotone.leaf,
      ),
      _Option(
        'intermediate',
        'Some experience',
        'I know the basics and trade sometimes',
        PhosphorIconsDuotone.chartLineUp,
      ),
      _Option(
        'advanced',
        'Experienced',
        'I trade regularly and read charts',
        PhosphorIconsDuotone.rocketLaunch,
      ),
    ],
  ),
  _Step(
    'What are you interested in?',
    'Pick as many as you like.',
    [
      _Option(
        'stocks',
        'Stock signals',
        'Daily setups with clear reasons',
        PhosphorIconsDuotone.lightning,
      ),
      _Option(
        'ipos',
        'IPOs',
        'Upcoming listings and sentiment',
        PhosphorIconsDuotone.rocket,
      ),
      _Option(
        'learning',
        'Learning',
        'Guides, patterns and quizzes',
        PhosphorIconsDuotone.graduationCap,
      ),
      _Option(
        'charts',
        'Chart reading',
        'AI help with chart screenshots',
        PhosphorIconsDuotone.chartLine,
      ),
      _Option(
        'practice',
        'Paper trading',
        'Practise with ₹10 lakh of virtual money',
        PhosphorIconsDuotone.wallet,
      ),
      _Option(
        'news',
        'News and daily brief',
        'What moved the market, in plain words',
        PhosphorIconsDuotone.newspaper,
      ),
    ],
    multi: true,
    art: Art.investor,
  ),
  _Step(
    'How do you feel about risk?',
    'This shapes which setups we highlight.',
    [
      _Option(
        'conservative',
        'Play it safe',
        'Protect capital, fewer trades',
        PhosphorIconsDuotone.shieldCheck,
      ),
      _Option(
        'balanced',
        'Balanced',
        'Reasonable risk for reasonable reward',
        PhosphorIconsDuotone.scales,
      ),
      _Option(
        'aggressive',
        'Go for growth',
        'Accept bigger swings for bigger moves',
        PhosphorIconsDuotone.fire,
      ),
    ],
    art: Art.piggy,
  ),
];

/// Three quick questions on first launch. Answers are stored locally and
/// can personalise the app later.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pages = PageController();
  int _index = 0;
  final _answers = <int, Set<String>>{0: {}, 1: {}, 2: {}};

  bool get _canContinue => _answers[_index]!.isNotEmpty;
  bool get _isLast => _index == _steps.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _toggle(_Step step, String id) {
    Haptics.tap();
    setState(() {
      final set = _answers[_index]!;
      if (step.multi) {
        set.contains(id) ? set.remove(id) : set.add(id);
      } else {
        set
          ..clear()
          ..add(id);
      }
    });
  }

  Future<void> _next() async {
    if (!_isLast) {
      setState(() => _index++);
      await _pages.animateToPage(
        _index,
        duration: Motion.of(context, Motion.slow),
        curve: Motion.emphasized,
      );
      return;
    }
    await _finish();
  }

  Future<void> _finish() async {
    Haptics.success();
    await ref
        .read(onboardingDoneProvider.notifier)
        .complete(
          experience: _answers[0]!.firstOrNull ?? 'beginner',
          interests: _answers[1]!.toList(),
          risk: _answers[2]!.firstOrNull ?? 'balanced',
        );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (var i = 0; i < _steps.length; i++)
                      Expanded(
                        child: AnimatedContainer(
                          duration: Motion.of(context, Motion.medium),
                          height: 5,
                          margin: EdgeInsets.only(
                            right: i == _steps.length - 1 ? 0 : 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: i <= _index ? p.brandGradient : null,
                            color: i <= _index ? null : p.surfaceHi,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    const SizedBox(width: 12),
                    TextButton(onPressed: _finish, child: const Text('Skip')),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Step ${_index + 1} of ${_steps.length}',
                  style: t.dim(t.label),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pages,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _steps.length,
                    itemBuilder: (context, i) => _StepView(
                      step: _steps[i],
                      selected: _answers[i]!,
                      onToggle: (id) => _toggle(_steps[i], id),
                    ),
                  ),
                ),
                GradientButton(
                  label: _isLast ? 'Start exploring' : 'Continue',
                  icon: _isLast
                      ? PhosphorIconsDuotone.lightning
                      : PhosphorIconsBold.arrowRight,
                  onPressed: _canContinue ? _next : null,
                ),
                if (_isLast) ...[
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const LegalScreen(doc: riskDisclosure),
                        ),
                      ),
                      child: Text(
                        'By continuing you agree Signals is for learning, not '
                        'investment advice. Read the risk disclosure.',
                        textAlign: TextAlign.center,
                        style: t.dim(t.caption),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepView extends StatelessWidget {
  final _Step step;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  const _StepView({
    required this.step,
    required this.selected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return ListView(
      padding: const EdgeInsets.only(top: 16, bottom: 16),
      children: [
        Center(child: AppLottie(step.art, size: 150)).entrance(context),
        const SizedBox(height: 8),
        Text(step.title, style: t.headline).entrance(context),
        const SizedBox(height: 8),
        Text(step.subtitle, style: t.dim(t.body)).entrance(context, index: 1),
        const SizedBox(height: 24),
        for (final (i, o) in step.options.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.itemGap),
            child: Semantics(
              selected: selected.contains(o.id),
              child: AppCard(
                onTap: () => onToggle(o.id),
                gradientBorder: selected.contains(o.id),
                glow: selected.contains(o.id) ? p.primary : null,
                child: Row(
                  children: [
                    IconTile(
                      icon: o.icon,
                      size: 44,
                      color: p.accentFor(o.id),
                      filled: selected.contains(o.id),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(o.title, style: t.titleSmall),
                          const SizedBox(height: 2),
                          Text(o.subtitle, style: t.dim(t.bodySmall)),
                        ],
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: Motion.of(context, Motion.fast),
                      child: PhosphorIcon(
                        selected.contains(o.id)
                            ? PhosphorIconsDuotone.checkCircle
                            : PhosphorIconsRegular.circle,
                        key: ValueKey(selected.contains(o.id)),
                        color: selected.contains(o.id)
                            ? p.primaryText
                            : p.border,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ).entrance(context, index: i + 2),
      ],
    );
  }
}
