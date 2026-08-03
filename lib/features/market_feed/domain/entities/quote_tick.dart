import 'package:equatable/equatable.dart';
import 'package:stock_trader/features/market_feed/domain/entities/quote.dart';

class QuoteTick extends Equatable {
  const QuoteTick({required this.symbol, required this.quote});

  final String symbol;
  final Quote quote;

  @override
  List<Object?> get props => [symbol, quote];
}
