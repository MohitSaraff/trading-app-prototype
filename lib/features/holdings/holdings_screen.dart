import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../feed/market_feed.dart';
import '../../providers.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/live_quote.dart';
import '../portfolio/portfolio.dart';
import '../portfolio/portfolio_controller.dart';
import '../ticket/order_ticket_screen.dart';
import 'holdings_sort.dart';

class HoldingsScreen extends ConsumerStatefulWidget {
  const HoldingsScreen({super.key});

  @override
  ConsumerState<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends ConsumerState<HoldingsScreen> {
  var _field = HoldingsSortField.pnl;
  var _descending = true;

  void _onSortTapped(HoldingsSortField field) {
    setState(() {
      if (field == _field) {
        _descending = !_descending;
      } else {
        _field = field;
        _descending = field.defaultDescending;
      }
    });
  }

  static const double _minHeightForPinnedHeader = 420;

  @override
  Widget build(BuildContext context) {
    final portfolio = ref.watch(portfolioProvider);
    final feed = ref.watch(marketFeedProvider);

    if (portfolio.holdings.isEmpty) {
      return EmptyState(
        icon: Icons.pie_chart_outline,
        title: 'No holdings yet',
        message:
            'Buy a stock and it will appear here with live P&L.\n'
            'Wallet balance: ${portfolio.balance.format(symbol: true)}',
        actionLabel: 'Browse market',
        onAction: () =>
            ref.read(homeTabProvider.notifier).select(HomeTab.market),
      );
    }

    final header = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: _Summary(portfolio: portfolio, feed: feed),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final field in HoldingsSortField.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    key: Key('sort-${field.name}'),
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    selected: field == _field,
                    onSelected: (_) => _onSortTapped(field),
                    label: Text(field.label),
                    avatar: field == _field
                        ? Icon(
                            _descending
                                ? Icons.arrow_downward
                                : Icons.arrow_upward,
                            size: 16,
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ),
        const Divider(),
      ],
    );

    // On short screens (phone landscape) a pinned summary would leave no
    // room for rows, so it scrolls away with the list instead.
    return LayoutBuilder(
      builder: (context, constraints) {
        final pinHeader = constraints.maxHeight >= _minHeightForPinnedHeader;
        final list = _SortedHoldingsList(
          holdings: portfolio.holdings,
          feed: feed,
          field: _field,
          descending: _descending,
          header: pinHeader ? null : header,
        );
        if (!pinHeader) return list;
        return Column(
          children: [
            header,
            Expanded(child: list),
          ],
        );
      },
    );
  }
}

/// Totals across all holdings. Listens to the feed's per-pump batch signal
/// and reads the same quotes the rows show, so in every frame the totals
/// equal the sum of the visible rows.
class _Summary extends StatelessWidget {
  const _Summary({required this.portfolio, required this.feed});

  final Portfolio portfolio;
  final MarketFeed feed;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final invested = portfolio.totalInvested;
    return RepaintBoundary(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ListenableBuilder(
            listenable: feed.batch,
            builder: (context, _) {
              var current = Money.zero;
              for (final holding in portfolio.holdings.values) {
                current += holding.valueAt(feed.quote(holding.symbol).ltp);
              }
              final pnl = current - invested;
              final pnlColor = AppColors.forSign(pnl.paise);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _Stat(
                          label: 'Invested',
                          value: invested.format(symbol: true),
                        ),
                      ),
                      Expanded(
                        child: _Stat(
                          key: const Key('summary-current'),
                          label: 'Current value',
                          value: current.format(symbol: true),
                          alignEnd: true,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    children: [
                      Text(
                        'Total P&L',
                        style: text.bodyMedium!.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        pnl.format(symbol: true, sign: true),
                        key: const Key('summary-pnl'),
                        style: text.titleMedium!.copyWith(
                          color: pnlColor,
                          fontWeight: FontWeight.w700,
                          fontFeatures: tabularFigures,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatBasisPoints(pnl.basisPointsOf(invested)),
                        style: text.bodyMedium!.copyWith(
                          color: pnlColor,
                          fontFeatures: tabularFigures,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        'Wallet balance',
                        style: text.bodySmall!.copyWith(color: AppColors.muted),
                      ),
                      const Spacer(),
                      Text(
                        portfolio.balance.format(symbol: true),
                        style: text.bodySmall!.copyWith(
                          color: AppColors.muted,
                          fontFeatures: tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    super.key,
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(label, style: text.bodySmall!.copyWith(color: AppColors.muted)),
        const SizedBox(height: 2),
        Text(
          value,
          style: text.titleMedium!.copyWith(
            fontWeight: FontWeight.w600,
            fontFeatures: tabularFigures,
          ),
        ),
      ],
    );
  }
}

/// Keeps the rows in sort order as prices move.
///
/// The order is recomputed once per feed pump, but the list is rebuilt only
/// when the order actually changes (e.g. one holding's P&L overtakes
/// another's). Between reorders, ticks rebuild just the live cells inside
/// the affected row.
class _SortedHoldingsList extends StatefulWidget {
  const _SortedHoldingsList({
    required this.holdings,
    required this.feed,
    required this.field,
    required this.descending,
    this.header,
  });

  /// Scrolls with the rows as the first item when set.
  final Widget? header;
  final Map<String, Holding> holdings;
  final MarketFeed feed;
  final HoldingsSortField field;
  final bool descending;

  @override
  State<_SortedHoldingsList> createState() => _SortedHoldingsListState();
}

class _SortedHoldingsListState extends State<_SortedHoldingsList> {
  late List<String> _order = _computeOrder();

  @override
  void initState() {
    super.initState();
    widget.feed.batch.addListener(_onPrices);
  }

  @override
  void didUpdateWidget(_SortedHoldingsList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.feed != widget.feed) {
      oldWidget.feed.batch.removeListener(_onPrices);
      widget.feed.batch.addListener(_onPrices);
    }
    _order = _computeOrder();
  }

  @override
  void dispose() {
    widget.feed.batch.removeListener(_onPrices);
    super.dispose();
  }

  List<String> _computeOrder() => sortHoldings(
    widget.holdings.values,
    widget.feed,
    field: widget.field,
    descending: widget.descending,
  );

  void _onPrices() {
    // Symbol order cannot change with price.
    if (widget.field == HoldingsSortField.symbol) return;
    final next = _computeOrder();
    if (!listEquals(next, _order)) setState(() => _order = next);
  }

  @override
  Widget build(BuildContext context) {
    final header = widget.header;
    final offset = header == null ? 0 : 1;
    return ListView.separated(
      key: const PageStorageKey('holdings-list'),
      itemCount: _order.length + offset,
      separatorBuilder: (_, index) =>
          index < offset ? const SizedBox.shrink() : const Divider(indent: 16),
      itemBuilder: (context, index) {
        if (index < offset) return header!;
        final holding = widget.holdings[_order[index - offset]]!;
        return _HoldingRow(key: ValueKey(holding.symbol), holding: holding);
      },
    );
  }
}

class _HoldingRow extends StatelessWidget {
  const _HoldingRow({super.key, required this.holding});

  final Holding holding;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall!.copyWith(
      color: AppColors.muted,
      fontFeatures: tabularFigures,
    );
    final symbol = holding.symbol;
    return RepaintBoundary(
      child: InkWell(
        onTap: () => openOrderTicket(context, symbol),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Static until the next order: symbol, quantity, average.
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      symbol,
                      style: text.titleSmall!.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Qty ${formatQuantity(holding.quantity)}  ·  '
                      'Avg ${holding.averagePrice.format()}',
                      style: muted,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text('LTP', style: muted),
                        LivePrice(
                          symbol: symbol,
                          style: text.bodySmall,
                          showArrow: false,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Live: P&L and current value.
              QuoteBuilder(
                symbol: symbol,
                builder: (context, quote) {
                  final pnl = holding.pnlAt(quote.ltp);
                  final color = AppColors.forSign(pnl.paise);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        pnl.format(symbol: true, sign: true),
                        style: text.titleSmall!.copyWith(
                          color: color,
                          fontWeight: FontWeight.w600,
                          fontFeatures: tabularFigures,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        formatBasisPoints(holding.pnlBasisPointsAt(quote.ltp)),
                        style: muted.copyWith(color: color),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Value ${holding.valueAt(quote.ltp).format(symbol: true)}',
                        style: muted,
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
