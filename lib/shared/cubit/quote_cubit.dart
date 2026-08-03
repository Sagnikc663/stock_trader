import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/features/market_feed/domain/entities/quote.dart';
import 'package:stock_trader/features/market_feed/domain/repositories/market_feed_repository.dart';

class QuoteCubit extends Cubit<Quote?> {
  QuoteCubit(this._repository, this.symbol)
      : super(_repository.getQuote(symbol)) {
    _subscription = _repository.watchQuote(symbol).listen(emit);
  }

  final MarketFeedRepository _repository;
  final String symbol;
  StreamSubscription<Quote>? _subscription;

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}

class QuoteCubitState extends Equatable {
  const QuoteCubitState(this.quote);

  final Quote? quote;

  @override
  List<Object?> get props => [quote];
}
