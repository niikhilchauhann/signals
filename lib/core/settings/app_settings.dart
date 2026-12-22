import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Persisted user preferences (theme, onboarding answers).
class AppSettings {
  static const boxName = 'settings';

  static const _themeKey = 'themeMode';
  static const _onboardedKey = 'onboardingDone';
  static const _experienceKey = 'experience';
  static const _interestsKey = 'interests';
  static const _riskKey = 'risk';
  static const _recentKey = 'recentSearches';
  static const _learnKey = 'learnProgress';

  final Box _box;

  AppSettings(this._box);

  /// Opens the settings box. Call once during app start.
  static Future<AppSettings> open() async =>
      AppSettings(await Hive.openBox(boxName));

  /// Dark by default: the app is designed dark-first.
  ThemeMode get themeMode => switch (_box.get(_themeKey)) {
    'light' => ThemeMode.light,
    'system' => ThemeMode.system,
    _ => ThemeMode.dark,
  };

  Future<void> setThemeMode(ThemeMode mode) => _box.put(_themeKey, mode.name);

  bool get onboardingDone =>
      _box.get(_onboardedKey, defaultValue: false) as bool;

  String? get experience => _box.get(_experienceKey) as String?;
  List<String> get interests => List<String>.from(
    _box.get(_interestsKey, defaultValue: const <String>[]),
  );
  String? get risk => _box.get(_riskKey) as String?;

  /// Recently opened symbols, newest first, as raw JSON maps.
  List<Map> get recentSearches =>
      List<Map>.from(_box.get(_recentKey, defaultValue: const <Map>[]) as List);

  Future<void> setRecentSearches(List<Map> items) =>
      _box.put(_recentKey, items);

  /// Learning progress (lessons, XP, streak, game scores) as a JSON map.
  Map get learnProgress => (_box.get(_learnKey) as Map?) ?? const {};

  Future<void> setLearnProgress(Map value) => _box.put(_learnKey, value);

  /// Any feature's saved JSON value (paper account, alerts, profile…).
  Object? json(String key) => _box.get('json:$key');

  /// Saves a plain JSON value (maps, lists, strings, numbers, bools).
  Future<void> setJson(String key, Object? value) =>
      _box.put('json:$key', value);

  Future<void> setExperience(String value) => _box.put(_experienceKey, value);

  /// Everything stored in settings, for "Export my data".
  Map<String, Object?> exportAll() => {
    for (final k in _box.keys) k.toString(): _box.get(k),
  };

  /// Erases all settings and saved data.
  Future<void> clearAll() => _box.clear();

  Future<void> completeOnboarding({
    required String experience,
    required List<String> interests,
    required String risk,
  }) async {
    await _box.putAll({
      _experienceKey: experience,
      _interestsKey: interests,
      _riskKey: risk,
      _onboardedKey: true,
    });
  }
}

/// Overridden in `main()` with the opened settings.
final appSettingsProvider = Provider<AppSettings>(
  (ref) => throw UnimplementedError('appSettingsProvider must be overridden'),
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.read(appSettingsProvider).themeMode;

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await ref.read(appSettingsProvider).setThemeMode(mode);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class OnboardingNotifier extends Notifier<bool> {
  @override
  bool build() => ref.read(appSettingsProvider).onboardingDone;

  Future<void> complete({
    required String experience,
    required List<String> interests,
    required String risk,
  }) async {
    await ref
        .read(appSettingsProvider)
        .completeOnboarding(
          experience: experience,
          interests: interests,
          risk: risk,
        );
    state = true;
  }
}

/// Whether the user has finished onboarding.
final onboardingDoneProvider = NotifierProvider<OnboardingNotifier, bool>(
  OnboardingNotifier.new,
);
