import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/core/constants/app_constants.dart';
import 'package:stock_trader/core/constants/stocks.dart';
import 'package:stock_trader/features/market_feed/domain/repositories/market_feed_repository.dart';
import 'package:stock_trader/features/market_feed/presentation/cubit/feed_settings_cubit.dart';
import 'package:stock_trader/shared/widgets/stock_price_cell.dart';
import 'package:stock_trader/app/di.dart';
import 'package:stock_trader/app/router.dart';

class LivePricesPage extends StatelessWidget {
  const LivePricesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final feed = sl<MarketFeedRepository>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Market'),
        actions: [
          if (AppConstants.stressModeEnabled)
            BlocBuilder<FeedSettingsCubit, FeedSettingsState>(
              builder: (context, state) {
                return IconButton(
                  // Stress mode: high tick rate, all symbols — debug perf testing only.
                  tooltip: state.stressMode
                      ? 'Disable stress tick rate'
                      : 'Enable stress tick rate (debug)',
                  icon: Icon(
                    state.stressMode ? Icons.speed : Icons.speed_outlined,
                    color: state.stressMode ? Colors.orange : null,
                  ),
                  onPressed: () =>
                      context.read<FeedSettingsCubit>().toggleStressMode(),
                );
              },
            ),
        ],
      ),
      body: Column(
        children: [
          const QuoteListHeader(),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(top: 4, bottom: 16),
              itemCount: Stocks.symbols.length,
              itemBuilder: (context, index) {
                final symbol = Stocks.symbols[index];
                return QuoteStreamRow(
                  key: ValueKey(symbol),
                  symbol: symbol,
                  watchQuote: feed.watchQuote,
                  getQuote: feed.getQuote,
                  onTap: () => AppRouter.goTrade(context, symbol),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
