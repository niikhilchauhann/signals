import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:signals/features/discover/discover_repository.dart';
import 'package:signals/features/learn/domain/learning.dart';
import 'package:signals/features/learn/domain/replay.dart';
import 'package:signals/features/market/domain/market_models.dart';

void main() {
  final paths = LearningPath.parseAll(
    File('assets/learning_paths.json').readAsStringSync(),
  );
  final articles = ArticleRepository().byId;

  group('Learning content', () {
    test('has the three paths', () {
      expect(paths.map((p) => p.id), ['beginner', 'intermediate', 'advanced']);
    });

    test('every lesson points at a real article', () {
      for (final p in paths) {
        for (final l in p.lessons) {
          expect(articles, contains(l.articleId), reason: '${p.id} lesson');
        }
      }
    });

    test('no article is used twice', () {
      final ids = [
        for (final p in paths)
          for (final l in p.lessons) l.articleId,
      ];
      expect(ids.toSet().length, ids.length);
    });

    test('every quiz question is well formed', () {
      for (final p in paths) {
        for (final l in p.lessons) {
          expect(l.quiz, isNotEmpty, reason: l.articleId);
          for (final q in l.quiz) {
            expect(q.options.length, inInclusiveRange(2, 4));
            expect(q.answer, inInclusiveRange(0, q.options.length - 1));
            expect(q.options.toSet().length, q.options.length);
            expect(q.explanation, isNotEmpty);
          }
        }
      }
    });

    test('no guide is a one-line placeholder any more', () {
      final thin = [
        for (final a in articles.values)
          if (a.sections.length < 2 ||
              a.sections
                      .map((s) => s.body.split(' ').length)
                      .fold(0, (x, y) => x + y) <=
                  50)
            a.title,
      ];
      expect(thin, isEmpty);
    });
  });

  group('LearnProgress', () {
    final lesson = paths.first.lessons.first;
    final day1 = DateTime(2026, 3, 2, 10);

    test('pass mark is two thirds rounded up', () {
      expect(lesson.passMark, 2); // 3 questions
    });

    test('a first pass awards pass XP plus XP per correct answer', () {
      final r = const LearnProgress().recordQuiz(lesson, 2, day1);
      expect(r.passedNow, isTrue);
      expect(r.xpGained, Xp.lessonPassed + 2 * Xp.perCorrect);
      expect(r.progress.passed, contains(lesson.articleId));
      expect(r.progress.perfect, isEmpty);
    });

    test('retakes only award XP for improvement', () {
      final first = const LearnProgress().recordQuiz(lesson, 2, day1);
      final same = first.progress.recordQuiz(lesson, 2, day1);
      expect(same.xpGained, 0);
      expect(same.passedNow, isFalse);
      final better = first.progress.recordQuiz(lesson, 3, day1);
      expect(better.xpGained, Xp.perCorrect);
      expect(better.progress.perfect, contains(lesson.articleId));
      final worse = better.progress.recordQuiz(lesson, 1, day1);
      expect(worse.progress.bestScores[lesson.articleId], 3);
    });

    test('a failed quiz does not unlock the next lesson', () {
      final r = const LearnProgress().recordQuiz(lesson, 1, day1);
      expect(r.passedNow, isFalse);
      expect(r.progress.isUnlocked(paths.first, 1), isFalse);
      expect(r.progress.isUnlocked(paths.first, 0), isTrue);
      final pass = r.progress.recordQuiz(lesson, 3, day1);
      expect(pass.progress.isUnlocked(paths.first, 1), isTrue);
      expect(pass.progress.nextLesson(paths.first), 1);
    });

    test('streak grows on consecutive days and resets after a gap', () {
      var p = const LearnProgress().touch(day1);
      expect(p.streak, 1);
      p = p.touch(day1.add(const Duration(hours: 5)));
      expect(p.streak, 1, reason: 'same day');
      p = p.touch(DateTime(2026, 3, 3, 23, 59));
      expect(p.streak, 2);
      p = p.touch(DateTime(2026, 3, 4, 0, 1));
      expect(p.streak, 3);
      expect(p.bestStreak, 3);
      p = p.touch(DateTime(2026, 3, 6, 9));
      expect(p.streak, 1);
      expect(p.bestStreak, 3);
    });

    test('displayed streak lapses after a full day off', () {
      final p = const LearnProgress().touch(day1);
      expect(p.streakOn(DateTime(2026, 3, 3, 22)), 1);
      expect(p.streakOn(DateTime(2026, 3, 4, 8)), 0);
      expect(p.activeOn(day1), isTrue);
      expect(p.activeOn(DateTime(2026, 3, 3)), isFalse);
    });

    test('levels every 200 XP', () {
      expect(const LearnProgress(xp: 0).level, 1);
      expect(const LearnProgress(xp: 199).level, 1);
      expect(const LearnProgress(xp: 200).level, 2);
      expect(const LearnProgress(xp: 450).levelXp, 50);
    });

    test('games and replays record bests', () {
      var p = const LearnProgress().recordGame(6, day1).recordGame(4, day1);
      expect(p.bestGameScore, 6);
      expect(p.gamesPlayed, 2);
      expect(p.xp, 10 * Xp.perGameHit);
      p = p.recordReplay(-500, day1);
      expect(p.bestReplayPnl, -500);
      p = p.recordReplay(250, day1).recordReplay(-50, day1);
      expect(p.bestReplayPnl, 250);
      expect(p.replaysFinished, 3);
    });

    test('survives a JSON round trip and tolerates junk', () {
      final p = const LearnProgress()
          .recordQuiz(lesson, 3, day1)
          .progress
          .recordGame(7, day1)
          .recordReplay(120.5, day1);
      final back = LearnProgress.fromJson(p.toJson());
      expect(back.toJson(), p.toJson());
      final empty = LearnProgress.fromJson({'xp': 'oops'.length, 'x': 1});
      expect(empty.xp, 4);
      expect(empty.passed, isEmpty);
      expect(empty.lastActive, isNull);
    });

    test('badges reflect progress', () {
      final none = badgesFor(const LearnProgress(), paths);
      expect(none.where((b) => b.earned), isEmpty);
      final p = LearnProgress(
        passed: {for (final l in paths.first.lessons) l.articleId},
        bestStreak: 3,
        bestGameScore: 8,
        bestReplayPnl: 10,
      );
      final earned = {
        for (final b in badgesFor(p, paths))
          if (b.earned) b.id,
      };
      expect(earned, {'first', 'streak3', 'beginner', 'spotter', 'replay'});
    });
  });

  group('Pattern game', () {
    test('rounds have distinct answers and include the answer', () {
      final items = List.generate(30, (i) => i);
      final rounds = buildRounds(
        items,
        Random(1),
        sameKind: (a, b) => a.isEven == b.isEven,
      );
      expect(rounds, hasLength(10));
      expect(rounds.map((r) => r.answer).toSet(), hasLength(10));
      for (final r in rounds) {
        expect(r.options, hasLength(4));
        expect(r.options, contains(r.answer));
        expect(r.options.toSet(), hasLength(4));
        // Decoys share the answer's kind when there are enough of them.
        expect(r.options.every((o) => o.isEven == r.answer.isEven), isTrue);
      }
    });

    test('falls back to other kinds when a kind is small', () {
      final rounds = buildRounds(
        [1, 2, 3, 4, 5, 6],
        Random(2),
        count: 6,
        sameKind: (a, b) => (a == 1) == (b == 1),
      );
      final r = rounds.firstWhere((r) => r.answer == 1);
      expect(r.options, hasLength(4));
      expect(r.options, contains(1));
    });

    test('pattern of the day is stable in a day and changes daily', () {
      final a = patternOfTheDay(DateTime(2026, 5, 1, 1), 30);
      expect(patternOfTheDay(DateTime(2026, 5, 1, 23), 30), a);
      expect(patternOfTheDay(DateTime(2026, 5, 2, 1), 30), isNot(a));
      expect(a, inInclusiveRange(0, 29));
    });
  });

  group('Market replay', () {
    // 09:15 IST is 03:45 UTC.
    Candle c(int day, int slot, double close) => Candle(
      time: DateTime.utc(2026, 3, day, 3, 45).add(Duration(minutes: 5 * slot)),
      open: close,
      high: close,
      low: close,
      close: close,
    );

    test('splits candles into IST sessions', () {
      final candles = [
        for (var i = 0; i < 75; i++) c(2, i, 100),
        for (var i = 0; i < 75; i++) c(3, i, 101),
        for (var i = 0; i < 20; i++) c(4, i, 102), // half day
      ];
      final sessions = splitSessions(candles);
      expect(sessions.map((s) => s.length), [75, 75, 20]);
      final playable = replayableSessions(candles, DateTime.utc(2026, 3, 3, 6));
      expect(playable, hasLength(1), reason: 'today and short days excluded');
      expect(playable.single.first.close, 100);
    });

    test('long trade profit and loss', () {
      var b = const PaperBook().buy(500);
      expect(b.quantity, 200);
      expect(b.unrealized(510), 2000);
      b = b.exit(510);
      expect(b.flat, isTrue);
      expect(b.realized, 2000);
      expect(b.buyingPower, 102000);
    });

    test('short trade profits when price falls', () {
      var b = const PaperBook().short(400);
      expect(b.quantity, -250);
      expect(b.unrealized(390), 2500);
      b = b.exit(410);
      expect(b.realized, -2500);
      expect(b.trades.single.long, isFalse);
    });

    test('only one position at a time', () {
      final b = const PaperBook().buy(100);
      expect(identical(b.buy(90), b), isTrue);
      expect(identical(b.short(90), b), isTrue);
      expect(identical(const PaperBook().exit(10), const PaperBook()), isTrue);
    });

    test('a price above buying power buys nothing', () {
      final b = const PaperBook().buy(200000);
      expect(b.flat, isTrue);
    });
  });
}
