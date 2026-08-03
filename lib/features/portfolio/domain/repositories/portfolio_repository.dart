import 'package:decimal/decimal.dart';
import 'package:stock_trader/features/portfolio/domain/entities/portfolio_entities.dart';

abstract class PortfolioRepository {
  Decimal getWalletBalance();
  Future<void> saveWalletBalance(Decimal balance);
  Future<void> ensureInitialWallet();

  List<Holding> getHoldings();
  Future<void> saveHoldings(List<Holding> holdings);

  List<OrderRecord> getOrders();
  Future<void> saveOrders(List<OrderRecord> orders);

  Future<void> saveTradeResult({
    required Decimal walletBalance,
    required List<Holding> holdings,
    required List<OrderRecord> orders,
  });
}
