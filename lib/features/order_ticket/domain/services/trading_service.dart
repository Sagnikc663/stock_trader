import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:stock_trader/core/errors/failures.dart';
import 'package:stock_trader/core/utils/money.dart';
import 'package:stock_trader/features/market_feed/domain/repositories/market_feed_repository.dart';
import 'package:stock_trader/features/portfolio/domain/entities/portfolio_entities.dart';
import 'package:stock_trader/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:uuid/uuid.dart';

class TradingService {
  TradingService(this._portfolioRepository, this._marketFeedRepository);

  final PortfolioRepository _portfolioRepository;
  final MarketFeedRepository _marketFeedRepository;
  final _uuid = const Uuid();
  final _orderCompletedController = StreamController<OrderRecord>.broadcast();

  Stream<OrderRecord> get orderCompletedStream => _orderCompletedController.stream;

  Decimal get walletBalance => _portfolioRepository.getWalletBalance();

  List<Holding> get holdings => _portfolioRepository.getHoldings();

  List<OrderRecord> get orders => _portfolioRepository.getOrders();

  Holding? getHolding(String symbol) {
    try {
      return holdings.firstWhere((h) => h.symbol == symbol);
    } catch (_) {
      return null;
    }
  }

  Future<OrderRecord> submitOrder({
    required String symbol,
    required OrderSide side,
    required Decimal quantity,
  }) async {
    final quote = _marketFeedRepository.getQuote(symbol);
    if (quote == null) {
      throw const OrderFailure('Unknown symbol');
    }

    final fillPrice = quote.ltp;
    final totalValue = quantity * fillPrice;
    var balance = _portfolioRepository.getWalletBalance();
    var currentHoldings = List<Holding>.from(_portfolioRepository.getHoldings());

    if (side == OrderSide.buy) {
      if (totalValue > balance) {
        throw const OrderFailure('Insufficient balance');
      }
      balance -= totalValue;
      final index = currentHoldings.indexWhere((h) => h.symbol == symbol);
      if (index >= 0) {
        final existing = currentHoldings[index];
        currentHoldings[index] = Holding(
          symbol: symbol,
          quantity: existing.quantity + quantity,
          avgCost: Money.weightedAverage(
            oldQty: existing.quantity,
            oldAvg: existing.avgCost,
            buyQty: quantity,
            fillPrice: fillPrice,
          ),
        );
      } else {
        currentHoldings.add(
          Holding(symbol: symbol, quantity: quantity, avgCost: fillPrice),
        );
      }
    } else {
      final index = currentHoldings.indexWhere((h) => h.symbol == symbol);
      if (index < 0) {
        throw const OrderFailure('No holding for this symbol');
      }
      final existing = currentHoldings[index];
      if (quantity > existing.quantity) {
        throw const OrderFailure('Insufficient quantity to sell');
      }
      balance += totalValue;
      final remaining = existing.quantity - quantity;
      if (remaining == Decimal.zero) {
        currentHoldings.removeAt(index);
      } else {
        currentHoldings[index] = existing.copyWith(quantity: remaining);
      }
    }

    final order = OrderRecord(
      id: _uuid.v4(),
      symbol: symbol,
      side: side,
      quantity: quantity,
      fillPrice: fillPrice,
      totalValue: totalValue,
      timestamp: DateTime.now(),
    );

    final orders = List<OrderRecord>.from(_portfolioRepository.getOrders())
      ..insert(0, order);

    await _portfolioRepository.saveTradeResult(
      walletBalance: balance,
      holdings: currentHoldings,
      orders: orders,
    );

    _orderCompletedController.add(order);
    return order;
  }
}
