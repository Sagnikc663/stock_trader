import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:stock_trader/features/market_feed/data/datasources/mock_market_feed.dart';
import 'package:stock_trader/features/market_feed/data/repositories/market_feed_repository_impl.dart';
import 'package:stock_trader/features/market_feed/domain/repositories/market_feed_repository.dart';
import 'package:stock_trader/features/order_ticket/domain/services/trading_service.dart';
import 'package:stock_trader/features/portfolio/data/datasources/local_storage.dart';
import 'package:stock_trader/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:stock_trader/features/watchlist/domain/repositories/watchlist_repository.dart';

final sl = GetIt.instance;

Future<void> setupDependencies() async {
  await Hive.initFlutter();
  final box = await Hive.openBox<dynamic>(HiveStorage.boxName);

  final mockFeed = MockMarketFeed();
  mockFeed.start();

  sl
    ..registerSingleton<Box<dynamic>>(box)
    ..registerSingleton<MockMarketFeed>(mockFeed)
    ..registerSingleton<MarketFeedRepository>(
      MarketFeedRepositoryImpl(mockFeed),
    )
    ..registerSingleton<PortfolioRepository>(PortfolioLocalDataSource(box))
    ..registerSingleton<WatchlistRepository>(WatchlistLocalDataSource(box))
    ..registerSingleton<TradingService>(
      TradingService(sl<PortfolioRepository>(), sl<MarketFeedRepository>()),
    );
}
