import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:stock_trader/app/di.dart';
import 'package:stock_trader/features/holdings/presentation/cubit/holdings_cubit.dart';
import 'package:stock_trader/features/holdings/presentation/pages/holdings_page.dart';
import 'package:stock_trader/features/live_prices/presentation/pages/live_prices_page.dart';
import 'package:stock_trader/features/market_feed/domain/repositories/market_feed_repository.dart';
import 'package:stock_trader/features/market_feed/presentation/cubit/feed_settings_cubit.dart';
import 'package:stock_trader/features/order_ticket/domain/services/trading_service.dart';
import 'package:stock_trader/features/order_ticket/presentation/cubit/order_ticket_cubit.dart';
import 'package:stock_trader/features/order_ticket/presentation/pages/order_confirmation_page.dart';
import 'package:stock_trader/features/order_ticket/presentation/pages/order_ticket_page.dart';
import 'package:stock_trader/features/portfolio/domain/entities/portfolio_entities.dart';
import 'package:stock_trader/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:stock_trader/features/watchlist/presentation/cubit/watchlists_cubit.dart';
import 'package:stock_trader/features/watchlist/presentation/pages/watchlist_pages.dart';
import 'package:stock_trader/features/watchlist/domain/repositories/watchlist_repository.dart';

class AppRouter {
  AppRouter._();

  static final _rootNavigatorKey = GlobalKey<NavigatorState>();
  static final _shellNavigatorKey = GlobalKey<NavigatorState>();

  static GoRouter createRouter() {
    return GoRouter(
      navigatorKey: _rootNavigatorKey,
      initialLocation: '/market',
      routes: [
        ShellRoute(
          navigatorKey: _shellNavigatorKey,
          builder: (context, state, child) => AppShell(child: child),
          routes: [
            GoRoute(
              path: '/watchlist',
              pageBuilder: (context, state) => const NoTransitionPage(
                child: WatchlistHomePage(),
              ),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (context, state) {
                    final id = state.pathParameters['id']!;
                    return WatchlistDetailPage(watchlistId: id);
                  },
                ),
              ],
            ),
            GoRoute(
              path: '/market',
              pageBuilder: (context, state) => const NoTransitionPage(
                child: LivePricesPage(),
              ),
            ),
            GoRoute(
              path: '/portfolio',
              pageBuilder: (context, state) => const NoTransitionPage(
                child: HoldingsPage(),
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/trade/:symbol',
          parentNavigatorKey: _rootNavigatorKey,
          pageBuilder: (context, state) {
            final symbol = state.pathParameters['symbol']!;
            final sideName = state.uri.queryParameters['side'] ?? 'buy';
            final side =
                sideName == 'sell' ? OrderSideUi.sell : OrderSideUi.buy;
            return CustomTransitionPage<void>(
              key: state.pageKey,
              transitionDuration: const Duration(milliseconds: 150),
              reverseTransitionDuration: const Duration(milliseconds: 150),
              transitionsBuilder: (context, animation, _, child) {
                return FadeTransition(opacity: animation, child: child);
              },
              child: BlocProvider(
                create: (_) => OrderTicketCubit(
                  symbol: symbol,
                  marketFeedRepository: sl<MarketFeedRepository>(),
                  tradingService: sl<TradingService>(),
                  initialSide: side,
                ),
                child: OrderTicketPage(symbol: symbol, initialSide: side),
              ),
            );
          },
        ),
        GoRoute(
          path: '/order-confirmed',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) {
            final order = state.extra as OrderRecord?;
            if (order == null) {
              return const Scaffold(
                body: Center(child: Text('Order not found')),
              );
            }
            return OrderConfirmationPage(order: order);
          },
        ),
      ],
    );
  }

  static void goTrade(BuildContext context, String symbol, {String side = 'buy'}) {
    context.push('/trade/$symbol?side=$side');
  }

  static void goToOrderConfirmed(BuildContext context, OrderRecord order) {
    context.replace('/order-confirmed', extra: order);
  }

  static void finishTradeFlow(BuildContext context) {
    context.pop();
  }

  static void goToMarket(BuildContext context) {
    context.go('/market');
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int? _lastTabIndex;
  BuildContext? _providerContext;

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
      final context = _providerContext;
      if (context != null && context.mounted) {
        final holdings = context.read<HoldingsCubit>();
        holdings.resyncLiveFeed();
        holdings.reload();
        holdings.flushPendingUpdates();
      }
    }
  }

  int _indexFromLocation(String location) {
    if (location.startsWith('/watchlist')) return 0;
    if (location.startsWith('/portfolio')) return 2;
    return 1;
  }

  void _syncPortfolioLiveUpdates(BuildContext context, int index) {
    if (_lastTabIndex == index) return;
    _lastTabIndex = index;
    context.read<HoldingsCubit>().setLiveUpdatesEnabled(index == 2);
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final index = _indexFromLocation(location);

    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => FeedSettingsCubit(sl<MarketFeedRepository>())),
        BlocProvider(create: (_) => WatchlistsCubit(sl<WatchlistRepository>())),
        BlocProvider(
          create: (_) => HoldingsCubit(
            sl<PortfolioRepository>(),
            sl<MarketFeedRepository>(),
            sl<TradingService>(),
          ),
        ),
      ],
      child: Builder(
        builder: (providerContext) {
          _providerContext = providerContext;
          _syncPortfolioLiveUpdates(providerContext, index);

          return Scaffold(
            body: widget.child,
            bottomNavigationBar: NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (i) {
                switch (i) {
                  case 0:
                    providerContext.go('/watchlist');
                  case 1:
                    providerContext.go('/market');
                  case 2:
                    providerContext.read<HoldingsCubit>().setLiveUpdatesEnabled(true);
                    providerContext.read<HoldingsCubit>().reload();
                    providerContext.go('/portfolio');
                }
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.star_outline),
                  selectedIcon: Icon(Icons.star),
                  label: 'Watchlist',
                ),
                NavigationDestination(
                  icon: Icon(Icons.show_chart),
                  selectedIcon: Icon(Icons.show_chart),
                  label: 'Market',
                ),
                NavigationDestination(
                  icon: Icon(Icons.account_balance_wallet_outlined),
                  selectedIcon: Icon(Icons.account_balance_wallet),
                  label: 'Portfolio',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
