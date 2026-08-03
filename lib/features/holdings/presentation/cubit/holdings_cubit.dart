import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/core/utils/money.dart';
import 'package:stock_trader/features/market_feed/domain/entities/quote.dart';
import 'package:stock_trader/features/market_feed/domain/entities/quote_tick.dart';
import 'package:stock_trader/features/market_feed/domain/repositories/market_feed_repository.dart';
import 'package:stock_trader/features/order_ticket/domain/services/trading_service.dart';
import 'package:stock_trader/features/portfolio/domain/entities/portfolio_entities.dart';
import 'package:stock_trader/features/portfolio/domain/repositories/portfolio_repository.dart';

enum HoldingsSortField { pnl, symbol, currentValue }

class HoldingView extends Equatable {
  const HoldingView({
    required this.holding,
    required this.quote,
  });

  final Holding holding;
  final Quote quote;

  Decimal get currentValue => holding.quantity * quote.ltp;
  Decimal get invested => holding.quantity * holding.avgCost;
  Decimal get pnl => currentValue - invested;
  Decimal get pnlPercent => Money.pnlPercent(pnl: pnl, invested: invested);

  HoldingView copyWithQuote(Quote newQuote) {
    return HoldingView(holding: holding, quote: newQuote);
  }

  @override
  List<Object?> get props => [holding, quote];
}

class PortfolioSummary extends Equatable {
  const PortfolioSummary({
    required this.walletBalance,
    required this.totalInvested,
    required this.totalCurrent,
    required this.totalPnl,
    required this.totalPnlPercent,
  });

  final Decimal walletBalance;
  final Decimal totalInvested;
  final Decimal totalCurrent;
  final Decimal totalPnl;
  final Decimal totalPnlPercent;

  @override
  List<Object?> get props => [
        walletBalance,
        totalInvested,
        totalCurrent,
        totalPnl,
        totalPnlPercent,
      ];
}

class HoldingsState extends Equatable {
  HoldingsState({
    this.items = const [],
    PortfolioSummary? summary,
    this.sortField = HoldingsSortField.symbol,
    this.sortDescending = false,
  }) : summary = summary ??
            PortfolioSummary(
              walletBalance: Decimal.zero,
              totalInvested: Decimal.zero,
              totalCurrent: Decimal.zero,
              totalPnl: Decimal.zero,
              totalPnlPercent: Decimal.zero,
            );

  final List<HoldingView> items;
  final PortfolioSummary summary;
  final HoldingsSortField sortField;
  final bool sortDescending;

  HoldingsState copyWith({
    List<HoldingView>? items,
    PortfolioSummary? summary,
    HoldingsSortField? sortField,
    bool? sortDescending,
  }) {
    return HoldingsState(
      items: items ?? this.items,
      summary: summary ?? this.summary,
      sortField: sortField ?? this.sortField,
      sortDescending: sortDescending ?? this.sortDescending,
    );
  }

  @override
  List<Object?> get props => [items, summary, sortField, sortDescending];
}

class HoldingsCubit extends Cubit<HoldingsState> {
  HoldingsCubit(
    this._portfolioRepository,
    this._marketFeedRepository,
    this._tradingService,
  ) : super(HoldingsState()) {
    unawaited(reload());
    _orderSub = _tradingService.orderCompletedStream.listen((_) => reload());
  }

  final PortfolioRepository _portfolioRepository;
  final MarketFeedRepository _marketFeedRepository;
  final TradingService _tradingService;
  StreamSubscription<QuoteTick>? _tickSub;
  StreamSubscription<OrderRecord>? _orderSub;
  Timer? _tickBatchTimer;
  final Map<String, Quote> _pendingQuoteUpdates = {};
  bool _liveUpdatesEnabled = false;

  void setLiveUpdatesEnabled(bool enabled) {
    if (_liveUpdatesEnabled == enabled) return;
    _liveUpdatesEnabled = enabled;
    if (!enabled) {
      _tickSub?.cancel();
      _tickSub = null;
      _tickBatchTimer?.cancel();
      _tickBatchTimer = null;
      _pendingQuoteUpdates.clear();
      return;
    }
    _tickSub ??= _marketFeedRepository.tickStream.listen(_onTick);
    unawaited(reload());
  }

  Future<void> reload() async {
    await _portfolioRepository.ensureInitialWallet();
    final holdings = _portfolioRepository.getHoldings();
    final items = holdings
        .map((h) {
          final quote = _marketFeedRepository.getQuote(h.symbol);
          if (quote == null) return null;
          return HoldingView(holding: h, quote: quote);
        })
        .whereType<HoldingView>()
        .toList();
    _emitSorted(items);
  }

  void _onTick(QuoteTick tick) {
    if (!_liveUpdatesEnabled) return;
    if (!state.items.any((i) => i.holding.symbol == tick.symbol)) return;

    _pendingQuoteUpdates[tick.symbol] = tick.quote;
    _tickBatchTimer?.cancel();
    _tickBatchTimer = Timer(const Duration(milliseconds: 150), _flushTickBatch);
  }

  void flushPendingUpdates() {
    _tickBatchTimer?.cancel();
    _tickBatchTimer = null;
    if (_pendingQuoteUpdates.isNotEmpty) {
      _flushTickBatch();
    }
  }

  void resyncLiveFeed() {
    if (!_liveUpdatesEnabled) return;
    _tickSub?.cancel();
    _tickSub = _marketFeedRepository.tickStream.listen(_onTick);
  }

  void _flushTickBatch() {
    _tickBatchTimer = null;
    if (!_liveUpdatesEnabled || _pendingQuoteUpdates.isEmpty || isClosed) {
      _pendingQuoteUpdates.clear();
      return;
    }

    final updated = List<HoldingView>.from(state.items);
    var changed = false;
    for (var index = 0; index < updated.length; index++) {
      final symbol = updated[index].holding.symbol;
      final quote = _pendingQuoteUpdates[symbol];
      if (quote == null) continue;
      if (updated[index].quote.ltp == quote.ltp) continue;
      updated[index] = updated[index].copyWithQuote(quote);
      changed = true;
    }
    _pendingQuoteUpdates.clear();

    if (changed) {
      _emitUpdated(updated);
    }
  }

  void setSort(HoldingsSortField field) {
    if (state.sortField == field) {
      emit(state.copyWith(sortDescending: !state.sortDescending));
    } else {
      emit(state.copyWith(sortField: field, sortDescending: true));
    }
    _emitSorted(state.items);
  }

  Decimal _computeTotalInvested(List<HoldingView> items) {
    var total = Decimal.zero;
    for (final item in items) {
      total += item.holding.quantity * item.holding.avgCost;
    }
    return total;
  }

  PortfolioSummary _computeSummary(List<HoldingView> items) {
    final totalInvested = _computeTotalInvested(items);
    var totalCurrent = Decimal.zero;
    for (final item in items) {
      totalCurrent += item.currentValue;
    }
    final totalPnl = totalCurrent - totalInvested;
    return PortfolioSummary(
      walletBalance: _portfolioRepository.getWalletBalance(),
      totalInvested: totalInvested,
      totalCurrent: totalCurrent,
      totalPnl: totalPnl,
      totalPnlPercent: Money.pnlPercent(pnl: totalPnl, invested: totalInvested),
    );
  }

  void _emitUpdated(List<HoldingView> items) {
    final summary = _computeSummary(items);
    final next = state.copyWith(items: items, summary: summary);
    if (next == state) return;
    emit(next);
  }

  void _emitSorted(List<HoldingView> items) {
    final sorted = List<HoldingView>.from(items);
    final sortField = state.sortField;
    final descending = state.sortDescending;

    sorted.sort((a, b) {
      late int cmp;
      switch (sortField) {
        case HoldingsSortField.symbol:
          cmp = a.holding.symbol.compareTo(b.holding.symbol);
        case HoldingsSortField.currentValue:
          cmp = a.currentValue.compareTo(b.currentValue);
        case HoldingsSortField.pnl:
          cmp = a.pnl.compareTo(b.pnl);
      }
      return descending ? -cmp : cmp;
    });

    final summary = _computeSummary(sorted);
    final next = state.copyWith(items: sorted, summary: summary);
    if (next == state) return;
    emit(next);
  }

  @override
  Future<void> close() {
    _tickBatchTimer?.cancel();
    _tickSub?.cancel();
    _orderSub?.cancel();
    return super.close();
  }
}
