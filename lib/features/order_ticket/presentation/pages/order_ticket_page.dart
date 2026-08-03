import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/app/router.dart';
import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/features/order_ticket/presentation/cubit/order_ticket_cubit.dart';

class OrderTicketPage extends StatelessWidget {
  const OrderTicketPage({
    super.key,
    required this.symbol,
    this.initialSide = OrderSideUi.buy,
  });

  final String symbol;
  final OrderSideUi initialSide;

  @override
  Widget build(BuildContext context) {
    return BlocListener<OrderTicketCubit, OrderTicketState>(
      listenWhen: (previous, current) =>
          previous.submitError != current.submitError,
      listener: (context, state) {
        if (state.submitError != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.submitError!)),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: BlocSelector<OrderTicketCubit, OrderTicketState, String>(
            selector: (state) => state.symbol,
            builder: (context, symbol) => Text('$symbol — Trade'),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            BlocSelector<OrderTicketCubit, OrderTicketState, OrderSideUi>(
              selector: (state) => state.side,
              builder: (context, side) {
                return SegmentedButton<OrderSideUi>(
                  segments: const [
                    ButtonSegment(value: OrderSideUi.buy, label: Text('Buy')),
                    ButtonSegment(value: OrderSideUi.sell, label: Text('Sell')),
                  ],
                  selected: {side},
                  onSelectionChanged: (value) =>
                      context.read<OrderTicketCubit>().setSide(value.first),
                );
              },
            ),
            const SizedBox(height: 20),
            const _OrderSummaryPanel(),
            const SizedBox(height: 12),
            const _QuantityField(),
            const SizedBox(height: 24),
            _SubmitButton(onSubmit: () => _submitOrder(context)),
          ],
        ),
      ),
    );
  }

  static Future<void> _submitOrder(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final cubit = context.read<OrderTicketCubit>();
    if (!cubit.state.canSubmit) return;

    final order = await cubit.submit();
    if (order != null && context.mounted) {
      AppRouter.goToOrderConfirmed(context, order);
    }
  }
}

class _OrderSummaryPanel extends StatelessWidget {
  const _OrderSummaryPanel();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<OrderTicketCubit, OrderTicketState, OrderTicketSummary>(
      selector: OrderTicketSummary.fromState,
      builder: (context, summary) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _InfoRow(label: 'Last traded price', value: summary.ltpLabel),
            _InfoRow(
              label: 'Available balance',
              value: summary.walletBalanceLabel,
            ),
            if (summary.side == OrderSideUi.sell)
              _InfoRow(
                label: 'Quantity held',
                value: summary.heldQuantityLabel,
              ),
            _InfoRow(label: 'Order value', value: summary.orderValueLabel),
            if (summary.balanceAfterOrderLabel != null)
              _InfoRow(
                label: 'Balance after order',
                value: summary.balanceAfterOrderLabel!,
              ),
            if (summary.validationError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 6, 0, 0),
                child: Text(
                  summary.validationError!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _QuantityField extends StatefulWidget {
  const _QuantityField();

  @override
  State<_QuantityField> createState() => _QuantityFieldState();
}

class _QuantityFieldState extends State<_QuantityField> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _focusNode = FocusNode();
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    context
        .read<OrderTicketCubit>()
        .setLivePriceUpdatesPaused(_focusNode.hasFocus);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OrderTicketCubit>();

    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      textInputAction: TextInputAction.done,
      decoration: const InputDecoration(labelText: 'Quantity'),
      onChanged: cubit.setQuantity,
      onSubmitted: (_) => _focusNode.unfocus(),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  const _SubmitButton({required this.onSubmit});

  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OrderTicketCubit, OrderTicketState>(
      buildWhen: (previous, current) =>
          previous.canSubmit != current.canSubmit ||
          previous.isSubmitting != current.isSubmitting,
      builder: (context, state) {
        return FilledButton(
          onPressed: state.canSubmit && !state.isSubmitting ? onSubmit : null,
          child: state.isSubmitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Submit order'),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          Text(
            value,
            style: AppTheme.tabularNums(
              context,
              Theme.of(context).textTheme.titleSmall,
            ),
          ),
        ],
      ),
    );
  }
}
