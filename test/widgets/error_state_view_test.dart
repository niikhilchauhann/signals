import 'package:signals/core/ui/phosphor_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signals/core/errors/app_exception.dart';
import 'package:signals/core/global_widgets/error_state_view.dart';

import '../helpers.dart';

void main() {
  testWidgets('shows the error and calls retry', (tester) async {
    var retried = 0;
    await pumpThemed(
      tester,
      ErrorStateView(
        error: const AppException(AppErrorKind.missingKey, source: 'IndianAPI'),
        onRetry: () => retried++,
      ),
    );

    expect(find.text('API key not set'), findsOneWidget);
    expect(find.textContaining('IndianAPI'), findsOneWidget);
    expect(find.byIcon(PhosphorIconsDuotone.key), findsOneWidget);

    await tester.tap(find.text('Try again'));
    expect(retried, 1);
  });

  testWidgets(
    'describes unknown errors generically and hides retry when absent',
    (tester) async {
      await pumpThemed(
        tester,
        ErrorStateView(error: Exception('raw'), compact: true),
        dark: false,
      );
      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
    },
  );
}
