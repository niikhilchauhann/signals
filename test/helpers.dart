import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:signals/config/theme/app_theme.dart';

/// Pumps [child] inside the real app theme and waits for bundled fonts to
/// load, so text renders with Inter and Space Grotesk.
Future<void> pumpThemed(
  WidgetTester tester,
  Widget child, {
  bool dark = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? AppTheme.dark : AppTheme.light,
      home: Scaffold(body: child),
    ),
  );
  await tester.runAsync(GoogleFonts.pendingFonts);
  await tester.pumpAndSettle();
}
