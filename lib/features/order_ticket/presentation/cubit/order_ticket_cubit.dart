import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/core/errors/failures.dart';
import 'package:stock_trader/core/utils/money.dart';
import 'package:stock_trader/features/market_feed/domain/entities/quote.dart';
import 'package:stock_trader/features/market_feed/domain/repositories/market_feed_repository.dart';
import 'package:stock_trader/features/order_ticket/domain/services/trading_service.dart';
import 'package:stock_trader/features/portfolio/domain/entities/portfolio_entities.dart';

enum OrderSideUi { buy, sell }

class OrderTicketSummary extends Equatable {
  const OrderTicketSummary({
    required this.side,
    required this.ltpLabel,
    required this.walletBalanceLabel,
    required this.heldQuantityLabel,
    required this.orderValueLabel,
    required this.balanceAfterOrderLabel,
    required this.validationError,
  });

  factory OrderTicketSummary.fromState(OrderTicketState state) {
    return OrderTicketSummary(
      side: state.side,
      ltpLabel: state.ltp == null ? '—' : Money.format(state.ltp!),
      walletBalanceLabel: Money.format(state.walletBalance),
      heldQuantityLabel: state.heldQuantity.toString(),
      orderValueLabel: state.orderValueLabel,
      balanceAfterOrderLabel: state.balanceAfterOrderLabel,
      validationError:
          state.quantityError ?? state.balanceError ?? state.sellError,
    );
  }

  final OrderSideUi side;
  final String ltpLabel;
  final String walletBalanceLabel;
  final String heldQuantityLabel;
  final String orderValueLabel;
  final String? balanceAfterOrderLabel;
  final String? validationError;

  @override
  List<Object?> get props => [
        side,
        ltpLabel,
        walletBalanceLabel,
        heldQuantityLabel,
        orderValueLabel,
        balanceAfterOrderLabel,
        validationError,
      ];
}

class OrderTicketState extends Equatable {
  const OrderTicketState({
    required this.symbol,
    this.side = OrderSideUi.buy,
    this.quantityText = '',
    this.ltp,
    required this.walletBalance,
    required this.heldQuantity,
    this.isSubmitting = false,
    this.submitError,
  });

  final String symbol;
  final OrderSideUi side;
  final String quantityText;
  final Decimal? ltp;
  final Decimal walletBalance;
  final Decimal heldQuantity;
  final bool isSubmitting;
  final String? submitError;

  Decimal? get parsedQuantity {
    if (quantityText.trim().isEmpty) return null;
    try {
      final value = Decimal.parse(quantityText.trim());
      if (value <= Decimal.zero) return null;
      if (value != value.truncate()) return null;
      return value;
    } catch (_) {
      return null;
    }
  }

  Decimal get orderValue {
    final qty = parsedQuantity;
    if (qty == null || ltp == null) return Decimal.zero;
    return qty * ltp!;
  }

  String get orderValueLabel {
    if (parsedQuantity == null || ltp == null) return '—';
    return Money.format(orderValue);
  }

  bool get hasValidOrderInputs => parsedQuantity != null && ltp != null;

  Decimal? get balanceAfterOrder {
    if (!hasValidOrderInputs) return null;
    return side == OrderSideUi.buy
        ? walletBalance - orderValue
        : walletBalance + orderValue;
  }

  String? get balanceAfterOrderLabel {
    final after = balanceAfterOrder;
    if (after == null) return null;
    if (balanceError != null || sellError != null) return null;
    return Money.format(after);
  }

  String? get quantityError {
    if (quantityText.trim().isEmpty) return null;
    if (parsedQuantity == null) return 'Enter a positive whole number';
    return null;
  }

  String? get balanceError {
    if (side != OrderSideUi.buy) return null;
    final qty = parsedQuantity;
    if (qty == null || ltp == null) return null;
    if (orderValue > walletBalance) return 'Insufficient balance';
    return null;
  }

  String? get sellError {
    if (side != OrderSideUi.sell) return null;
    final qty = parsedQuantity;
    if (qty == null) return null;
    if (qty > heldQuantity) return 'Insufficient quantity held';
    return null;
  }

  bool get canSubmit =>
      !isSubmitting &&
      parsedQuantity != null &&
      balanceError == null &&
      sellError == null &&
      ltp != null;

  OrderTicketState copyWith({
    OrderSideUi? side,
    String? quantityText,
    Decimal? ltp,
    Decimal? walletBalance,
    Decimal? heldQuantity,
    bool? isSubmitting,
    String? submitError,
    bool clearSubmitError = false,
  }) {
    return OrderTicketState(
      symbol: symbol,
      side: side ?? this.side,
      quantityText: quantityText ?? this.quantityText,
      ltp: ltp ?? this.ltp,
      walletBalance: walletBalance ?? this.walletBalance,
      heldQuantity: heldQuantity ?? this.heldQuantity,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submitError: clearSubmitError ? null : (submitError ?? this.submitError),
    );
  }

  @override
  List<Object?> get props => [
        symbol,
        side,
        quantityText,
        ltp,
        walletBalance,
        heldQuantity,
        isSubmitting,
        submitError,
      ];
}

class OrderTicketCubit extends Cubit<OrderTicketState> {
  OrderTicketCubit({
    required String symbol,
    required MarketFeedRepository marketFeedRepository,
    required TradingService tradingService,
    OrderSideUi initialSide = OrderSideUi.buy,
  })  : _marketFeedRepository = marketFeedRepository,
        _tradingService = tradingService,
        super(
          OrderTicketState(
            symbol: symbol,
            side: initialSide,
            ltp: marketFeedRepository.getQuote(symbol)?.ltp,
            walletBalance: tradingService.walletBalance,
            heldQuantity:
                tradingService.getHolding(symbol)?.quantity ?? Decimal.zero,
          ),
        ) {
    _quoteSub = _marketFeedRepository.watchQuote(symbol).listen(_onQuote);
  }

  final MarketFeedRepository _marketFeedRepository;
  final TradingService _tradingService;
  StreamSubscription<Quote>? _quoteSub;
  Timer? _ltpThrottleTimer;
  Decimal? _pendingLtp;
  bool _livePricePaused = false;

  void _onQuote(Quote quote) {
    if (isClosed || state.isSubmitting || state.ltp == quote.ltp) return;
    _pendingLtp = quote.ltp;
    if (_livePricePaused) return;
    _scheduleLtpEmit();
  }

  void _scheduleLtpEmit() {
    _ltpThrottleTimer?.cancel();
    _ltpThrottleTimer = Timer(const Duration(milliseconds: 200), () {
      _ltpThrottleTimer = null;
      if (isClosed || _pendingLtp == null || _livePricePaused) return;
      emit(state.copyWith(ltp: _pendingLtp));
      _pendingLtp = null;
    });
  }

  void setLivePriceUpdatesPaused(bool paused) {
    if (_livePricePaused == paused) return;
    _livePricePaused = paused;
    if (paused) return;

    _ltpThrottleTimer?.cancel();
    _ltpThrottleTimer = null;
    if (_pendingLtp != null && !isClosed && state.ltp != _pendingLtp) {
      emit(state.copyWith(ltp: _pendingLtp));
    }
    _pendingLtp = null;
  }

  void refreshBalances() {
    emit(
      state.copyWith(
        walletBalance: _tradingService.walletBalance,
        heldQuantity:
            _tradingService.getHolding(state.symbol)?.quantity ?? Decimal.zero,
      ),
    );
  }

  void _syncQuoteAndBalances() {
    _ltpThrottleTimer?.cancel();
    _ltpThrottleTimer = null;
    _pendingLtp = null;
    final quote = _marketFeedRepository.getQuote(state.symbol);
    emit(
      state.copyWith(
        ltp: quote?.ltp ?? state.ltp,
        walletBalance: _tradingService.walletBalance,
        heldQuantity:
            _tradingService.getHolding(state.symbol)?.quantity ?? Decimal.zero,
      ),
    );
  }

  void setSide(OrderSideUi side) {
    if (state.side == side) return;
    _ltpThrottleTimer?.cancel();
    _ltpThrottleTimer = null;
    _pendingLtp = null;
    final quote = _marketFeedRepository.getQuote(state.symbol);
    emit(
      state.copyWith(
        side: side,
        clearSubmitError: true,
        ltp: quote?.ltp ?? state.ltp,
        walletBalance: _tradingService.walletBalance,
        heldQuantity:
            _tradingService.getHolding(state.symbol)?.quantity ?? Decimal.zero,
      ),
    );
  }

  void setQuantity(String value) {
    emit(state.copyWith(quantityText: value, clearSubmitError: true));
  }

  Future<OrderRecord?> submit() async {
    _syncQuoteAndBalances();
    if (!state.canSubmit) return null;

    await _stopQuoteStream();
    emit(state.copyWith(isSubmitting: true, clearSubmitError: true));

    try {
      final order = await _tradingService.submitOrder(
        symbol: state.symbol,
        side: state.side == OrderSideUi.buy ? OrderSide.buy : OrderSide.sell,
        quantity: state.parsedQuantity!,
      );
      if (!isClosed) {
        emit(state.copyWith(isSubmitting: false));
      }
      return order;
    } on OrderFailure catch (e) {
      if (!isClosed) {
        _quoteSub ??= _marketFeedRepository
            .watchQuote(state.symbol)
            .listen(_onQuote);
        _syncQuoteAndBalances();
        emit(state.copyWith(isSubmitting: false, submitError: e.message));
      }
      return null;
    }
  }

  Future<void> _stopQuoteStream() async {
    _ltpThrottleTimer?.cancel();
    _ltpThrottleTimer = null;
    _pendingLtp = null;
    await _quoteSub?.cancel();
    _quoteSub = null;
  }

  @override
  Future<void> close() {
    return _stopQuoteStream().then((_) => super.close());
  }
}
