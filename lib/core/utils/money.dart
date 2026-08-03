import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';

class Money {
  Money._();

  static final _formatter = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static String format(Decimal value) {
    final amount = _toFiniteDouble(value);
    if (amount == null) return '—';
    return _formatter.format(amount);
  }

  static String formatChange(Decimal value) {
    final prefix = value >= Decimal.zero ? '+' : '';
    return '$prefix${format(value.abs())}';
  }

  static String formatPercent(Decimal value) {
    final prefix = value >= Decimal.zero ? '+' : '';
    final magnitude = _toFiniteDouble(value.abs());
    if (magnitude != null) {
      final body = magnitude.toStringAsFixed(2);
      if (value < Decimal.zero) {
        return '-$body%';
      }
      return '$prefix$body%';
    }
    return '$prefix${value.toStringAsFixed(2)}%';
  }

  static double? _toFiniteDouble(Decimal value) {
    final direct = value.toDouble();
    if (direct.isFinite) return direct;

    try {
      final scaled = double.parse(value.toStringAsFixed(2));
      if (scaled.isFinite) return scaled;
    } catch (_) {
      // Fall through to null.
    }
    return null;
  }

  static Decimal weightedAverage({
    required Decimal oldQty,
    required Decimal oldAvg,
    required Decimal buyQty,
    required Decimal fillPrice,
  }) {
    if (oldQty == Decimal.zero) return fillPrice;
    final totalCost = oldQty * oldAvg + buyQty * fillPrice;
    final totalQty = oldQty + buyQty;
    return (totalCost / totalQty).toDecimal(scaleOnInfinitePrecision: 10);
  }

  static Decimal pnlPercent({required Decimal pnl, required Decimal invested}) {
    if (invested == Decimal.zero) return Decimal.zero;
    return (pnl * Decimal.fromInt(100) / invested)
        .toDecimal(scaleOnInfinitePrecision: 10);
  }
}
