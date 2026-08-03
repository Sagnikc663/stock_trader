import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:stock_trader/core/constants/stocks.dart';
import 'package:stock_trader/features/market_feed/domain/repositories/market_feed_repository.dart';
import 'package:stock_trader/features/watchlist/domain/entities/watchlist.dart';
import 'package:stock_trader/features/watchlist/presentation/cubit/watchlists_cubit.dart';
import 'package:stock_trader/shared/widgets/empty_state.dart';
import 'package:stock_trader/shared/widgets/stock_price_cell.dart';
import 'package:stock_trader/app/di.dart';
import 'package:stock_trader/app/router.dart';

class WatchlistHomePage extends StatelessWidget {
  const WatchlistHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WatchlistsCubit, WatchlistsState>(
      builder: (context, state) {
        if (state.watchlists.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Watchlists')),
            body: EmptyState(
              title: 'No watchlists yet',
              message: 'Create a watchlist to track your favourite stocks.',
              actionLabel: 'Create watchlist',
              onAction: () => _showNameDialog(context, isCreate: true),
            ),
            floatingActionButton: FloatingActionButton(
              onPressed: () => _showNameDialog(context, isCreate: true),
              child: const Icon(Icons.add),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Watchlists')),
          body: ListView.builder(
            itemCount: state.watchlists.length,
            itemBuilder: (context, index) {
              final list = state.watchlists[index];
              return ListTile(
                title: Text(list.name),
                visualDensity: VisualDensity.compact,
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                subtitle: Text('${list.orderedSymbols.length} stocks'),
                onTap: () {
                  context.read<WatchlistsCubit>().selectWatchlist(list.id);
                  context.push('/watchlist/${list.id}');
                },
                onLongPress: () => _showWatchlistItemMenu(context, list),
                trailing: IconButton(
                  icon: const Icon(Icons.more_vert),
                  tooltip: 'Watchlist options',
                  onPressed: () => _showWatchlistItemMenu(context, list),
                ),
              );
            },
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _showNameDialog(context, isCreate: true),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }

  Future<void> _showNameDialog(
    BuildContext context, {
    required bool isCreate,
    String? watchlistId,
    String initial = '',
  }) async {
    final controller = TextEditingController(text: initial);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isCreate ? 'New watchlist' : 'Rename watchlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null || !context.mounted) return;
    final cubit = context.read<WatchlistsCubit>();
    if (isCreate) {
      await cubit.createWatchlist(result);
    } else if (watchlistId != null) {
      await cubit.renameWatchlist(watchlistId, result);
    }
  }

  Future<void> _showWatchlistItemMenu(
    BuildContext context,
    Watchlist list,
  ) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final theme = Theme.of(context);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Rename'),
                onTap: () => Navigator.pop(context, 'rename'),
              ),
              ListTile(
                leading: Icon(Icons.delete_outline, color: theme.colorScheme.error),
                title: Text(
                  'Delete',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                onTap: () => Navigator.pop(context, 'delete'),
              ),
            ],
          ),
        );
      },
    );
    if (!context.mounted || action == null) return;

    if (action == 'rename') {
      await _showNameDialog(
        context,
        isCreate: false,
        watchlistId: list.id,
        initial: list.name,
      );
    } else if (action == 'delete') {
      await context.read<WatchlistsCubit>().deleteWatchlist(list.id);
    }
  }
}

class WatchlistDetailPage extends StatefulWidget {
  const WatchlistDetailPage({super.key, required this.watchlistId});

  final String watchlistId;

  @override
  State<WatchlistDetailPage> createState() => _WatchlistDetailPageState();
}

class _WatchlistDetailPageState extends State<WatchlistDetailPage> {
  static const _dragHandleWidth = 32.0;

  bool _reorderMode = false;

  @override
  Widget build(BuildContext context) {
    final feed = sl<MarketFeedRepository>();

    return BlocBuilder<WatchlistsCubit, WatchlistsState>(
      builder: (context, state) {
        final watchlist =
            state.watchlists.firstWhere((w) => w.id == widget.watchlistId);
        final theme = Theme.of(context);

        return Scaffold(
          appBar: AppBar(
            title: Text(watchlist.name),
            actions: [
              IconButton(
                tooltip: _reorderMode ? 'Done reordering' : 'Reorder stocks',
                icon: Icon(
                  Icons.swap_vert,
                  color: _reorderMode ? theme.colorScheme.primary : null,
                ),
                onPressed: () {
                  setState(() => _reorderMode = !_reorderMode);
                },
              ),
              IconButton(
                icon: const Icon(Icons.playlist_add),
                tooltip: 'Add stock',
                onPressed: () => _showStockPicker(
                  context,
                  widget.watchlistId,
                  watchlist.orderedSymbols,
                ),
              ),
            ],
          ),
          body: watchlist.orderedSymbols.isEmpty
              ? EmptyState(
                  title: 'Watchlist is empty',
                  message:
                      'Add stocks from the available list to start tracking live prices.',
                  actionLabel: 'Add stock',
                  onAction: () => _showStockPicker(
                    context,
                    widget.watchlistId,
                    watchlist.orderedSymbols,
                  ),
                )
              : Column(
                  children: [
                    QuoteListHeader(
                      leadingWidth: _reorderMode ? _dragHandleWidth : 0,
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: ReorderableListView.builder(
                        padding: const EdgeInsets.only(top: 4, bottom: 16),
                        itemCount: watchlist.orderedSymbols.length,
                        onReorder: (oldIndex, newIndex) => context
                            .read<WatchlistsCubit>()
                            .reorderSymbol(
                              widget.watchlistId,
                              oldIndex,
                              newIndex,
                            ),
                        itemBuilder: (context, index) {
                          final symbol = watchlist.orderedSymbols[index];
                          return _WatchlistQuoteRow(
                            key: ValueKey(symbol),
                            symbol: symbol,
                            index: index,
                            reorderMode: _reorderMode,
                            watchlistId: widget.watchlistId,
                            feed: feed,
                          );
                        },
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Future<void> _showStockPicker(
    BuildContext context,
    String watchlistId,
    List<String> existing,
  ) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => _StockPickerSheet(existing: existing),
    );

    if (selected != null && context.mounted) {
      await context.read<WatchlistsCubit>().addSymbol(watchlistId, selected);
    }
  }
}

class _WatchlistQuoteRow extends StatelessWidget {
  const _WatchlistQuoteRow({
    super.key,
    required this.symbol,
    required this.index,
    required this.reorderMode,
    required this.watchlistId,
    required this.feed,
  });

  final String symbol;
  final int index;
  final bool reorderMode;
  final String watchlistId;
  final MarketFeedRepository feed;

  @override
  Widget build(BuildContext context) {
    final quoteRow = QuoteStreamRow(
      symbol: symbol,
      watchQuote: feed.watchQuote,
      getQuote: feed.getQuote,
      onTap: reorderMode ? null : () => AppRouter.goTrade(context, symbol),
    );

    if (reorderMode) {
      return ReorderableDragStartListener(
        index: index,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 32,
              child: Icon(
                Icons.drag_handle,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            Expanded(child: quoteRow),
          ],
        ),
      );
    }

    return Dismissible(
      key: ValueKey('dismiss_$symbol'),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: QuoteListLayout.tileHorizontalInset,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => context
          .read<WatchlistsCubit>()
          .removeSymbol(watchlistId, symbol),
      child: quoteRow,
    );
  }
}

class _StockPickerSheet extends StatelessWidget {
  const _StockPickerSheet({required this.existing});

  final List<String> existing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaceColor = theme.colorScheme.surfaceContainerLow;
    final availableCount =
        Stocks.symbols.where((s) => !existing.contains(s)).length;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.55,
      minChildSize: 0.35,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add stock',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$availableCount of ${Stocks.symbols.length} symbols available',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                itemCount: Stocks.symbols.length,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final symbol = Stocks.symbols[index];
                  final alreadyAdded = existing.contains(symbol);

                  return Material(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(12),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: alreadyAdded
                          ? null
                          : () => Navigator.pop(context, symbol),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                symbol,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: alreadyAdded
                                      ? theme.colorScheme.onSurface
                                          .withValues(alpha: 0.45)
                                      : null,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (alreadyAdded)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Added',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              )
                            else
                              Icon(
                                Icons.add_circle_outline,
                                color: theme.colorScheme.primary,
                                size: 22,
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
    );
  }
}
