import 'dart:async';

import 'package:flutter/material.dart';
import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/core/utils/money.dart';
import 'package:stock_trader/features/market_feed/domain/entities/quote.dart';

/// Shared horizontal inset for quote list headers and rows.
abstract final class QuoteListLayout {
  static const tileHorizontalInset = 12.0;
  static const tileContentPadding = 16.0;
  static const headerHorizontalPadding =
      tileHorizontalInset + tileContentPadding;
}

class QuoteListHeader extends StatelessWidget {
  const QuoteListHeader({super.key, this.leadingWidth = 0});

  /// Optional width reserved for a drag-handle column (watchlist reorder mode).
  final double leadingWidth;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        QuoteListLayout.headerHorizontalPadding + leadingWidth,
        8,
        QuoteListLayout.headerHorizontalPadding,
        4,
      ),
      child: Row(
        children: const [
          Expanded(
            flex: 3,
            child: Text(
              'Symbol',
              style: TextStyle(fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'LTP',
              textAlign: TextAlign.right,
              style: TextStyle(fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'Chg',
              textAlign: TextAlign.right,
              style: TextStyle(fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'Chg%',
              textAlign: TextAlign.right,
              style: TextStyle(fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class StockPriceCell extends StatelessWidget {
  const StockPriceCell({super.key, required this.quote, this.compact = false});

  final Quote quote;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final changeColor = quote.isUp ? AppTheme.gainGreen : AppTheme.lossRed;
    final numStyle = AppTheme.tabularNums(
      context,
      compact ? theme.textTheme.bodySmall : theme.textTheme.bodyMedium,
    );
    final symbolStyle = theme.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w600,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QuoteListLayout.tileContentPadding,
        vertical: 12,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              quote.symbol,
              style: symbolStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 2,
            child: _ScaledValueText(
              text: Money.format(quote.ltp),
              style: numStyle,
            ),
          ),
          Expanded(
            flex: 2,
            child: _ScaledValueText(
              text: Money.formatChange(quote.change),
              style: numStyle.copyWith(color: changeColor),
            ),
          ),
          Expanded(
            flex: 2,
            child: _ScaledValueText(
              text: Money.formatPercent(quote.changePercent),
              style: numStyle.copyWith(color: changeColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScaledValueText extends StatelessWidget {
  const _ScaledValueText({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Text(
          text,
          style: style,
          maxLines: 1,
          textAlign: TextAlign.right,
        ),
      ),
    );
  }
}

class QuoteStreamRow extends StatefulWidget {
  const QuoteStreamRow({
    super.key,
    required this.symbol,
    required this.watchQuote,
    required this.getQuote,
    this.onTap,
  });

  final String symbol;
  final Stream<Quote> Function(String) watchQuote;
  final Quote? Function(String) getQuote;
  final VoidCallback? onTap;

  @override
  State<QuoteStreamRow> createState() => _QuoteStreamRowState();
}

class _QuoteStreamRowState extends State<QuoteStreamRow> {
  static final _borderRadius = BorderRadius.circular(12);
  static const _updateThrottleMs = 250;

  StreamSubscription<Quote>? _subscription;
  Timer? _throttleTimer;
  Quote? _quote;
  Quote? _pendingQuote;
  bool _isDisposed = false;

  @override
  void initState() {
    super.initState();
    _quote = widget.getQuote(widget.symbol);
    _subscription = widget.watchQuote(widget.symbol).listen(_onQuote);
  }

  void _onQuote(Quote quote) {
    if (!mounted || _isDisposed) return;

    if (_quote == null) {
      setState(() => _quote = quote);
      return;
    }

    if (_quote!.ltp == quote.ltp) return;

    _pendingQuote = quote;
    _throttleTimer?.cancel();
    _throttleTimer = Timer(
      const Duration(milliseconds: _updateThrottleMs),
      _flushPendingQuote,
    );
  }

  void _flushPendingQuote() {
    _throttleTimer = null;
    if (!mounted || _isDisposed || _pendingQuote == null) return;
    final next = _pendingQuote!;
    _pendingQuote = null;
    if (_quote?.ltp == next.ltp) return;
    setState(() => _quote = next);
  }

  @override
  void dispose() {
    _isDisposed = true;
    _throttleTimer?.cancel();
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final surfaceColor = Theme.of(context).colorScheme.surfaceContainerLow;
    final quote = _quote ?? widget.getQuote(widget.symbol);

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QuoteListLayout.tileHorizontalInset,
          vertical: 4,
        ),
        child: Material(
          color: surfaceColor,
          borderRadius: _borderRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: _borderRadius,
            child: quote == null
                ? Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: QuoteListLayout.tileContentPadding,
                      vertical: 12,
                    ),
                    child: Text(
                      widget.symbol,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  )
                : StockPriceCell(quote: quote),
          ),
        ),
      ),
    );
  }
}
