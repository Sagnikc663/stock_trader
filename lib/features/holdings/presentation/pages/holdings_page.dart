import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/core/utils/money.dart';
import 'package:stock_trader/features/holdings/presentation/cubit/holdings_cubit.dart';
import 'package:stock_trader/shared/widgets/empty_state.dart';
import 'package:stock_trader/app/router.dart';

class HoldingsPage extends StatelessWidget {
  const HoldingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Portfolio'),
        actions: [
          PopupMenuButton<HoldingsSortField>(
            icon: const Icon(Icons.sort),
            onSelected: context.read<HoldingsCubit>().setSort,
            itemBuilder: (context) => const [
              PopupMenuItem(value: HoldingsSortField.pnl, child: Text('Sort by P&L')),
              PopupMenuItem(value: HoldingsSortField.symbol, child: Text('Sort by symbol')),
              PopupMenuItem(
                value: HoldingsSortField.currentValue,
                child: Text('Sort by current value'),
              ),
            ],
          ),
        ],
      ),
      body: BlocBuilder<HoldingsCubit, HoldingsState>(
        builder: (context, state) {
          return Column(
            children: [
              _PortfolioSummaryCard(summary: state.summary),
              if (state.items.isEmpty)
                Expanded(
                  child: EmptyState(
                    title: 'No holdings yet',
                    message:
                        'Buy stocks from the Market tab to build your portfolio.',
                    actionLabel: 'Go to Market',
                    onAction: () => AppRouter.goToMarket(context),
                    icon: Icons.pie_chart_outline,
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    itemCount: state.items.length,
                    itemBuilder: (context, index) {
                      final item = state.items[index];
                      final theme = Theme.of(context);
                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: ValueKey(item.holding.symbol),
                          onTap: () =>
                              AppRouter.goTrade(context, item.holding.symbol),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.holding.symbol,
                                        style: theme.textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Qty ${item.holding.quantity} · Avg ${Money.format(item.holding.avgCost)} · LTP ${Money.format(item.quote.ltp)}',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Inv ${Money.format(item.invested)}',
                                      style: AppTheme.tabularNums(
                                        context,
                                        theme.textTheme.bodySmall?.copyWith(
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      Money.format(item.currentValue),
                                      style: AppTheme.tabularNums(
                                        context,
                                        theme.textTheme.bodyMedium,
                                      ),
                                    ),
                                    Text(
                                      '${Money.formatChange(item.pnl)} (${Money.formatPercent(item.pnlPercent)})',
                                      style: AppTheme.tabularNums(
                                        context,
                                        theme.textTheme.bodySmall?.copyWith(
                                          color: _pnlColor(item.pnl),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

Color _pnlColor(Decimal pnl) =>
    pnl >= Decimal.zero ? AppTheme.gainGreen : AppTheme.lossRed;

class _PortfolioSummaryCard extends StatelessWidget {
  const _PortfolioSummaryCard({required this.summary});

  final PortfolioSummary summary;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Portfolio summary',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            _SummaryRow(
              label: 'Available balance',
              value: Money.format(summary.walletBalance),
            ),
            _SummaryRow(
              label: 'Total invested',
              value: Money.format(summary.totalInvested),
            ),
            _SummaryRow(
              label: 'Current value',
              value: Money.format(summary.totalCurrent),
            ),
            _SummaryRow(
              label: 'Total P&L',
              value:
                  '${Money.formatChange(summary.totalPnl)} (${Money.formatPercent(summary.totalPnlPercent)})',
              valueColor: _pnlColor(summary.totalPnl),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: AppTheme.tabularNums(
              context,
              Theme.of(context).textTheme.bodyMedium?.copyWith(color: valueColor),
            ),
          ),
        ],
      ),
    );
  }
}
