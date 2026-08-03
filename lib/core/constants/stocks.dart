import 'package:decimal/decimal.dart';

class StockDefinition {
  const StockDefinition({required this.symbol, required this.seedPrice});

  final String symbol;
  final Decimal seedPrice;
}

class Stocks {
  Stocks._();

  static const symbols = [
    'RELIANCE',
    'TCS',
    'INFY',
    'HDFCBANK',
    'ICICIBANK',
    'SBIN',
    'ITC',
    'LT',
    'BHARTIARTL',
    'AXISBANK',
  ];

  static final definitions = [
    StockDefinition(symbol: 'RELIANCE', seedPrice: Decimal.fromInt(2450)),
    StockDefinition(symbol: 'TCS', seedPrice: Decimal.fromInt(3800)),
    StockDefinition(symbol: 'INFY', seedPrice: Decimal.fromInt(1650)),
    StockDefinition(symbol: 'HDFCBANK', seedPrice: Decimal.fromInt(1580)),
    StockDefinition(symbol: 'ICICIBANK', seedPrice: Decimal.fromInt(1120)),
    StockDefinition(symbol: 'SBIN', seedPrice: Decimal.fromInt(820)),
    StockDefinition(symbol: 'ITC', seedPrice: Decimal.fromInt(460)),
    StockDefinition(symbol: 'LT', seedPrice: Decimal.fromInt(3400)),
    StockDefinition(symbol: 'BHARTIARTL', seedPrice: Decimal.fromInt(1580)),
    StockDefinition(symbol: 'AXISBANK', seedPrice: Decimal.fromInt(1180)),
  ];

  static bool isValid(String symbol) => symbols.contains(symbol);
}
