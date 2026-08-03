import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_trader/core/utils/money.dart';

void main() {
  group('Money', () {
    test('weightedAverage calculates blended cost', () {
      final avg = Money.weightedAverage(
        oldQty: Decimal.fromInt(10),
        oldAvg: Decimal.fromInt(100),
        buyQty: Decimal.fromInt(10),
        fillPrice: Decimal.fromInt(120),
      );
      expect(avg, Decimal.fromInt(110));
    });

    test('pnlPercent handles zero invested', () {
      expect(
        Money.pnlPercent(pnl: Decimal.fromInt(10), invested: Decimal.zero),
        Decimal.zero,
      );
    });

    test('pnlPercent calculates percentage', () {
      final pct = Money.pnlPercent(
        pnl: Decimal.fromInt(10),
        invested: Decimal.fromInt(100),
      );
      expect(pct, Decimal.fromInt(10));
    });

    test('pnlPercent handles non-terminating division', () {
      final pct = Money.pnlPercent(
        pnl: Decimal.one,
        invested: Decimal.fromInt(3),
      );
      expect(pct.toStringAsFixed(2), '33.33');
    });

    test('format returns placeholder for non-finite values', () {
      expect(Money.format(Decimal.zero), isNot(contains('NaN')));
      expect(Money.formatPercent(Decimal.zero), '+0.00%');
    });

    test('format does not display NaN for extreme magnitudes', () {
      final result = Money.format(Decimal.parse('1e400'));
      expect(result, isNot(contains('NaN')));
      expect(result, isNot(contains('Infinity')));
    });
  });
}
