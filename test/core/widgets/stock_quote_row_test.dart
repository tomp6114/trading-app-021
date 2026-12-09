import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/app/theme/app_tokens.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/widgets/stock_quote_row.dart';
import 'package:trading_app/feed/quote.dart';

void main() {
  testWidgets('flashes gainContainer on uptick and lossContainer on downtick', (
    tester,
  ) async {
    final notifier = ValueNotifier<Quote>(
      const Quote(
        symbol: 'TCS',
        ltp: Money.fromRupees(4100),
        prevClose: Money.fromRupees(4100),
      ),
    );
    addTearDown(notifier.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: StockQuoteRow(
            key: const ValueKey('TCS'),
            symbol: 'TCS',
            quoteListenable: notifier,
          ),
        ),
      ),
    );

    expect(find.text('TCS'), findsOneWidget);
    expect(find.text('₹4,100.00'), findsOneWidget);
    expect(find.text('0.00 (0.00%)'), findsOneWidget);

    // Uptick triggers gain flash.
    notifier.value = notifier.value.copyWith(ltp: const Money.fromRupees(4110));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));

    final gainMaterial = tester.widget<Material>(
      find.descendant(
        of: find.byType(StockQuoteRow),
        matching: find.byType(Material),
      ),
    );
    expect(gainMaterial.color, isNot(Colors.transparent));
    expect(find.text('₹4,110.00'), findsOneWidget);
    expect(find.text('+10.00 (+0.24%) ▲'), findsOneWidget);

    // After 180ms flash completes, background returns to transparent.
    await tester.pump(const Duration(milliseconds: 200));
    final settledMaterial = tester.widget<Material>(
      find.descendant(
        of: find.byType(StockQuoteRow),
        matching: find.byType(Material),
      ),
    );
    expect(settledMaterial.color, Colors.transparent);

    // Downtick triggers loss flash.
    notifier.value = notifier.value.copyWith(ltp: const Money.fromRupees(4090));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));

    final lossMaterial = tester.widget<Material>(
      find.descendant(
        of: find.byType(StockQuoteRow),
        matching: find.byType(Material),
      ),
    );
    expect(lossMaterial.color, isNot(Colors.transparent));
    expect(find.text('-10.00 (-0.24%) ▼'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('row meets 48px minimum tap target and triggers onTap', (
    tester,
  ) async {
    final notifier = ValueNotifier<Quote>(
      const Quote(
        symbol: 'RELIANCE',
        ltp: Money.fromRupees(2950),
        prevClose: Money.fromRupees(2950),
      ),
    );
    addTearDown(notifier.dispose);

    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: StockQuoteRow(
            key: const ValueKey('RELIANCE'),
            symbol: 'RELIANCE',
            quoteListenable: notifier,
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    final rowSize = tester.getSize(find.byType(StockQuoteRow));
    expect(rowSize.height, greaterThanOrEqualTo(AppSpacing.tapTarget));

    await tester.tap(find.byType(StockQuoteRow));
    expect(tapped, isTrue);
  });
}
