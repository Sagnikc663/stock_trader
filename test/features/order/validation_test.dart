import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_trader/core/utils/money.dart';
import 'package:stock_trader/features/order_ticket/presentation/cubit/order_ticket_cubit.dart';

void main() {
  group('OrderTicketState validation', () {
    test('rejects fractional quantity', () {
      final state = OrderTicketState(
        symbol: 'TCS',
        quantityText: '1.5',
        walletBalance: Decimal.fromInt(100000),
        heldQuantity: Decimal.zero,
      );
      expect(state.parsedQuantity, isNull);
      expect(state.quantityError, isNotNull);
    });

    test('rejects zero quantity', () {
      final state = OrderTicketState(
        symbol: 'TCS',
        quantityText: '0',
        walletBalance: Decimal.fromInt(100000),
        heldQuantity: Decimal.zero,
      );
      expect(state.parsedQuantity, isNull);
    });

    test('blocks buy when balance insufficient', () {
      final state = OrderTicketState(
        symbol: 'TCS',
        side: OrderSideUi.buy,
        quantityText: '100',
        walletBalance: Decimal.fromInt(100),
        heldQuantity: Decimal.zero,
        ltp: Decimal.fromInt(3800),
      );
      expect(state.balanceError, isNotNull);
      expect(state.canSubmit, isFalse);
    });

    test('orderValue equals quantity times ltp', () {
      final state = OrderTicketState(
        symbol: 'TCS',
        quantityText: '10',
        walletBalance: Decimal.fromInt(100000),
        heldQuantity: Decimal.zero,
        ltp: Decimal.fromInt(3800),
      );
      expect(state.orderValue, Decimal.fromInt(38000));
    });

    test('orderValueLabel shows placeholder when quantity empty', () {
      final state = OrderTicketState(
        symbol: 'TCS',
        walletBalance: Decimal.fromInt(100000),
        heldQuantity: Decimal.zero,
        ltp: Decimal.fromInt(3800),
      );
      expect(state.orderValueLabel, '—');
    });

    test('orderValueLabel formats total when quantity and ltp present', () {
      final state = OrderTicketState(
        symbol: 'TCS',
        quantityText: '10',
        walletBalance: Decimal.fromInt(100000),
        heldQuantity: Decimal.zero,
        ltp: Decimal.fromInt(3800),
      );
      expect(state.orderValueLabel, isNot('—'));
      expect(state.orderValueLabel, contains('38'));
    });

    test('canSubmit is true for valid buy order', () {
      final state = OrderTicketState(
        symbol: 'TCS',
        side: OrderSideUi.buy,
        quantityText: '10',
        walletBalance: Decimal.fromInt(100000),
        heldQuantity: Decimal.zero,
        ltp: Decimal.fromInt(3800),
      );
      expect(state.canSubmit, isTrue);
    });

    test('buy balanceAfterOrderLabel is null when balance insufficient', () {
      final state = OrderTicketState(
        symbol: 'TCS',
        side: OrderSideUi.buy,
        quantityText: '100',
        walletBalance: Decimal.fromInt(100),
        heldQuantity: Decimal.zero,
        ltp: Decimal.fromInt(3800),
      );
      expect(state.balanceError, isNotNull);
      expect(state.balanceAfterOrderLabel, isNull);
    });

    test('buy allows exact balance spend with zero remaining preview', () {
      final state = OrderTicketState(
        symbol: 'TCS',
        side: OrderSideUi.buy,
        quantityText: '1',
        walletBalance: Decimal.fromInt(3800),
        heldQuantity: Decimal.zero,
        ltp: Decimal.fromInt(3800),
      );
      expect(state.balanceError, isNull);
      expect(state.balanceAfterOrder, Decimal.zero);
      expect(state.balanceAfterOrderLabel, Money.format(Decimal.zero));
      expect(state.canSubmit, isTrue);
    });

    test('sell balanceAfterOrder equals wallet plus order value', () {
      final state = OrderTicketState(
        symbol: 'TCS',
        side: OrderSideUi.sell,
        quantityText: '5',
        walletBalance: Decimal.fromInt(50000),
        heldQuantity: Decimal.fromInt(10),
        ltp: Decimal.fromInt(3800),
      );
      expect(state.balanceAfterOrder, Decimal.fromInt(69000));
      expect(state.balanceAfterOrderLabel, Money.format(Decimal.fromInt(69000)));
    });

    test('sell balanceAfterOrderLabel is null when quantity exceeds held', () {
      final state = OrderTicketState(
        symbol: 'TCS',
        side: OrderSideUi.sell,
        quantityText: '15',
        walletBalance: Decimal.fromInt(50000),
        heldQuantity: Decimal.fromInt(10),
        ltp: Decimal.fromInt(3800),
      );
      expect(state.sellError, isNotNull);
      expect(state.balanceAfterOrderLabel, isNull);
      expect(state.canSubmit, isFalse);
    });

    test('blocks sell when quantity exceeds held', () {
      final state = OrderTicketState(
        symbol: 'TCS',
        side: OrderSideUi.sell,
        quantityText: '11',
        walletBalance: Decimal.fromInt(50000),
        heldQuantity: Decimal.fromInt(10),
        ltp: Decimal.fromInt(3800),
      );
      expect(state.sellError, isNotNull);
      expect(state.canSubmit, isFalse);
    });

    test('canSubmit is true for valid sell order', () {
      final state = OrderTicketState(
        symbol: 'TCS',
        side: OrderSideUi.sell,
        quantityText: '5',
        walletBalance: Decimal.fromInt(50000),
        heldQuantity: Decimal.fromInt(10),
        ltp: Decimal.fromInt(3800),
      );
      expect(state.sellError, isNull);
      expect(state.canSubmit, isTrue);
    });
  });
}
