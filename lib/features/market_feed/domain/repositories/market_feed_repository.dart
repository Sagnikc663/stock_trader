import 'package:stock_trader/features/market_feed/domain/entities/quote.dart';
import 'package:stock_trader/features/market_feed/domain/entities/quote_tick.dart';

abstract class MarketFeedRepository {
  Stream<QuoteTick> get tickStream;

  Quote? getQuote(String symbol);

  Stream<Quote> watchQuote(String symbol);

  List<Quote> getAllQuotes();

  void setStressMode(bool enabled);

  bool get isStressMode;

  void ensureRunning();

  void republishAllQuotes();
}
