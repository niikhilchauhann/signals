import '/core/ui/phosphor_icons.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '/core/diagnostics.dart';
import '/core/notifications.dart';
import '/core/settings/app_settings.dart';
import '/core/ui/ui.dart';
import '/features/home/presentation/widgets/getting_started.dart';
import '/features/learn/learn_providers.dart';
import '/features/portfolio/portfolio_providers.dart';
import '/features/watchlist/domain/repository/watchlist_provider.dart';
import '/features/watchlist/domain/repository/watchlist_repository.dart';
import 'legal.dart';

/// The app version shown in Settings. Keep in step with pubspec.yaml.
const appVersion = '2.1.0';

/// Appearance, profile, notifications, data, legal and about.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final t = context.type;
    final settings = ref.watch(appSettingsProvider);
    final mode = ref.watch(themeModeProvider);
    void push(Widget w) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => w));

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              const PageHeader(title: 'Settings'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    8,
                    AppSpacing.screenPadding,
                    40,
                  ),
                  children: [
                    const _Label('Appearance'),
                    AppCard(
                      child: SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.dark,
                            icon: PhosphorIcon(PhosphorIconsDuotone.moon),
                            label: Text('Dark'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            icon: PhosphorIcon(PhosphorIconsDuotone.sun),
                            label: Text('Light'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.system,
                            icon: PhosphorIcon(
                              PhosphorIconsDuotone.deviceMobile,
                            ),
                            label: Text('Auto'),
                          ),
                        ],
                        selected: {mode},
                        onSelectionChanged: (s) =>
                            ref.read(themeModeProvider.notifier).set(s.first),
                      ),
                    ),
                    const _Label('Your level'),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Signals adapts tips and explanations to your '
                            'experience.',
                            style: t.dim(t.bodySmall),
                          ),
                          const SizedBox(height: 10),
                          StatefulBuilder(
                            builder: (context, setLocal) => Wrap(
                              spacing: 8,
                              children: [
                                for (final (value, label) in const [
                                  ('beginner', 'New to trading'),
                                  ('intermediate', 'Some experience'),
                                  ('advanced', 'Experienced'),
                                ])
                                  ChoiceChip(
                                    label: Text(label),
                                    selected:
                                        (settings.experience ?? 'beginner') ==
                                        value,
                                    onSelected: (_) async {
                                      await settings.setExperience(value);
                                      setLocal(() {});
                                    },
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const _Label('Notifications'),
                    _Tile(
                      icon: PhosphorIconsDuotone.bellRinging,
                      color: p.warn,
                      title: 'Allow notifications',
                      subtitle:
                          'Price alerts and order fills while Signals runs',
                      onTap: () async {
                        final ok = await ref
                            .read(notificationsProvider)
                            .requestPermission();
                        if (context.mounted) {
                          _snack(
                            context,
                            ok
                                ? 'Notifications are on.'
                                : 'Turn on notifications for Signals in '
                                      'Android settings.',
                          );
                        }
                      },
                    ),
                    const _Label('Account and sync'),
                    AppCard(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IconTile(
                            icon: PhosphorIconsDuotone.cloudSlash,
                            color: p.indigo,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Guest mode', style: t.titleSmall),
                                const SizedBox(height: 2),
                                Text(
                                  'Everything is saved on this phone. Sign-in '
                                  'and cloud sync arrive once Signals has its '
                                  'own server; your data will move over then.',
                                  style: t.dim(t.bodySmall),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    AppCard(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IconTile(
                            icon: PhosphorIconsDuotone.linkBreak,
                            color: p.accent,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Broker connection', style: t.titleSmall),
                                const SizedBox(height: 2),
                                Text(
                                  'Paper trading is active. Real orders '
                                  'through brokers such as Zerodha or Upstox '
                                  'need a broker developer account and a '
                                  'compliance review first.',
                                  style: t.dim(t.bodySmall),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const _Label('Your data'),
                    _Tile(
                      icon: PhosphorIconsDuotone.export,
                      color: p.primaryText,
                      title: 'Copy my data',
                      subtitle: 'Watchlists, trades, journal and progress',
                      onTap: () async {
                        final data = {
                          'settings': settings.exportAll(),
                          'watchlists': Hive.box<List>(
                            WatchlistRepository.boxName,
                          ).toMap().map((k, v) => MapEntry('$k', v)),
                        };
                        await Clipboard.setData(
                          ClipboardData(
                            text: const JsonEncoder.withIndent(
                              '  ',
                            ).convert(data),
                          ),
                        );
                        if (context.mounted) {
                          _snack(context, 'Your data was copied as JSON.');
                        }
                      },
                    ),
                    _Tile(
                      icon: PhosphorIconsDuotone.trash,
                      color: p.loss,
                      title: 'Delete all data',
                      subtitle: 'Start fresh. This cannot be undone.',
                      onTap: () => _deleteAll(context, ref),
                    ),
                    const _Label('Legal'),
                    _Tile(
                      icon: PhosphorIconsDuotone.warning,
                      color: p.warn,
                      title: riskDisclosure.title,
                      onTap: () => push(const LegalScreen(doc: riskDisclosure)),
                    ),
                    _Tile(
                      icon: PhosphorIconsRegular.lockKey,
                      color: p.accent,
                      title: privacyPolicy.title,
                      onTap: () => push(const LegalScreen(doc: privacyPolicy)),
                    ),
                    _Tile(
                      icon: PhosphorIconsDuotone.gavel,
                      color: p.primaryText,
                      title: termsOfUse.title,
                      onTap: () => push(const LegalScreen(doc: termsOfUse)),
                    ),
                    const _Label('About'),
                    _Tile(
                      icon: PhosphorIconsRegular.bug,
                      color: p.pink,
                      title: 'Crash log',
                      subtitle: 'Errors recorded on this phone',
                      onTap: () => push(const CrashLogScreen()),
                    ),
                    _Tile(
                      icon: PhosphorIconsRegular.fileText,
                      color: p.blue,
                      title: 'Open-source licences',
                      onTap: () => showLicensePage(
                        context: context,
                        applicationName: 'Signals',
                        applicationVersion: appVersion,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        'Signals $appVersion · Analyze. Learn. Trade.',
                        style: t.dim(t.caption),
                      ),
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

  static void _snack(BuildContext context, String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _deleteAll(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete all data?'),
        content: const Text(
          'This erases your watchlists, paper trades, journal, alerts, '
          'learning progress and settings from this phone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(appSettingsProvider).clearAll();
    await Hive.box<List>(WatchlistRepository.boxName).clear();
    ref
      ..invalidate(paperAccountProvider)
      ..invalidate(alertsProvider)
      ..invalidate(learnProgressProvider)
      ..invalidate(watchlistRepositoryProvider)
      ..invalidate(watchlistsProvider)
      ..invalidate(themeModeProvider)
      ..invalidate(onboardingDoneProvider)
      ..invalidate(checklistProvider);
    if (context.mounted) {
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
    child: Text(
      text.toUpperCase(),
      style: context.type.caption.copyWith(
        color: context.palette.textDim,
        fontWeight: FontWeight.w800,
        letterSpacing: 1,
      ),
    ),
  );
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _Tile({
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            IconTile(icon: icon, color: color, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: t.titleSmall),
                  if (subtitle != null)
                    Text(subtitle!, style: t.dim(t.caption)),
                ],
              ),
            ),
            PhosphorIcon(PhosphorIconsBold.caretRight, color: p.textDim),
          ],
        ),
      ),
    );
  }
}

/// Shows one legal document.
class LegalScreen extends StatelessWidget {
  final LegalDoc doc;

  const LegalScreen({super.key, required this.doc});

  @override
  Widget build(BuildContext context) {
    final t = context.type;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              PageHeader(title: doc.title),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    8,
                    AppSpacing.screenPadding,
                    40,
                  ),
                  children: [
                    for (final (heading, body) in doc.sections) ...[
                      Text(heading, style: t.title),
                      const SizedBox(height: 6),
                      Text(body, style: t.body.copyWith(height: 1.6)),
                      const SizedBox(height: 18),
                    ],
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

/// Errors recorded by [CrashLog], with copy and clear.
class CrashLogScreen extends ConsumerStatefulWidget {
  const CrashLogScreen({super.key});

  @override
  ConsumerState<CrashLogScreen> createState() => _CrashLogScreenState();
}

class _CrashLogScreenState extends ConsumerState<CrashLogScreen> {
  @override
  Widget build(BuildContext context) {
    final t = context.type;
    final log = CrashLog(ref.read(appSettingsProvider));
    final entries = log.entries;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              PageHeader(
                title: 'Crash log',
                subtitle: '${entries.length} recorded',
                trailing: entries.isEmpty
                    ? null
                    : CircleIconButton(
                        icon: PhosphorIconsDuotone.broom,
                        tooltip: 'Clear log',
                        onPressed: () async {
                          await log.clear();
                          setState(() {});
                        },
                      ),
              ),
              Expanded(
                child: entries.isEmpty
                    ? const EmptyStateView(
                        art: Art.success,
                        icon: PhosphorIconsDuotone.sealCheck,
                        title: 'No crashes recorded',
                        message: 'Errors the app could not handle appear here.',
                      )
                    : ListView(
                        padding: const EdgeInsets.all(AppSpacing.screenPadding),
                        children: [
                          for (final e in entries)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: AppCard(
                                onTap: () => Clipboard.setData(
                                  ClipboardData(text: jsonEncode(e)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${e['error']}',
                                      style: t.bodySmall,
                                      maxLines: 4,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${e['time']} · tap to copy',
                                      style: t.dim(t.caption),
                                    ),
                                  ],
                                ),
                              ),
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
