import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/feed/quote.dart';
import 'package:trading_app/feed/stock_catalog.dart';

void main() {
  group('StockCatalog', () {
    test('contains the exact 10 NSE stocks with expected starting prices', () {
      expect(StockCatalog.stocks.length, 10);
      expect(StockCatalog.tickSizePaise, 5);

      const expectedPrices = <String, int>{
        'RELIANCE': 295000,
        'TCS': 410000,
        'INFY': 185000,
        'HDFCBANK': 172000,
        'ICICIBANK': 128000,
        'SBIN': 82000,
        'ITC': 46500,
        'LT': 365000,
        'BHARTIARTL': 165000,
        'AXISBANK': 118000,
      };

      expect(StockCatalog.symbols, expectedPrices.keys.toList());
      for (final entry in expectedPrices.entries) {
        final stock = StockCatalog.bySymbol(entry.key);
        expect(stock, isNotNull);
        expect(stock!.exchange, 'NSE');
        expect(stock.prevClose.paise, entry.value);
      }
      expect(StockCatalog.bySymbol('UNKNOWN'), isNull);
    });
  });

  group('Quote', () {
    test('derives change and basis-point change percent accurately', () {
      const quote = Quote(
        symbol: 'RELIANCE',
        ltp: Money.fromRupees(2945, 60),
        prevClose: Money.fromRupees(2911, 40),
      );

      expect(quote.change, const Money(3420));
      expect(quote.changeBps, 117);

      final flat = Quote(
        symbol: 'TCS',
        ltp: const Money.fromRupees(4100),
        prevClose: const Money.fromRupees(4100),
      );
      expect(flat.change, Money.zero);
      expect(flat.changeBps, 0);
    });
  });
}
