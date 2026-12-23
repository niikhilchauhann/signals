import '/core/ui/phosphor_icons.dart';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '/core/ui/ui.dart';
import 'data/chart_lens_repository.dart';

/// Chart Lens: pick a chart screenshot and get an AI read of trend, signal,
/// risks and a suggested action.
class LensScreen extends StatefulWidget {
  const LensScreen({super.key});

  @override
  State<LensScreen> createState() => _LensScreenState();
}

class _LensScreenState extends State<LensScreen> {
  final _repository = ChartLensRepository();

  File? _image;
  bool _loading = false;
  int _step = 0;
  ChartLensResult? _result;
  Object? _error;

  static const _steps = [
    'Reading image',
    'Spotting patterns',
    'Writing insights',
  ];

  Future<void> _pickImage([ImageSource source = ImageSource.gallery]) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1200,
      );
      if (picked == null) return;
      setState(() {
        _image = File(picked.path);
        _result = null;
        _error = null;
      });
    } catch (_) {
      _snack(
        source == ImageSource.camera
            ? 'Could not open the camera.'
            : 'Could not open the image picker.',
      );
    }
  }

  Future<void> _analyze() async {
    final image = _image;
    if (image == null || _loading) return;
    setState(() {
      _loading = true;
      _step = 0;
      _result = null;
      _error = null;
    });
    try {
      final bytes = await image.readAsBytes();
      if (mounted) setState(() => _step = 1);
      final result = await _repository.analyze(bytes, fileName: image.path);
      if (!mounted) return;
      Haptics.success();
      setState(() {
        _step = 2;
        _result = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final (title, message) = describeError(e);
      _snack('$title. $message');
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _reset() => setState(() {
    _image = null;
    _result = null;
    _error = null;
  });

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const PageHeader(
                title: 'Chart Lens',
                subtitle: 'Snap or upload a chart for an AI read',
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    8,
                    AppSpacing.screenPadding,
                    40,
                  ),
                  children: [
                    _ImageStage(
                      image: _image,
                      scanning: _loading,
                      onPick: _pickImage,
                    ).entrance(context, index: 2),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: SoftButton(
                            label: _image == null ? 'Gallery' : 'Change',
                            icon: PhosphorIconsDuotone.images,
                            onPressed: _loading ? null : _pickImage,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SoftButton(
                            label: 'Camera',
                            icon: PhosphorIconsDuotone.camera,
                            onPressed: _loading
                                ? null
                                : () => _pickImage(ImageSource.camera),
                          ),
                        ),
                      ],
                    ).entrance(context, index: 3),
                    const SizedBox(height: 12),
                    GradientButton(
                      label: _loading ? 'Analysing' : 'Analyse chart',
                      icon: PhosphorIconsDuotone.sparkle,
                      loading: _loading,
                      onPressed: _image == null ? null : _analyze,
                    ).entrance(context, index: 4),
                    const SizedBox(height: AppSpacing.sectionGap),
                    AnimatedSwitcher(
                      duration: Motion.of(context, Motion.slow),
                      switchInCurve: Motion.emphasized,
                      child: _loading
                          ? _Progress(
                              key: const ValueKey('progress'),
                              step: _step,
                              steps: _steps,
                            )
                          : _error != null
                          ? ErrorStateView(
                              key: const ValueKey('error'),
                              error: _error!,
                              compact: true,
                              onRetry: _analyze,
                            )
                          : _result?.parsed != null
                          ? _ResultCard(
                              key: const ValueKey('result'),
                              data: _result!.parsed!,
                              onReset: _reset,
                            )
                          : _result?.rawText != null
                          ? AppCard(
                              key: const ValueKey('raw'),
                              child: Text(_result!.rawText!, style: t.body),
                            )
                          : const _HowItWorks(key: ValueKey('how')),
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

/// The image area: an empty drop zone, or the chosen chart with a scan line
/// sweeping across while analysis runs.
class _ImageStage extends StatelessWidget {
  final File? image;
  final bool scanning;
  final VoidCallback onPick;

  const _ImageStage({
    required this.image,
    required this.scanning,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;

    if (image == null) {
      return AppCard(
        onTap: onPick,
        gradientBorder: true,
        radius: AppRadius.cardLarge,
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: p.brandGradient,
                borderRadius: BorderRadius.circular(22),
                boxShadow: p.glow(p.primary),
              ),
              child: const PhosphorIcon(
                PhosphorIconsDuotone.imageSquare,
                color: Colors.white,
                size: 34,
              ),
            ),
            const SizedBox(height: 16),
            Text('Tap to add a chart', style: t.titleSmall),
            const SizedBox(height: 4),
            Text(
              'PNG or JPG screenshot from any trading app',
              style: t.dim(t.bodySmall),
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.cardLarge),
      child: Stack(
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: Container(
              color: p.surfaceHi,
              child: Image.file(
                image!,
                fit: BoxFit.contain,
                semanticLabel: 'Selected chart',
              ),
            ),
          ),
          if (scanning && !context.reduceMotion)
            const Positioned.fill(child: _ScanLine()),
        ],
      ),
    );
  }
}

class _ScanLine extends StatefulWidget {
  const _ScanLine();

  @override
  State<_ScanLine> createState() => _ScanLineState();
}

class _ScanLineState extends State<_ScanLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => LayoutBuilder(
        builder: (context, box) {
          final y = Curves.easeInOut.transform(_c.value) * box.maxHeight;
          return Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: math.max(0, y - 60),
                height: math.min(60, y),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        p.accent.withValues(alpha: 0),
                        p.accent.withValues(alpha: 0.25),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: y,
                height: 2,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.accent,
                    boxShadow: [
                      BoxShadow(
                        color: p.accent,
                        blurRadius: 12,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  final int step;
  final List<String> steps;

  const _Progress({super.key, required this.step, required this.steps});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return AppCard(
      child: Column(
        children: [
          for (final (i, label) in steps.indexed)
            Padding(
              padding: EdgeInsets.only(bottom: i == steps.length - 1 ? 0 : 12),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: 22,
                    child: i < step
                        ? PhosphorIcon(
                            PhosphorIconsDuotone.checkCircle,
                            color: p.gain,
                            size: 22,
                          )
                        : i == step
                        ? CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: p.primaryText,
                          )
                        : PhosphorIcon(
                            PhosphorIconsRegular.circle,
                            color: p.border,
                            size: 22,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Text(label, style: i <= step ? t.body : t.dim(t.body)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onReset;

  const _ResultCard({super.key, required this.data, required this.onReset});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final trend = data['trend']?.toString() ?? 'Unknown';
    final signal = data['signal']?.toString() ?? 'Wait';
    final confidence = ((data['confidence'] as num?)?.toInt() ?? 50).clamp(
      0,
      100,
    );
    final summary = data['summary']?.toString() ?? '';
    final action = data['action']?.toString() ?? '';
    final risks =
        (data['risks'] as List?)?.map((e) => e.toString()).toList() ??
        const <String>[];

    SignalKind kindOf(String s) => switch (s.toLowerCase()) {
      'bullish' || 'buy' => SignalKind.bullish,
      'bearish' || 'sell' => SignalKind.bearish,
      _ => SignalKind.neutral,
    };
    final trendKind = kindOf(trend);
    final color = switch (trendKind) {
      SignalKind.bullish => p.gain,
      SignalKind.bearish => p.loss,
      SignalKind.neutral => p.warn,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          gradientBorder: true,
          glow: color,
          radius: AppRadius.cardLarge,
          child: Row(
            children: [
              _ConfidenceRing(value: confidence, color: color),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('AI read', style: t.dim(t.label)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        SignalBadge(label: trend, kind: trendKind),
                        SignalBadge(label: signal, kind: kindOf(signal)),
                      ],
                    ),
                    if (summary.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(summary, style: t.bodySmall),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ).entrance(context),
        if (action.isNotEmpty) ...[
          const SizedBox(height: 12),
          AppCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconTile(icon: PhosphorIconsDuotone.flag, color: p.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Suggested approach', style: t.titleSmall),
                      const SizedBox(height: 4),
                      Text(action, style: t.dim(t.bodySmall)),
                    ],
                  ),
                ),
              ],
            ),
          ).entrance(context, index: 1),
        ],
        if (risks.isNotEmpty) ...[
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PhosphorIcon(
                      PhosphorIconsDuotone.warning,
                      color: p.warn,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text('Risks to watch', style: t.titleSmall),
                  ],
                ),
                const SizedBox(height: 10),
                for (final r in risks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 7),
                          child: Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: p.warn,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(r, style: t.bodySmall)),
                      ],
                    ),
                  ),
              ],
            ),
          ).entrance(context, index: 2),
        ],
        const SizedBox(height: 12),
        Text(
          'AI reads can be wrong. Confirm with your own analysis; this is not '
          'financial advice.',
          style: t.dim(t.caption),
        ),
        const SizedBox(height: 12),
        SoftButton(
          label: 'Analyse another chart',
          icon: PhosphorIconsBold.arrowsClockwise,
          onPressed: onReset,
        ),
      ],
    );
  }
}

class _ConfidenceRing extends StatelessWidget {
  final int value;
  final Color color;

  const _ConfidenceRing({required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Semantics(
      label: 'Confidence $value percent',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: 84,
        child: TweenAnimationBuilder<double>(
          tween: Tween(
            begin: context.reduceMotion ? value / 100 : 0,
            end: value / 100,
          ),
          duration: Motion.of(context, const Duration(milliseconds: 900)),
          curve: Motion.emphasized,
          builder: (context, v, _) => Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: v,
                strokeWidth: 7,
                strokeCap: StrokeCap.round,
                color: color,
                backgroundColor: p.surfaceHi,
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${(v * 100).round()}%',
                      style: t.num.copyWith(color: color),
                    ),
                    Text(
                      'confidence',
                      style: t.dim(t.caption.copyWith(fontSize: 9)),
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

class _HowItWorks extends StatelessWidget {
  const _HowItWorks({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    const steps = [
      (
        PhosphorIconsDuotone.monitor,
        'Screenshot a chart',
        'Any timeframe, from any app',
      ),
      (
        PhosphorIconsDuotone.sparkle,
        'Let the AI read it',
        'Trend, signal and confidence',
      ),
      (
        PhosphorIconsDuotone.graduationCap,
        'Learn from it',
        'Risks and a suggested approach',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconTitle(
          PhosphorIconsDuotone.lightbulb,
          'How it works',
          accent: Accent.amber,
        ),
        const SizedBox(height: 12),
        for (final (i, s) in steps.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                IconTile(icon: s.$1),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.$2, style: t.titleSmall),
                      Text(s.$3, style: t.dim(t.bodySmall)),
                    ],
                  ),
                ),
              ],
            ),
          ).entrance(context, index: i + 4),
      ],
    );
  }
}
