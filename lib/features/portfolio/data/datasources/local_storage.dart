import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:hive/hive.dart';
import 'package:stock_trader/core/constants/app_constants.dart';
import 'package:stock_trader/features/portfolio/domain/entities/portfolio_entities.dart';
import 'package:stock_trader/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:stock_trader/features/watchlist/domain/entities/watchlist.dart';
import 'package:stock_trader/features/watchlist/domain/repositories/watchlist_repository.dart';

class StorageKeys {
  StorageKeys._();

  static const wallet = 'wallet_balance';
  static const holdings = 'holdings_json';
  static const orders = 'orders_json';
  static const watchlists = 'watchlists_json';
}

class HiveStorage {
  static const boxName = 'stock_trader_box';
}

class PortfolioLocalDataSource implements PortfolioRepository {
  PortfolioLocalDataSource(this._box);

  final Box<dynamic> _box;

  @override
  Decimal getWalletBalance() {
    final raw = _box.get(StorageKeys.wallet) as String?;
    if (raw == null) return AppConstants.startingBalance;
    return Decimal.parse(raw);
  }

  @override
  Future<void> saveWalletBalance(Decimal balance) async {
    await _box.put(StorageKeys.wallet, balance.toString());
  }

  @override
  Future<void> ensureInitialWallet() async {
    if (!_box.containsKey(StorageKeys.wallet)) {
      await _box.put(
        StorageKeys.wallet,
        AppConstants.startingBalance.toString(),
      );
    }
  }

  @override
  List<Holding> getHoldings() {
    final raw = _box.get(StorageKeys.holdings) as String?;
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Holding.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<void> saveHoldings(List<Holding> holdings) async {
    final encoded = jsonEncode(holdings.map((h) => h.toJson()).toList());
    await _box.put(StorageKeys.holdings, encoded);
  }

  @override
  List<OrderRecord> getOrders() {
    final raw = _box.get(StorageKeys.orders) as String?;
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => OrderRecord.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<void> saveOrders(List<OrderRecord> orders) async {
    final encoded = jsonEncode(orders.map((o) => o.toJson()).toList());
    await _box.put(StorageKeys.orders, encoded);
  }

  @override
  Future<void> saveTradeResult({
    required Decimal walletBalance,
    required List<Holding> holdings,
    required List<OrderRecord> orders,
  }) async {
    await _box.putAll({
      StorageKeys.wallet: walletBalance.toString(),
      StorageKeys.holdings:
          jsonEncode(holdings.map((h) => h.toJson()).toList()),
      StorageKeys.orders: jsonEncode(orders.map((o) => o.toJson()).toList()),
    });
  }
}

class WatchlistLocalDataSource implements WatchlistRepository {
  WatchlistLocalDataSource(this._box);

  final Box<dynamic> _box;

  @override
  List<Watchlist> getWatchlists() {
    final raw = _box.get(StorageKeys.watchlists) as String?;
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Watchlist.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<void> saveWatchlists(List<Watchlist> watchlists) async {
    final encoded = jsonEncode(watchlists.map((w) => w.toJson()).toList());
    await _box.put(StorageKeys.watchlists, encoded);
  }
}
