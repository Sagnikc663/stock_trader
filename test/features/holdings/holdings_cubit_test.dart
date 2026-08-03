import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_trader/features/holdings/presentation/cubit/holdings_cubit.dart';
import 'package:stock_trader/features/market_feed/data/datasources/mock_market_feed.dart';
import 'package:stock_trader/features/market_feed/data/repositories/market_feed_repository_impl.dart';
import 'package:stock_trader/features/order_ticket/domain/services/trading_service.dart';
import 'package:stock_trader/features/portfolio/domain/entities/portfolio_entities.dart';
import 'package:stock_trader/features/portfolio/domain/repositories/portfolio_repository.dart';

class FakePortfolioRepository implements PortfolioRepository {
  FakePortfolioRepository({
    Decimal? walletBalance,
    this.holdings = const [],
  }) : walletBalance = walletBalance ?? Decimal.fromInt(100000);

  Decimal walletBalance;
  List<Holding> holdings;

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
  List<OrderRecord> getOrders() => [];

  @override
  Future<void> saveOrders(List<OrderRecord> orders) async {}

  @override
  Future<void> saveTradeResult({
    required Decimal walletBalance,
    required List<Holding> holdings,
    required List<OrderRecord> orders,
  }) async {
    this.walletBalance = walletBalance;
    this.holdings = List<Holding>.from(holdings);
  }
}

void main() {
  group('HoldingsCubit', () {
    late MockMarketFeed feed;
    late FakePortfolioRepository portfolio;
    late HoldingsCubit cubit;

    setUp(() async {
      feed = MockMarketFeed();
      feed.start();
      portfolio = FakePortfolioRepository(
        holdings: [
          Holding(
            symbol: 'TCS',
            quantity: Decimal.fromInt(10),
            avgCost: Decimal.fromInt(3800),
          ),
          Holding(
            symbol: 'INFY',
            quantity: Decimal.fromInt(5),
            avgCost: Decimal.fromInt(1600),
          ),
        ],
      );
      cubit = HoldingsCubit(
        portfolio,
        MarketFeedRepositoryImpl(feed),
        TradingService(portfolio, MarketFeedRepositoryImpl(feed)),
      );
      await cubit.reload();
    });

    tearDown(() async {
      await cubit.close();
      feed.dispose();
    });

    test('reload sorts by symbol ascending by default', () {
      expect(cubit.state.sortField, HoldingsSortField.symbol);
      expect(cubit.state.sortDescending, isFalse);
      expect(
        cubit.state.items.map((i) => i.holding.symbol).toList(),
        ['INFY', 'TCS'],
      );
    });

    test('summary includes wallet balance and holding totals', () {
      final summary = cubit.state.summary;
      expect(summary.walletBalance, Decimal.fromInt(100000));
      expect(summary.totalInvested, Decimal.fromInt(46000));
      expect(summary.totalCurrent, greaterThan(Decimal.zero));
    });

    test('empty holdings shows starting wallet and zero invested', () async {
      await cubit.close();
      feed.dispose();

      feed = MockMarketFeed();
      feed.start();
      portfolio = FakePortfolioRepository();
      cubit = HoldingsCubit(
        portfolio,
        MarketFeedRepositoryImpl(feed),
        TradingService(portfolio, MarketFeedRepositoryImpl(feed)),
      );
      await cubit.reload();

      expect(cubit.state.items, isEmpty);
      expect(cubit.state.summary.walletBalance, Decimal.fromInt(100000));
      expect(cubit.state.summary.totalInvested, Decimal.zero);
      expect(cubit.state.summary.totalCurrent, Decimal.zero);
    });

    test('live tick updates preserve list order', () async {
      cubit.setLiveUpdatesEnabled(true);
      final orderBefore = cubit.state.items.map((i) => i.holding.symbol).toList();
      final ltpsBefore = cubit.state.items.map((i) => i.quote.ltp).toList();

      feed.setStressMode(true);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      cubit.flushPendingUpdates();
      feed.setStressMode(false);

      final orderAfter = cubit.state.items.map((i) => i.holding.symbol).toList();
      final ltpsAfter = cubit.state.items.map((i) => i.quote.ltp).toList();

      expect(orderAfter, orderBefore);
      expect(ltpsAfter, isNot(equals(ltpsBefore)));
    });

    test('totalInvested stays stable while current value changes on ticks', () async {
      cubit.setLiveUpdatesEnabled(true);
      final investedBefore = cubit.state.summary.totalInvested;
      final currentBefore = cubit.state.summary.totalCurrent;

      feed.setStressMode(true);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      cubit.flushPendingUpdates();
      feed.setStressMode(false);

      expect(cubit.state.summary.totalInvested, investedBefore);
      expect(cubit.state.summary.totalCurrent, isNot(currentBefore));
    });

    test('setSort reorders list by selected field', () {
      cubit.setSort(HoldingsSortField.pnl);
      final symbols = cubit.state.items.map((i) => i.holding.symbol).toList();
      final pnls = cubit.state.items.map((i) => i.pnl).toList();
      expect(symbols.length, 2);
      expect(pnls[0], greaterThanOrEqualTo(pnls[1]));
    });
  });
}
