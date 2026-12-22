import 'dart:convert';
import 'dart:math';

/// One multiple-choice question at the end of a lesson.
class QuizQuestion {
  final String question;
  final List<String> options;
  final int answer;
  final String explanation;

  const QuizQuestion({
    required this.question,
    required this.options,
    required this.answer,
    required this.explanation,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> j) => QuizQuestion(
    question: j['q'] as String,
    options: List<String>.from(j['options'] as List),
    answer: j['answer'] as int,
    explanation: j['explain'] as String? ?? '',
  );
}

/// A lesson: read one article, then answer its quiz.
class Lesson {
  final String articleId;
  final List<QuizQuestion> quiz;

  const Lesson({required this.articleId, required this.quiz});

  /// Correct answers needed to pass: two thirds, rounded up.
  int get passMark => (quiz.length * 2 / 3).ceil();

  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson(
    articleId: j['article'] as String,
    quiz: [
      for (final q in j['quiz'] as List)
        QuizQuestion.fromJson(q as Map<String, dynamic>),
    ],
  );
}

/// An ordered track of lessons, such as Beginner.
class LearningPath {
  final String id;
  final String title;
  final String subtitle;
  final List<Lesson> lessons;

  const LearningPath({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.lessons,
  });

  factory LearningPath.fromJson(Map<String, dynamic> j) => LearningPath(
    id: j['id'] as String,
    title: j['title'] as String,
    subtitle: j['subtitle'] as String? ?? '',
    lessons: [
      for (final l in j['lessons'] as List)
        Lesson.fromJson(l as Map<String, dynamic>),
    ],
  );

  /// Parses the bundled `assets/learning_paths.json`.
  static List<LearningPath> parseAll(String source) {
    final root = jsonDecode(source) as Map<String, dynamic>;
    return [
      for (final p in root['paths'] as List)
        LearningPath.fromJson(p as Map<String, dynamic>),
    ];
  }
}

/// XP awarded for learning activity.
abstract final class Xp {
  static const lessonPassed = 20;
  static const perCorrect = 10;
  static const perGameHit = 2;
  static const replayFinished = 15;

  /// XP needed per level.
  static const perLevel = 200;
}

/// Everything the user has done in Learn, saved locally.
class LearnProgress {
  /// Best number of correct answers per lesson (article id).
  final Map<String, int> bestScores;

  /// Lessons passed at least once.
  final Set<String> passed;

  /// Lessons answered with every question right at least once.
  final Set<String> perfect;
  final int xp;

  /// Consecutive days with activity, as of [lastActive].
  final int streak;
  final int bestStreak;

  /// Local calendar day of the last activity.
  final DateTime? lastActive;
  final int bestGameScore;
  final int gamesPlayed;
  final int replaysFinished;

  /// Best replay result in rupees, or null before the first replay.
  final double? bestReplayPnl;

  const LearnProgress({
    this.bestScores = const {},
    this.passed = const {},
    this.perfect = const {},
    this.xp = 0,
    this.streak = 0,
    this.bestStreak = 0,
    this.lastActive,
    this.bestGameScore = 0,
    this.gamesPlayed = 0,
    this.replaysFinished = 0,
    this.bestReplayPnl,
  });

  int get level => 1 + xp ~/ Xp.perLevel;

  /// XP earned inside the current level, 0 to [Xp.perLevel].
  int get levelXp => xp % Xp.perLevel;

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

  /// The streak as it stands [now]: it lapses after a full day off.
  int streakOn(DateTime now) {
    final last = lastActive;
    if (last == null) return 0;
    final gap = _day(now).difference(_day(last)).inDays;
    return gap <= 1 ? streak : 0;
  }

  /// Whether the user has already done something today.
  bool activeOn(DateTime now) =>
      lastActive != null && _day(lastActive!) == _day(now);

  /// Records activity on [now]'s day, extending or restarting the streak.
  LearnProgress touch(DateTime now) {
    final today = _day(now);
    final last = lastActive == null ? null : _day(lastActive!);
    final gap = last == null ? null : today.difference(last).inDays;
    final next = switch (gap) {
      0 => streak,
      1 => streak + 1,
      _ => 1,
    };
    return copyWith(
      streak: next,
      bestStreak: next > bestStreak ? next : bestStreak,
      lastActive: today,
    );
  }

  /// Records a quiz result and awards XP only for improvement, so retaking a
  /// quiz can't farm XP.
  ({LearnProgress progress, int xpGained, bool passedNow}) recordQuiz(
    Lesson lesson,
    int correct,
    DateTime now,
  ) {
    final id = lesson.articleId;
    final before = bestScores[id] ?? 0;
    final pass = correct >= lesson.passMark;
    final firstPass = pass && !passed.contains(id);
    final gained =
        (correct > before ? (correct - before) * Xp.perCorrect : 0) +
        (firstPass ? Xp.lessonPassed : 0);
    final updated = copyWith(
      bestScores: {...bestScores, id: correct > before ? correct : before},
      passed: pass ? {...passed, id} : passed,
      perfect: correct == lesson.quiz.length ? {...perfect, id} : perfect,
      xp: xp + gained,
    ).touch(now);
    return (progress: updated, xpGained: gained, passedNow: firstPass);
  }

  /// Records a "spot the pattern" round of [hits] correct answers.
  LearnProgress recordGame(int hits, DateTime now) => copyWith(
    xp: xp + hits * Xp.perGameHit,
    bestGameScore: hits > bestGameScore ? hits : bestGameScore,
    gamesPlayed: gamesPlayed + 1,
  ).touch(now);

  /// Records a finished market replay with its profit or loss in rupees.
  LearnProgress recordReplay(double pnl, DateTime now) => copyWith(
    xp: xp + Xp.replayFinished,
    replaysFinished: replaysFinished + 1,
    bestReplayPnl: bestReplayPnl == null || pnl > bestReplayPnl!
        ? pnl
        : bestReplayPnl,
  ).touch(now);

  /// Lesson [index] of [path] opens once the lesson before it is passed.
  bool isUnlocked(LearningPath path, int index) =>
      index == 0 || passed.contains(path.lessons[index - 1].articleId);

  int passedIn(LearningPath path) =>
      path.lessons.where((l) => passed.contains(l.articleId)).length;

  bool completed(LearningPath path) => passedIn(path) == path.lessons.length;

  /// The first lesson not yet passed, or null when the path is complete.
  int? nextLesson(LearningPath path) {
    for (final (i, l) in path.lessons.indexed) {
      if (!passed.contains(l.articleId)) return i;
    }
    return null;
  }

  LearnProgress copyWith({
    Map<String, int>? bestScores,
    Set<String>? passed,
    Set<String>? perfect,
    int? xp,
    int? streak,
    int? bestStreak,
    DateTime? lastActive,
    int? bestGameScore,
    int? gamesPlayed,
    int? replaysFinished,
    double? bestReplayPnl,
  }) => LearnProgress(
    bestScores: bestScores ?? this.bestScores,
    passed: passed ?? this.passed,
    perfect: perfect ?? this.perfect,
    xp: xp ?? this.xp,
    streak: streak ?? this.streak,
    bestStreak: bestStreak ?? this.bestStreak,
    lastActive: lastActive ?? this.lastActive,
    bestGameScore: bestGameScore ?? this.bestGameScore,
    gamesPlayed: gamesPlayed ?? this.gamesPlayed,
    replaysFinished: replaysFinished ?? this.replaysFinished,
    bestReplayPnl: bestReplayPnl ?? this.bestReplayPnl,
  );

  Map<String, dynamic> toJson() => {
    'bestScores': bestScores,
    'passed': passed.toList(),
    'perfect': perfect.toList(),
    'xp': xp,
    'streak': streak,
    'bestStreak': bestStreak,
    'lastActive': lastActive?.toIso8601String(),
    'bestGameScore': bestGameScore,
    'gamesPlayed': gamesPlayed,
    'replaysFinished': replaysFinished,
    'bestReplayPnl': bestReplayPnl,
  };

  /// Reads saved progress, tolerating missing or malformed fields.
  factory LearnProgress.fromJson(Map j) {
    int i(String k) => (j[k] as num?)?.toInt() ?? 0;
    Set<String> s(String k) => {
      for (final v in (j[k] as List? ?? const [])) v.toString(),
    };
    return LearnProgress(
      bestScores: {
        for (final e in ((j['bestScores'] as Map?) ?? const {}).entries)
          e.key.toString(): (e.value as num).toInt(),
      },
      passed: s('passed'),
      perfect: s('perfect'),
      xp: i('xp'),
      streak: i('streak'),
      bestStreak: i('bestStreak'),
      lastActive: DateTime.tryParse(j['lastActive'] as String? ?? ''),
      bestGameScore: i('bestGameScore'),
      gamesPlayed: i('gamesPlayed'),
      replaysFinished: i('replaysFinished'),
      bestReplayPnl: (j['bestReplayPnl'] as num?)?.toDouble(),
    );
  }
}

/// An achievement shown in the Learn tab.
class Badge {
  final String id;
  final String title;
  final String description;
  final bool earned;

  const Badge(this.id, this.title, this.description, this.earned);
}

/// All badges with whether [p] has earned them.
List<Badge> badgesFor(LearnProgress p, List<LearningPath> paths) {
  bool done(String id) => paths.any((x) => x.id == id && p.completed(x));
  return [
    Badge(
      'first',
      'First steps',
      'Pass your first lesson',
      p.passed.isNotEmpty,
    ),
    Badge(
      'perfect',
      'Perfect score',
      'Answer every quiz question right',
      p.perfect.isNotEmpty,
    ),
    Badge('streak3', 'On a roll', 'Learn 3 days in a row', p.bestStreak >= 3),
    Badge(
      'streak7',
      'Week warrior',
      'Learn 7 days in a row',
      p.bestStreak >= 7,
    ),
    Badge(
      'beginner',
      'Foundations',
      'Finish the Beginner path',
      done('beginner'),
    ),
    Badge(
      'intermediate',
      'Chart reader',
      'Finish the Intermediate path',
      done('intermediate'),
    ),
    Badge(
      'advanced',
      'Strategist',
      'Finish the Advanced path',
      done('advanced'),
    ),
    Badge(
      'spotter',
      'Pattern spotter',
      'Score 8 or more in Spot the pattern',
      p.bestGameScore >= 8,
    ),
    Badge(
      'replay',
      'Paper profit',
      'Finish a market replay in profit',
      (p.bestReplayPnl ?? 0) > 0,
    ),
    Badge('xp500', 'Dedicated', 'Earn 500 XP', p.xp >= 500),
  ];
}

/// Index of the pattern featured on [day], stable through the day and
/// different on consecutive days.
int patternOfTheDay(DateTime day, int count) {
  final d = DateTime.utc(day.year, day.month, day.day);
  final days = d.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  return days % count;
}

/// One round of "spot the pattern": the right answer and the choices shown.
typedef GameRound<T> = ({T answer, List<T> options});

/// Builds [count] rounds with distinct answers drawn from [items]. Each round
/// offers up to [choices] options, preferring decoys of the same kind (chart
/// pattern versus candlestick) so the round can't be won by shape alone.
List<GameRound<T>> buildRounds<T>(
  List<T> items,
  Random rng, {
  int count = 10,
  int choices = 4,
  bool Function(T a, T b)? sameKind,
}) {
  final pool = [...items]..shuffle(rng);
  return [
    for (final answer in pool.take(count))
      (
        answer: answer,
        options: () {
          final similar = [
            for (final x in items)
              if (x != answer && (sameKind?.call(x, answer) ?? true)) x,
          ]..shuffle(rng);
          final others = [
            for (final x in items)
              if (x != answer && !similar.contains(x)) x,
          ]..shuffle(rng);
          return [
            answer,
            ...[...similar, ...others].take(choices - 1),
          ]..shuffle(rng);
        }(),
      ),
  ];
}
