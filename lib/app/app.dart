import 'package:flutter/material.dart';
import 'package:stock_trader/app/di.dart';
import 'package:stock_trader/app/router.dart';
import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/features/market_feed/domain/repositories/market_feed_repository.dart';

class StockTraderApp extends StatefulWidget {
  const StockTraderApp({super.key});

  @override
  State<StockTraderApp> createState() => _StockTraderAppState();
}

class _StockTraderAppState extends State<StockTraderApp>
    with WidgetsBindingObserver {
  late final _router = AppRouter.createRouter();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final feed = sl<MarketFeedRepository>();
      feed.ensureRunning();
      feed.republishAllQuotes();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Stock Trader',
      theme: AppTheme.light,
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }
}
