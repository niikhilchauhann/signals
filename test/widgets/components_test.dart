import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signals/core/ui/ui.dart';

import '../helpers.dart';

void main() {
  group('Fmt', () {
    test('formats prices with Indian grouping', () {
      expect(Fmt.price(123456.7), '₹1,23,456.70');
      expect(Fmt.decimal(1234567.891), '12,34,567.89');
      expect(Fmt.whole(25609.4), '25,609');
      expect(Fmt.price(null), '—');
    });

    test('formats signed percentages with a true minus sign', () {
      expect(Fmt.percent(1.234), '+1.23%');
      expect(Fmt.percent(-0.5), '−0.50%');
      expect(Fmt.percent(0), '0.00%');
      expect(Fmt.percent(null), '—');
    });

    test('compacts large numbers in lakh and crore', () {
      expect(Fmt.compact(950), '950');
      expect(Fmt.compact(12500), '12.5K');
      expect(Fmt.compact(250000), '2.5L');
      expect(Fmt.compact(90391440), '9.0Cr');
    });

    test('parses API strings', () {
      expect(Fmt.parse('1,234.50'), 1234.5);
      expect(Fmt.parse('+2.3%'), 2.3);
      expect(Fmt.parse('−0.4%'), -0.4);
      expect(Fmt.parse('₹ 99'), 99);
      expect(Fmt.parse(''), isNull);
      expect(Fmt.parse('NA'), isNull);
    });
  });

  group('ChangePill', () {
    testWidgets('shows direction with an arrow and sign, not only color', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        const Column(
          children: [ChangePill(1.234), ChangePill(-0.5), ChangePill(null)],
        ),
      );
      expect(find.text('▲ +1.23%'), findsOneWidget);
      expect(find.text('▼ −0.50%'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      expect(find.bySemanticsLabel('up 1.23 percent'), findsOneWidget);
      expect(find.bySemanticsLabel('down 0.50 percent'), findsOneWidget);
    });
  });

  testWidgets('PriceText renders rupees in Indian format', (tester) async {
    await pumpThemed(tester, const PriceText(123456.7));
    expect(find.text('₹1,23,456.70'), findsOneWidget);
  });

  testWidgets('SignalBadge upper-cases its label', (tester) async {
    await pumpThemed(
      tester,
      const SignalBadge(label: 'Buy', kind: SignalKind.bullish),
    );
    expect(find.text('BUY'), findsOneWidget);
  });

  group('GradientButton', () {
    testWidgets('calls onPressed when enabled', (tester) async {
      var taps = 0;
      await pumpThemed(
        tester,
        GradientButton(label: 'Go', onPressed: () => taps++),
      );
      await tester.tap(find.text('Go'));
      expect(taps, 1);
    });

    testWidgets('is reported disabled and ignores taps without onPressed', (
      tester,
    ) async {
      await pumpThemed(tester, const GradientButton(label: 'Go'));
      await tester.tap(find.text('Go'));
      expect(
        tester.getSemantics(find.bySemanticsLabel('Go')),
        isSemantics(isButton: true, isEnabled: false, hasEnabledState: true),
      );
    });
  });

  testWidgets('AppChipBar reports the tapped option', (tester) async {
    String? picked;
    await pumpThemed(
      tester,
      AppChipBar<String>(
        selected: 'a',
        onSelected: (v) => picked = v,
        options: const [ChipOption('a', 'Alpha'), ChipOption('b', 'Beta')],
      ),
    );
    await tester.tap(find.text('Beta'));
    expect(picked, 'b');
  });

  testWidgets('entrance animation is skipped when the user reduces motion', (
    tester,
  ) async {
    const key = ValueKey('child');
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) => const SizedBox(key: key).entrance(context),
          ),
        ),
      ),
    );
    // No flutter_animate wrapper: the child is rendered directly.
    expect(find.byKey(key), findsOneWidget);
    expect(find.byType(Opacity), findsNothing);
  });
}
