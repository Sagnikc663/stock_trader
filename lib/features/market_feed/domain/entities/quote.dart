import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

class Quote extends Equatable {
  const Quote({
    required this.symbol,
    required this.ltp,
    required this.previousClose,
  });

  final String symbol;
  final Decimal ltp;
  final Decimal previousClose;

  Decimal get change => ltp - previousClose;

  Decimal get changePercent {
    if (previousClose == Decimal.zero) return Decimal.zero;
    return (change * Decimal.fromInt(100) / previousClose)
        .toDecimal(scaleOnInfinitePrecision: 10);
  }

  bool get isUp => change >= Decimal.zero;

  Quote copyWith({Decimal? ltp}) {
    return Quote(
      symbol: symbol,
      ltp: ltp ?? this.ltp,
      previousClose: previousClose,
    );
  }

  @override
  List<Object?> get props => [symbol, ltp, previousClose];
}
