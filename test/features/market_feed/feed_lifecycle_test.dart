import 'package:flutter_test/flutter_test.dart';
import 'package:stock_trader/core/constants/app_constants.dart';
import 'package:stock_trader/core/constants/stocks.dart';
import 'package:stock_trader/features/market_feed/data/datasources/mock_market_feed.dart';
import 'package:stock_trader/features/market_feed/domain/entities/quote_tick.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MockMarketFeed lifecycle', () {
    test('mock feed emits valid quotes on tick', () async {
      final feed = MockMarketFeed();
      feed.start();

      final tick = await feed.tickStream.first;
      expect(tick.symbol, isNotEmpty);
      expect(feed.getQuote(tick.symbol), isNotNull);

      feed.dispose();
    });

    test('ensureRunning restarts after timer stops', () async {
      final feed = MockMarketFeed();
      feed.ensureRunning();

      await feed.tickStream.first;

      feed.stopTimerForTest();
      feed.ensureRunning();

      final tick = await feed.tickStream.first
          .timeout(const Duration(seconds: 2));
      expect(tick.symbol, isNotEmpty);

      feed.dispose();
    });

    test('watchQuote returns the same stream instance', () {
      final feed = MockMarketFeed();

      expect(identical(feed.watchQuote('TCS'), feed.watchQuote('TCS')), isTrue);

      feed.dispose();
    });

    test('watchQuote emits current quote immediately', () async {
      final feed = MockMarketFeed();
      feed.start();

      final received = <dynamic>[];
      final sub = feed.watchQuote('TCS').listen(received.add);
      await Future<void>.delayed(Duration.zero);

      expect(received, isNotEmpty);
      expect(received.first, feed.getQuote('TCS'));

      await sub.cancel();
      feed.dispose();
    });

    test('watchQuote survives cancel and resubscribe', () async {
      final feed = MockMarketFeed();
      feed.start();

      final stream = feed.watchQuote('TCS');
      final first = stream.listen((_) {});
      await first.cancel();

      final received = <dynamic>[];
      final second = stream.listen(received.add);
      await Future<void>.delayed(Duration.zero);

      expect(received, isNotEmpty);
      expect(received.first, feed.getQuote('TCS'));

      await second.cancel();
      feed.dispose();
    });

    test('republishAllQuotes batches until flush', () async {
      final feed = MockMarketFeed();
      var count = 0;
      final sub = feed.watchQuote('TCS').listen((_) => count++);

      feed.republishAllQuotes();
      expect(count, 0);
      expect(feed.pendingPublishCount, Stocks.symbols.length);

      await Future<void>.delayed(Duration.zero);
      expect(count, greaterThanOrEqualTo(1));
      expect(feed.pendingPublishCount, 0);

      await sub.cancel();
      feed.dispose();
    });

    test('setStressMode is no-op when stress mode disabled', () {
      if (AppConstants.stressModeEnabled) return;

      final feed = MockMarketFeed();
      feed.setStressMode(true);
      expect(feed.isStressMode, isFalse);
      feed.dispose();
    });

    test('staleness watchdog restarts feed when ticks stop', () async {
      final feed = MockMarketFeed();
      feed.start();

      await feed.tickStream.first;

      feed.stopTimerForTest();
      feed.setLastTickAtForTest(
        DateTime.now().subtract(const Duration(seconds: 10)),
      );
      feed.checkStalenessForTest();

      final tick = await feed.tickStream.first
          .timeout(const Duration(seconds: 2));
      expect(tick.symbol, isNotEmpty);

      feed.dispose();
    });

    test('republishAllQuotes emits ticks for holdings', () async {
      final feed = MockMarketFeed();
      feed.start();

      final received = <QuoteTick>[];
      final sub = feed.tickStream.listen(received.add);

      await feed.tickStream.first;
      received.clear();

      feed.republishAllQuotes();
      await Future<void>.delayed(Duration.zero);

      expect(received, isNotEmpty);
      expect(received.every((t) => feed.getQuote(t.symbol) != null), isTrue);

      await sub.cancel();
      feed.dispose();
    });

    test('republishAllQuotes emits to listeners', () async {
      final feed = MockMarketFeed();
      feed.start();

      final received = <dynamic>[];
      final sub = feed.watchQuote('TCS').listen(received.add);

      await feed.tickStream.first;
      received.clear();

      feed.republishAllQuotes();
      await Future<void>.delayed(Duration.zero);

      expect(received, isNotEmpty);
      expect(received.single, feed.getQuote('TCS'));

      await sub.cancel();
      feed.dispose();
    });
  });
}
