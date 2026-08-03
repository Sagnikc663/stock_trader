import 'package:stock_trader/features/market_feed/data/datasources/mock_market_feed.dart';
import 'package:stock_trader/features/market_feed/domain/entities/quote.dart';
import 'package:stock_trader/features/market_feed/domain/entities/quote_tick.dart';
import 'package:stock_trader/features/market_feed/domain/repositories/market_feed_repository.dart';

class MarketFeedRepositoryImpl implements MarketFeedRepository {
  MarketFeedRepositoryImpl(this._feed);

  final MockMarketFeed _feed;

  @override
  Stream<QuoteTick> get tickStream => _feed.tickStream;

  @override
  Quote? getQuote(String symbol) => _feed.getQuote(symbol);

  @override
  Stream<Quote> watchQuote(String symbol) => _feed.watchQuote(symbol);

  @override
  List<Quote> getAllQuotes() => _feed.getAllQuotes();

  @override
  void setStressMode(bool enabled) => _feed.setStressMode(enabled);

  @override
  bool get isStressMode => _feed.isStressMode;

  @override
  void ensureRunning() => _feed.ensureRunning();

  @override
  void republishAllQuotes() => _feed.republishAllQuotes();
}
