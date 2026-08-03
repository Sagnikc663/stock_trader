import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_trader/features/market_feed/data/datasources/mock_market_feed.dart';
import 'package:stock_trader/features/market_feed/data/repositories/market_feed_repository_impl.dart';
import 'package:stock_trader/features/order_ticket/domain/services/trading_service.dart';
import 'package:stock_trader/features/portfolio/domain/entities/portfolio_entities.dart';
import 'package:stock_trader/features/portfolio/domain/repositories/portfolio_repository.dart';

class FakePortfolioRepository implements PortfolioRepository {
  FakePortfolioRepository({
    Decimal? walletBalance,
    this.holdings = const [],
    this.orders = const [],
  }) : walletBalance = walletBalance ?? Decimal.fromInt(100000);

  Decimal walletBalance;
  List<Holding> holdings;
  List<OrderRecord> orders;

  @override
  Decimal getWalletBalance() => walletBalance;

  @override
  Future<void> saveWalletBalance(Decimal balance) async {
    walletBalance = balance;
  }

  @override
  Future<void> ensureInitialWallet() async {}

  @override
  List<Holding> getHoldings() => List<Holding>.from(holdings);

  @override
  Future<void> saveHoldings(List<Holding> holdings) async {
    this.holdings = List<Holding>.from(holdings);
  }

  @override
  List<OrderRecord> getOrders() => List<OrderRecord>.from(orders);

  @override
  Future<void> saveOrders(List<OrderRecord> orders) async {
    this.orders = List<OrderRecord>.from(orders);
  }

  @override
  Future<void> saveTradeResult({
    required Decimal walletBalance,
    required List<Holding> holdings,
    required List<OrderRecord> orders,
  }) async {
    this.walletBalance = walletBalance;
    this.holdings = List<Holding>.from(holdings);
    this.orders = List<OrderRecord>.from(orders);
  }
}

void main() {
  group('Trading workflow cost basis', () {
    late MockMarketFeed feed;
    late MarketFeedRepositoryImpl feedRepo;
    late FakePortfolioRepository portfolio;
    late TradingService trading;

    setUp(() {
      feed = MockMarketFeed();
      feed.start();
      feedRepo = MarketFeedRepositoryImpl(feed);
      portfolio = FakePortfolioRepository();
      trading = TradingService(portfolio, feedRepo);
    });

    tearDown(() {
      feed.dispose();
    });

    test('buy conserves cash plus invested at purchase cost', () async {
      const startingCash = 100000;
      final quantity = Decimal.fromInt(10);
      final fillPrice = feedRepo.getQuote('TCS')!.ltp;
      final buyCost = quantity * fillPrice;

      await trading.submitOrder(
        symbol: 'TCS',
        side: OrderSide.buy,
        quantity: quantity,
      );

      final holding = portfolio.holdings.single;
      final totalInvested = holding.quantity * holding.avgCost;

      expect(portfolio.walletBalance, Decimal.fromInt(startingCash) - buyCost);
      expect(totalInvested, buyCost);
      expect(holding.avgCost, fillPrice);
      expect(portfolio.walletBalance + totalInvested, Decimal.fromInt(startingCash));
    });

    test('partial sell reduces invested by cost basis not sale proceeds', () async {
      final quantity = Decimal.fromInt(10);
      final fillPrice = feedRepo.getQuote('TCS')!.ltp;

      await trading.submitOrder(
        symbol: 'TCS',
        side: OrderSide.buy,
        quantity: quantity,
      );

      final investedBefore =
          portfolio.holdings.single.quantity * portfolio.holdings.single.avgCost;
      final sellQty = Decimal.fromInt(4);

      await trading.submitOrder(
        symbol: 'TCS',
        side: OrderSide.sell,
        quantity: sellQty,
      );

      final holding = portfolio.holdings.single;
      final investedAfter = holding.quantity * holding.avgCost;
      final expectedInvestedAfter = investedBefore - sellQty * fillPrice;

      expect(investedAfter, expectedInvestedAfter);
      expect(holding.avgCost, fillPrice);
      expect(holding.quantity, Decimal.fromInt(6));
    });
  });
}
