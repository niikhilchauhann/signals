import '/core/ui/phosphor_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/config/api/gemini_config.dart';
import '/core/ui/ui.dart';
import '/features/discover/article_detail_screen.dart';
import '/features/discover/discover_repository.dart';
import '/features/market/presentation/stock_detail_screen.dart';
import '/features/news/presentation/news_widgets.dart';
import 'copilot_service.dart';
import 'domain/copilot.dart';

/// Opens the copilot, optionally with a first question.
void openCopilot(BuildContext context, {String? question}) => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => CopilotScreen(initialQuestion: question)),
);

class _Message {
  final bool mine;
  final String text;
  final Answer? answer;

  const _Message.user(this.text) : mine = true, answer = null;
  _Message.bot(Answer a) : mine = false, text = a.text, answer = a;
}

/// "Ask Signals": questions about stocks, the market, terms and your
/// paper portfolio, answered from the app's data.
class CopilotScreen extends ConsumerStatefulWidget {
  final String? initialQuestion;

  const CopilotScreen({super.key, this.initialQuestion});

  @override
  ConsumerState<CopilotScreen> createState() => _CopilotScreenState();
}

class _CopilotScreenState extends ConsumerState<CopilotScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <_Message>[];
  bool _thinking = false;

  static const _suggestions = [
    (PhosphorIconsDuotone.chartLineUp, Accent.blue, 'How is the market today?'),
    (PhosphorIconsDuotone.trendDown, Accent.red, 'Why is Infosys down today?'),
    (PhosphorIconsDuotone.buildings, Accent.violet, 'Tell me about Reliance'),
    (PhosphorIconsDuotone.gauge, Accent.teal, 'What is RSI?'),
    (PhosphorIconsDuotone.chartBar, Accent.orange, 'Explain a hammer candle'),
    (PhosphorIconsDuotone.wallet, Accent.green, 'How is my portfolio doing?'),
  ];

  @override
  void initState() {
    super.initState();
    final q = widget.initialQuestion;
    if (q != null) Future.microtask(() => _ask(q));
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _ask(String q) async {
    final question = q.trim();
    if (question.isEmpty || _thinking) return;
    _input.clear();
    setState(() {
      _messages.add(_Message.user(question));
      _thinking = true;
    });
    _toBottom();
    Answer answer;
    try {
      answer = await ref.read(copilotProvider).ask(question);
    } catch (_) {
      answer = const Answer(
        'Something went wrong while answering. Check your connection and '
        'try again.',
      );
    }
    if (!mounted) return;
    setState(() {
      _messages.add(_Message.bot(answer));
      _thinking = false;
    });
    _toBottom();
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: Motion.of(context, Motion.medium),
        curve: Motion.emphasized,
      );
    }
  });

  void _openSource(Source s) {
    switch (s.kind) {
      case SourceKind.stock:
        openStock(context, symbol: s.target);
      case SourceKind.news:
        openArticle(context, s.target);
      case SourceKind.article:
        final a = ref.read(articleRepositoryProvider).byId[s.target];
        if (a != null) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ArticleDetailScreen(article: a)),
          );
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final ai = GeminiConfig.apiKey.isNotEmpty;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              PageHeader(
                title: 'Ask Signals',
                subtitle: ai
                    ? 'Answers from market data, phrased by Gemini'
                    : 'Answers from market data on your phone',
              ),
              Expanded(
                child: ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    8,
                    AppSpacing.screenPadding,
                    16,
                  ),
                  children: [
                    if (_messages.isEmpty) ...[
                      AppCard(
                        gradientBorder: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const AppLottie(Art.robot, size: 72),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Ask me anything', style: t.title),
                                      Text(
                                        'Your AI market explainer',
                                        style: t.caption.copyWith(
                                          color: p.primaryText,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Why a stock is moving, what a term means, how '
                              'the market is doing, or how your paper '
                              'portfolio is going. I explain, I don\'t '
                              'recommend trades.',
                              style: t.dim(t.bodySmall),
                            ),
                          ],
                        ),
                      ).entrance(context),
                      const SizedBox(height: 16),
                      Text('Try asking', style: t.dim(t.label)),
                      const SizedBox(height: 8),
                      for (final (i, (icon, accent, s)) in _suggestions.indexed)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: AppCard(
                            onTap: () => _ask(s),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                IconTile(
                                  icon: icon,
                                  color: accent.of(p),
                                  size: 34,
                                ),
                                const SizedBox(width: 12),
                                Expanded(child: Text(s, style: t.bodySmall)),
                                PhosphorIcon(
                                  PhosphorIconsBold.arrowUpRight,
                                  size: 16,
                                  color: p.textDim,
                                ),
                              ],
                            ),
                          ),
                        ).entrance(context, index: i + 1),
                    ],
                    for (final m in _messages)
                      _Bubble(message: m, onSource: _openSource),
                    if (_thinking) const _Typing(),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                decoration: BoxDecoration(
                  color: p.surface,
                  border: Border(top: BorderSide(color: p.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        keyboardType: TextInputType.text,
                        textInputAction: TextInputAction.send,
                        onSubmitted: _ask,
                        minLines: 1,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText: 'Ask about a stock or a term…',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleIconButton(
                      icon: PhosphorIconsFill.paperPlaneRight,
                      tooltip: 'Send',
                      onPressed: () => _ask(_input.text),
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

class _Bubble extends StatelessWidget {
  final _Message message;
  final ValueChanged<Source> onSource;

  const _Bubble({required this.message, required this.onSource});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final mine = message.mine;
    final answer = message.answer;
    final bubble = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.82,
      ),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: mine ? p.buttonGradient : null,
        color: mine ? null : p.surface,
        border: mine ? null : Border.all(color: p.border),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(mine ? 18 : 4),
          bottomRight: Radius.circular(mine ? 4 : 18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            message.text,
            style: t.body.copyWith(
              color: mine ? Colors.white : p.text,
              height: 1.5,
            ),
          ),
          if (answer != null && answer.sources.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final s in answer.sources)
                  ActionChip(
                    avatar: PhosphorIcon(switch (s.kind) {
                      SourceKind.stock => PhosphorIconsDuotone.chartBar,
                      SourceKind.news => PhosphorIconsDuotone.newspaper,
                      SourceKind.article => PhosphorIconsDuotone.bookOpenText,
                    }, size: 16),
                    label: Text(s.label),
                    onPressed: () => onSource(s),
                  ),
              ],
            ),
          ],
          if (answer != null) ...[
            const SizedBox(height: 6),
            Text(
              answer.byAi
                  ? 'Phrased by Gemini from app data'
                  : 'Answered on device',
              style: t.dim(t.caption),
            ),
          ],
        ],
      ),
    );
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: context.reduceMotion
          ? bubble
          : bubble
                .animate()
                .fadeIn(duration: Motion.medium)
                .slideY(begin: 0.1, end: 0, duration: Motion.medium),
    );
  }
}

class _Typing extends StatelessWidget {
  const _Typing();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: p.surface,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Semantics(
          label: 'Thinking',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++)
                Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: p.primaryText,
                        shape: BoxShape.circle,
                      ),
                    )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .fade(
                      begin: 0.3,
                      delay: Duration(milliseconds: 150 * i),
                      duration: const Duration(milliseconds: 450),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
