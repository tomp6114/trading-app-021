import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/app/theme/app_tokens.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/widgets/change_text.dart';
import 'package:trading_app/core/widgets/price_text.dart';

Widget _wrapWithTheme(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(body: child),
  );
}

void main() {
  group('PriceText', () {
    testWidgets('renders INR formatted text with tabular figures', (tester) async {
      await tester.pumpWidget(
        _wrapWithTheme(const PriceText(price: Money.fromRupees(2945, 60))),
      );

      final textWidget = tester.widget<Text>(find.text('₹2,945.60'));
      expect(textWidget.style?.fontFeatures, contains(const FontFeature.tabularFigures()));
      expect(textWidget.style?.color, AppColors.onBackground);
    });
  });

  group('ChangeText', () {
    testWidgets('uses gain/loss/neutral colors paired with sign and arrow', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithTheme(
          const Column(
            children: [
              ChangeText(change: Money(3420), changeBps: 117),
              ChangeText(change: Money(-1845), changeBps: -99),
              ChangeText(change: Money.zero, changeBps: 0),
              ChangeText(
                change: Money(4644050),
                changeBps: 962,
                format: ChangeTextFormat.currencyPnl,
              ),
            ],
          ),
        ),
      );

      final gainText = tester.widget<Text>(find.text('+34.20 (+1.17%) ▲'));
      expect(gainText.style?.color, AppColors.gain);
      expect(gainText.style?.fontFeatures, contains(const FontFeature.tabularFigures()));

      final lossText = tester.widget<Text>(find.text('-18.45 (-0.99%) ▼'));
      expect(lossText.style?.color, AppColors.loss);

      final flatText = tester.widget<Text>(find.text('0.00 (0.00%)'));
      expect(flatText.style?.color, AppColors.textSecondary);

      final pnlText = tester.widget<Text>(find.text('+₹46,440.50 (+9.62%) ▲'));
      expect(pnlText.style?.color, AppColors.gain);
    });
  });
}
