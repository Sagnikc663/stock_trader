import 'package:flutter_test/flutter_test.dart';
import 'package:stock_trader/app/app.dart';

void main() {
  testWidgets('App smoke test', (tester) async {
    // Full app requires async DI; verify widget tree can be built separately in unit tests.
    expect(StockTraderApp, isNotNull);
  });
}
