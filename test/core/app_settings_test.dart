import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:signals/core/settings/app_settings.dart';

void main() {
  late Directory dir;
  late AppSettings settings;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('settings_test_');
    Hive.init(dir.path);
    settings = await AppSettings.open();
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await dir.delete(recursive: true);
  });

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [appSettingsProvider.overrideWithValue(settings)],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('defaults to the dark theme and no onboarding', () {
    expect(settings.themeMode, ThemeMode.dark);
    expect(settings.onboardingDone, isFalse);
  });

  test('theme choice is saved and survives a restart', () async {
    final c = container();
    await c.read(themeModeProvider.notifier).set(ThemeMode.light);
    expect(c.read(themeModeProvider), ThemeMode.light);

    final reopened = AppSettings(Hive.box(AppSettings.boxName));
    expect(reopened.themeMode, ThemeMode.light);
  });

  test('onboarding answers are stored and flip the provider', () async {
    final c = container();
    expect(c.read(onboardingDoneProvider), isFalse);

    await c
        .read(onboardingDoneProvider.notifier)
        .complete(
          experience: 'beginner',
          interests: ['ipos', 'learning'],
          risk: 'balanced',
        );

    expect(c.read(onboardingDoneProvider), isTrue);
    expect(settings.experience, 'beginner');
    expect(settings.interests, ['ipos', 'learning']);
    expect(settings.risk, 'balanced');
  });
}
