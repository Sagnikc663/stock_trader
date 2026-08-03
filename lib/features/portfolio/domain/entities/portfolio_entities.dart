import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

enum OrderSide { buy, sell }

class Holding extends Equatable {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.avgCost,
  });

  final String symbol;
  final Decimal quantity;
  final Decimal avgCost;

  Holding copyWith({Decimal? quantity, Decimal? avgCost}) {
    return Holding(
      symbol: symbol,
      quantity: quantity ?? this.quantity,
      avgCost: avgCost ?? this.avgCost,
    );
  }

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'quantity': quantity.toString(),
        'avgCost': avgCost.toString(),
      };

  factory Holding.fromJson(Map<String, dynamic> json) {
    return Holding(
      symbol: json['symbol'] as String,
      quantity: Decimal.parse(json['quantity'] as String),
      avgCost: Decimal.parse(json['avgCost'] as String),
    );
  }

  @override
  List<Object?> get props => [symbol, quantity, avgCost];
}

class OrderRecord extends Equatable {
  const OrderRecord({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.fillPrice,
    required this.totalValue,
    required this.timestamp,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final Decimal quantity;
  final Decimal fillPrice;
  final Decimal totalValue;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'quantity': quantity.toString(),
        'fillPrice': fillPrice.toString(),
        'totalValue': totalValue.toString(),
        'timestamp': timestamp.toIso8601String(),
      };

  factory OrderRecord.fromJson(Map<String, dynamic> json) {
    return OrderRecord(
      id: json['id'] as String,
      symbol: json['symbol'] as String,
      side: OrderSide.values.byName(json['side'] as String),
      quantity: Decimal.parse(json['quantity'] as String),
      fillPrice: Decimal.parse(json['fillPrice'] as String),
      totalValue: Decimal.parse(json['totalValue'] as String),
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }

  @override
  List<Object?> get props =>
      [id, symbol, side, quantity, fillPrice, totalValue, timestamp];
}
