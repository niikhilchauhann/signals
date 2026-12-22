import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/core/settings/app_settings.dart';
import '/features/market/domain/market_models.dart';
import '/features/market/market_providers.dart';
import 'domain/learning.dart';

/// Beginner, Intermediate and Advanced paths from the bundled JSON.
final learningPathsProvider = FutureProvider<List<LearningPath>>((ref) async {
  final source = await rootBundle.loadString('assets/learning_paths.json');
  return LearningPath.parseAll(source);
});

class LearnProgressNotifier extends Notifier<LearnProgress> {
  @override
  LearnProgress build() =>
      LearnProgress.fromJson(ref.read(appSettingsProvider).learnProgress);

  DateTime _now() => ref.read(clockProvider)();

  Future<void> _save(LearnProgress next) async {
    state = next;
    // Round-trip through JSON so Hive only stores plain maps and lists.
    final plain = jsonDecode(jsonEncode(next.toJson())) as Map;
    await ref.read(appSettingsProvider).setLearnProgress(plain);
  }

  /// Saves a quiz result; returns the XP gained and whether this was the
  /// first pass.
  Future<({int xpGained, bool passedNow})> recordQuiz(
    Lesson lesson,
    int correct,
  ) async {
    final r = state.recordQuiz(lesson, correct, _now());
    await _save(r.progress);
    return (xpGained: r.xpGained, passedNow: r.passedNow);
  }

  Future<void> recordGame(int hits) => _save(state.recordGame(hits, _now()));

  Future<void> recordReplay(double pnl) =>
      _save(state.recordReplay(pnl, _now()));
}

final learnProgressProvider =
    NotifierProvider<LearnProgressNotifier, LearnProgress>(
      LearnProgressNotifier.new,
    );

/// The last 60 days of 5-minute candles for [symbol], used by market replay.
/// Yahoo keeps 5-minute data for about 60 days.
final replayCandlesProvider = FutureProvider.autoDispose
    .family<List<Candle>, String>((ref, symbol) async {
      final (_, candles) = await ref
          .read(marketDataSourceProvider)
          .history(symbol, range: '60d', interval: '5m');
      return candles;
    });
