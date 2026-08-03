import 'dart:async';
import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';
import 'package:stock_trader/core/constants/app_constants.dart';
import 'package:stock_trader/core/constants/stocks.dart';
import 'package:stock_trader/features/market_feed/domain/entities/quote.dart';
import 'package:stock_trader/features/market_feed/domain/entities/quote_tick.dart';

class MockMarketFeed {
  MockMarketFeed() {
    for (final def in Stocks.definitions) {
      final symbol = def.symbol;
      final quote = Quote(
        symbol: symbol,
        ltp: def.seedPrice,
        previousClose: def.seedPrice,
      );
      _quotes[symbol] = quote;
      _watchControllers[symbol] = StreamController<Quote>.broadcast(
        onListen: () => _replayQuote(symbol),
      );
      _watchStreams[symbol] = _watchControllers[symbol]!.stream;
    }
    _startWatchdog();
  }

  final _random = Random();
  final Map<String, Quote> _quotes = {};
  final Map<String, StreamController<Quote>> _watchControllers = {};
  final Map<String, Stream<Quote>> _watchStreams = {};
  final Map<String, Quote> _pendingPublishes = {};
  final _tickController = StreamController<QuoteTick>.broadcast();

  Timer? _timer;
  Timer? _watchdogTimer;
  DateTime? _lastTickAt;
  bool _stressMode = false;
  bool _flushScheduled = false;

  Stream<QuoteTick> get tickStream => _tickController.stream;

  bool get isStressMode => _stressMode;

  void start() => ensureRunning();

  void ensureRunning() {
    _timer?.cancel();
    _timer = null;
    _lastTickAt ??= DateTime.now();
    _scheduleTimer();
  }

  void setStressMode(bool enabled) {
    if (enabled && !AppConstants.stressModeEnabled) return;

    final turningOff = _stressMode && !enabled;
    _stressMode = enabled && AppConstants.stressModeEnabled;
    _pendingPublishes.clear();
    _flushScheduled = false;
    _timer?.cancel();
    _scheduleTimer();

    if (turningOff) {
      republishAllQuotes();
    }
  }

  void republishAllQuotes() {
    _pendingPublishes.addAll(_quotes);
    _schedulePublishFlush();
  }

  void _replayQuote(String symbol) {
    final current = _quotes[symbol];
    if (current == null) return;
    scheduleMicrotask(() {
      final controller = _watchControllers[symbol];
      if (controller != null && !controller.isClosed) {
        controller.add(current);
      }
    });
  }

  void _schedulePublishFlush() {
    if (_flushScheduled) return;
    _flushScheduled = true;
    scheduleMicrotask(_flushPendingPublishes);
  }

  void _flushPendingPublishes() {
    _flushScheduled = false;
    if (_pendingPublishes.isEmpty) return;

    final batch = Map<String, Quote>.from(_pendingPublishes);
    _pendingPublishes.clear();

    for (final entry in batch.entries) {
      final controller = _watchControllers[entry.key];
      if (controller != null && !controller.isClosed) {
        controller.add(entry.value);
      }
      if (!_tickController.isClosed) {
        _tickController.add(
          QuoteTick(symbol: entry.key, quote: entry.value),
        );
      }
    }
  }

  void _startWatchdog() {
    _watchdogTimer?.cancel();
    _watchdogTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _checkStaleness(),
    );
  }

  void _checkStaleness() {
    final lastTick = _lastTickAt;
    if (lastTick == null) return;

    final intervalMs = _stressMode
        ? AppConstants.stressTickMs
        : AppConstants.normalTickMs;
    final staleAfter = Duration(milliseconds: intervalMs * 2);
    if (DateTime.now().difference(lastTick) > staleAfter) {
      ensureRunning();
      republishAllQuotes();
    }
  }

  void _scheduleTimer() {
    final interval = _stressMode
        ? AppConstants.stressTickMs
        : AppConstants.normalTickMs;
    _timer = Timer.periodic(Duration(milliseconds: interval), (_) => _emitTick());
  }

  void _emitTick() {
    _lastTickAt = DateTime.now();

    // Stress: update every symbol each tick to load-test quote rows.
    // Normal: one random symbol per tick.
    final symbolsToUpdate = _stressMode
        ? List<String>.from(Stocks.symbols)
        : [Stocks.symbols[_random.nextInt(Stocks.symbols.length)]];

    for (final symbol in symbolsToUpdate) {
      final current = _quotes[symbol]!;
      final stepPercent = 0.0005 + _random.nextDouble() * 0.0025;
      final direction = _random.nextBool() ? 1 : -1;
      final signedStep = direction == 1 ? stepPercent : -stepPercent;
      final delta =
          current.ltp * Decimal.parse(signedStep.toStringAsFixed(6));
      var newLtp = current.ltp + delta;
      if (newLtp <= Decimal.zero) {
        newLtp = Decimal.one;
      }

      _queueQuoteUpdate(symbol, current.copyWith(ltp: newLtp));
    }

    _schedulePublishFlush();
  }

  void _queueQuoteUpdate(String symbol, Quote updated) {
    _quotes[symbol] = updated;
    _pendingPublishes[symbol] = updated;
  }

  Quote? getQuote(String symbol) => _quotes[symbol];

  Stream<Quote> watchQuote(String symbol) {
    return _watchStreams[symbol] ?? const Stream.empty();
  }

  List<Quote> getAllQuotes() =>
      Stocks.symbols.map((s) => _quotes[s]!).toList(growable: false);

  @visibleForTesting
  void stopTimerForTest() {
    _timer?.cancel();
    _timer = null;
  }

  @visibleForTesting
  void setLastTickAtForTest(DateTime value) {
    _lastTickAt = value;
  }

  @visibleForTesting
  void checkStalenessForTest() => _checkStaleness();

  @visibleForTesting
  void flushPendingPublishesForTest() => _flushPendingPublishes();

  @visibleForTesting
  int get pendingPublishCount => _pendingPublishes.length;

  void dispose() {
    _timer?.cancel();
    _timer = null;
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    _pendingPublishes.clear();
    for (final controller in _watchControllers.values) {
      controller.close();
    }
    _tickController.close();
  }
}
