import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';

import '/config/theme/design_constants.dart';
import '/config/theme/theme_context.dart';
import 'motion.dart';

/// Primary call to action: brand gradient, white label, soft glow.
class GradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  final bool expand;

  const GradientButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final enabled = onPressed != null && !loading;
    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: p.onPrimary,
            ),
          )
        else if (icon != null)
          PhosphorIcon(icon, size: 20, color: p.onPrimary),
        if (loading || icon != null) const SizedBox(width: 10),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: context.type.label.copyWith(
              fontSize: 15,
              color: p.onPrimary,
            ),
          ),
        ),
      ],
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: PressableScale(
        onTap: enabled ? onPressed : null,
        child: AnimatedOpacity(
          opacity: enabled || loading ? 1 : 0.45,
          duration: Motion.of(context, Motion.fast),
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              gradient: p.buttonGradient,
              borderRadius: BorderRadius.circular(AppRadius.button + 2),
              boxShadow: enabled ? p.glow(p.primary, strength: 0.8) : null,
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}

/// Secondary action: surface fill with a hairline border.
class SoftButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool expand;

  const SoftButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      child: PressableScale(
        onTap: onPressed,
        child: Opacity(
          opacity: onPressed == null ? 0.45 : 1,
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: p.surfaceHi,
              borderRadius: BorderRadius.circular(AppRadius.button + 2),
              border: Border.all(color: p.border),
            ),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  PhosphorIcon(icon, size: 20, color: p.text),
                  const SizedBox(width: 10),
                ],
                Text(label, style: context.type.label.copyWith(fontSize: 15)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Round icon button on a surface, e.g. back, theme toggle, settings.
class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        child: PressableScale(
          onTap: onPressed,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: p.surface,
              shape: BoxShape.circle,
              border: Border.all(color: p.border),
            ),
            child: PhosphorIcon(icon, size: 20, color: p.text),
          ),
        ),
      ),
    );
  }
}
