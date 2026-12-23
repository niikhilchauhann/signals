import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/features/onboarding/onboarding_screen.dart';
import 'app_structure.dart';
import 'settings/app_settings.dart';
import 'ui/ui.dart';

/// Splash, then onboarding (first launch only), then the main app.
class AppEntry extends ConsumerStatefulWidget {
  const AppEntry({super.key});

  @override
  ConsumerState<AppEntry> createState() => _AppEntryState();
}

class _AppEntryState extends ConsumerState<AppEntry> {
  bool _splashDone = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_splashDone) return;
    final hold = context.reduceMotion
        ? const Duration(milliseconds: 300)
        : const Duration(milliseconds: 1300);
    Future.delayed(hold, () {
      if (mounted) setState(() => _splashDone = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final onboarded = ref.watch(onboardingDoneProvider);
    final Widget page = !_splashDone
        ? const SplashView(key: ValueKey('splash'))
        : onboarded
        ? const AppStructure(key: ValueKey('app'))
        : const OnboardingScreen(key: ValueKey('onboarding'));

    return AnimatedSwitcher(
      duration: Motion.of(context, Motion.slow),
      switchInCurve: Motion.emphasized,
      child: page,
    );
  }
}

/// Brand splash: glowing logo tile and wordmark.
class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final reduce = context.reduceMotion;

    Widget logo = Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        gradient: p.brandGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: p.glow(p.primary, strength: 1.6),
      ),
      child: const PhosphorIcon(
        PhosphorIconsDuotone.lightning,
        color: Colors.white,
        size: 54,
      ),
    );
    Widget words = Column(
      children: [
        Text('Signals', style: t.display),
        const SizedBox(height: 6),
        Text('Analyze. Learn. Trade.', style: t.dim(t.body)),
      ],
    );

    if (!reduce) {
      logo = logo
          .animate()
          .scale(
            begin: const Offset(0.6, 0.6),
            duration: 600.ms,
            curve: Curves.easeOutBack,
          )
          .fadeIn(duration: 300.ms)
          .then()
          .shimmer(duration: 900.ms, color: Colors.white24);
      words = words
          .animate(delay: 250.ms)
          .fadeIn(duration: 400.ms)
          .slideY(begin: 0.3, end: 0, curve: Motion.emphasized);
    }

    return Scaffold(
      body: AppBackground(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [logo, const SizedBox(height: 24), words],
          ),
        ),
      ),
    );
  }
}
