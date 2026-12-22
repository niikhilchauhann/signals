import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/adapters.dart';

import 'config/api/network_provider.dart';
import 'config/theme/app_theme.dart';
import 'core/app_entry.dart';
import 'core/diagnostics.dart';
import 'core/errors/retry_policy.dart';
import 'core/settings/app_settings.dart';
import 'features/cache_service/data/repository/cache_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Fonts are bundled in assets/google_fonts; never download them at runtime.
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(_fontLicenses);

  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    throw Exception('Error loading .env file: $e');
  }

  await Hive.initFlutter();
  await Hive.openBox<List>('watchlist_box');
  await CacheService.init();
  final settings = await AppSettings.open();
  CrashLog(settings).install();

  runApp(
    ProviderScope(
      retry: appRetryPolicy,
      overrides: [appSettingsProvider.overrideWithValue(settings)],
      child: const SignalsApp(),
    ),
  );
}

Stream<LicenseEntry> _fontLicenses() async* {
  for (final font in ['Inter', 'SpaceGrotesk']) {
    final text = await rootBundle.loadString(
      'assets/google_fonts/$font-OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(['google_fonts', font], text);
  }
}

class SignalsApp extends ConsumerWidget {
  const SignalsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Signals',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      themeAnimationDuration: const Duration(milliseconds: 300),
      home: const ConnectivityWrapper(child: AppEntry()),
    );
  }
}
