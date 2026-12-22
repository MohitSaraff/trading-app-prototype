import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/stocks.dart';
import '../../widgets/live_quote.dart';
import '../portfolio/order_validation.dart';
import '../portfolio/portfolio.dart';
import '../portfolio/portfolio_controller.dart';
import 'order_confirmation_screen.dart';

/// Opens the Buy/Sell ticket pre-filled with [symbol].
Future<void> openOrderTicket(
  BuildContext context,
  String symbol, {
  OrderSide side = OrderSide.buy,
}) {
  // A lingering "Undo" from the list must not cover the order button.
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  return Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => OrderTicketScreen(symbol: symbol, initialSide: side),
    ),
  );
}

class OrderTicketScreen extends ConsumerStatefulWidget {
  const OrderTicketScreen({
    super.key,
    required this.symbol,
    this.initialSide = OrderSide.buy,
  });

  final String symbol;
  final OrderSide initialSide;

  @override
  ConsumerState<OrderTicketScreen> createState() => _OrderTicketScreenState();
}

class _OrderTicketScreenState extends ConsumerState<OrderTicketScreen> {
  final _quantityController = TextEditingController();
  late OrderSide _side = widget.initialSide;

  /// Rejection from the last submit attempt (e.g. the price ticked up past
  /// the balance between the last frame and the tap).
  String? _submitError;

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  void _submit(int quantity) {
    final result = ref
        .read(portfolioProvider.notifier)
        .placeOrder(symbol: widget.symbol, side: _side, quantity: quantity);
    switch (result) {
      case OrderPlaced(:final order):
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => OrderConfirmationScreen(order: order),
          ),
        );
      case OrderRejected(:final reason):
        setState(() => _submitError = reason);
    }
  }

  @override
  Widget build(BuildContext context) {
    final symbol = widget.symbol;
    final portfolio = ref.watch(portfolioProvider);
    final held = portfolio.quantityHeld(symbol);
    final text = Theme.of(context).textTheme;
    final sideColor = _side == OrderSide.buy ? AppColors.up : AppColors.down;
    final parsed = parseQuantity(_quantityController.text);
    final untouched = _quantityController.text.trim().isEmpty;

    return Scaffold(
      appBar: AppBar(title: Text('${_side.label} $symbol')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            // Everything that depends on the price lives under this builder,
            // so each tick re-validates and re-prices the open ticket.
            child: QuoteBuilder(
              symbol: symbol,
              builder: (context, quote) {
                final quantity = parsed.quantity;
                final orderError = quantity == null
                    ? null
                    : validateOrder(
                        portfolio: portfolio,
                        symbol: symbol,
                        side: _side,
                        quantity: quantity,
                        price: quote.ltp,
                      );
                final error = untouched
                    ? null
                    : parsed.error ?? orderError ?? _submitError;
                final canSubmit =
                    quantity != null &&
                    parsed.error == null &&
                    orderError == null;
                final value = quantity == null ? null : quote.ltp * quantity;
                final maxBuy = portfolio.balance.paise ~/ quote.ltp.paise;

                return Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          _Header(symbol: symbol),
                          const SizedBox(height: 20),
                          SegmentedButton<OrderSide>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                value: OrderSide.buy,
                                label: Text('Buy'),
                              ),
                              ButtonSegment(
                                value: OrderSide.sell,
                                label: Text('Sell'),
                              ),
                            ],
                            selected: {_side},
                            style: SegmentedButton.styleFrom(
                              selectedBackgroundColor: sideColor.withValues(
                                alpha: 0.22,
                              ),
                              selectedForegroundColor: sideColor,
                            ),
                            onSelectionChanged: (selection) => setState(() {
                              _side = selection.first;
                              _submitError = null;
                            }),
                          ),
                          const SizedBox(height: 20),
                          TextField(
                            key: const Key('quantity-field'),
                            controller: _quantityController,
                            autofocus: true,
                            keyboardType: const TextInputType.numberWithOptions(
                              signed: true,
                              decimal: true,
                            ),
                            textInputAction: TextInputAction.done,
                            style: text.titleLarge!.copyWith(
                              fontFeatures: tabularFigures,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Quantity',
                              hintText: '0',
                              border: const OutlineInputBorder(),
                              errorText: error,
                              errorMaxLines: 3,
                              helperText: _side == OrderSide.buy
                                  ? 'Can buy up to ${formatQuantity(maxBuy)} '
                                        'at this price'
                                  : 'Holding ${formatQuantity(held)} '
                                        '${held == 1 ? 'share' : 'shares'}',
                              suffixIcon: TextButton(
                                onPressed: () {
                                  final max = _side == OrderSide.buy
                                      ? maxBuy.clamp(0, maxOrderQuantity)
                                      : held;
                                  _quantityController.text = '$max';
                                  setState(() => _submitError = null);
                                },
                                child: const Text('MAX'),
                              ),
                            ),
                            onChanged: (_) =>
                                setState(() => _submitError = null),
                            onSubmitted: (_) {
                              if (canSubmit) _submit(quantity);
                            },
                          ),
                          const SizedBox(height: 20),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  _SummaryLine(
                                    label: 'Market price (LTP)',
                                    value: quote.ltp.format(symbol: true),
                                  ),
                                  _SummaryLine(
                                    label: 'Quantity',
                                    value: quantity == null
                                        ? '—'
                                        : formatQuantity(quantity),
                                  ),
                                  const Divider(height: 20),
                                  _SummaryLine(
                                    key: const Key('order-value'),
                                    label: 'Order value',
                                    value: value?.format(symbol: true) ?? '—',
                                    emphasized: true,
                                  ),
                                  _SummaryLine(
                                    label: 'Available balance',
                                    value: portfolio.balance.format(
                                      symbol: true,
                                    ),
                                  ),
                                  if (value != null && canSubmit)
                                    _SummaryLine(
                                      label: 'Balance after order',
                                      value:
                                          (_side == OrderSide.buy
                                                  ? portfolio.balance - value
                                                  : portfolio.balance + value)
                                              .format(symbol: true),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Market order. Fills in full at the LTP at the '
                            'moment you submit.',
                            style: text.bodySmall!.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          key: const Key('submit-order'),
                          style: FilledButton.styleFrom(
                            backgroundColor: sideColor,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: canSubmit ? () => _submit(quantity) : null,
                          child: Text(
                            quantity == null
                                ? '${_side.label} $symbol'
                                : '${_side.label} ${formatQuantity(quantity)} '
                                      '$symbol',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                symbol,
                style: text.headlineSmall!.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                kStocksBySymbol[symbol]?.name ?? '',
                style: text.bodyMedium!.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            LivePrice(
              symbol: symbol,
              style: text.headlineSmall!.copyWith(fontWeight: FontWeight.w700),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: LiveChange(symbol: symbol, style: text.bodyMedium),
            ),
          ],
        ),
      ],
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    super.key,
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final valueStyle = (emphasized ? text.titleMedium! : text.bodyMedium!)
        .copyWith(
          fontFeatures: tabularFigures,
          fontWeight: emphasized ? FontWeight.w700 : null,
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: text.bodyMedium!.copyWith(color: AppColors.muted)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value, style: valueStyle, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}
