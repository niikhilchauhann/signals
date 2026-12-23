import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '/config/theme/theme_context.dart';

extension EntranceAnimation on Widget {
  /// Fades and slides the widget up into place. Pass a list [index] for a
  /// staggered entrance. Does nothing when the user prefers reduced motion.
  Widget entrance(BuildContext context, {int index = 0, double offset = 0.08}) {
    if (context.reduceMotion) return this;
    return animate(delay: Motion.stagger * index.clamp(0, 12))
        .fadeIn(duration: Motion.slow, curve: Motion.emphasized)
        .slideY(
          begin: offset,
          end: 0,
          duration: Motion.slow,
          curve: Motion.emphasized,
        );
  }
}

/// Shrinks slightly while pressed and gives a light haptic tick on tap.
class PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;

  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.97,
  });

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTapCancel: enabled ? () => _set(false) : null,
      onTap: widget.onTap == null
          ? null
          : () {
              Haptics.tap();
              widget.onTap!();
            },
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1,
        duration: Motion.of(context, Motion.fast),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

extension GlowPulse on Widget {
  /// A slow, endless "breathing" scale for the one primary action on screen.
  /// Still when the user prefers reduced motion.
  Widget glowPulse(BuildContext context) {
    if (context.reduceMotion) return this;
    return animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(
      begin: 1,
      end: 1.06,
      duration: 1400.ms,
      curve: Curves.easeInOut,
    );
  }
}
