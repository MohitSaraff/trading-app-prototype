import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app.dart';
import '../../core/date_format.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../portfolio/portfolio.dart';
import '../portfolio/portfolio_controller.dart';

class OrderConfirmationScreen extends ConsumerWidget {
  const OrderConfirmationScreen({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final balance = ref.watch(portfolioProvider.select((p) => p.balance));
    final isBuy = order.side == OrderSide.buy;
    final realized = order.realizedPnl;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Order confirmation'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const SizedBox(height: 16),
                      const Icon(
                        Icons.check_circle,
                        size: 64,
                        color: AppColors.up,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Order executed',
                        style: text.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${isBuy ? 'Bought' : 'Sold'} '
                        '${formatQuantity(order.quantity)} ${order.symbol} '
                        'at ${order.price.format(symbol: true)}',
                        style: text.bodyLarge!.copyWith(color: AppColors.muted),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              _Line('Order', '#${order.id}'),
                              _Line('Side', order.side.label),
                              _Line('Quantity', formatQuantity(order.quantity)),
                              _Line(
                                'Executed price',
                                order.price.format(symbol: true),
                              ),
                              _Line(
                                isBuy ? 'Amount debited' : 'Amount credited',
                                order.value.format(symbol: true),
                              ),
                              if (realized != null)
                                _Line(
                                  'Realized P&L',
                                  realized.format(symbol: true, sign: true),
                                  color: AppColors.forSign(realized.paise),
                                ),
                              _Line('Time', formatDateTime(order.placedAt)),
                              const Divider(height: 20),
                              _Line(
                                'Wallet balance',
                                balance.format(symbol: true),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            ref
                                .read(homeTabProvider.notifier)
                                .select(HomeTab.holdings);
                            Navigator.of(context).pop();
                          },
                          child: const Text('View holdings'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          key: const Key('confirmation-done'),
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Done'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value, {this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: text.bodyMedium!.copyWith(color: AppColors.muted)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: text.bodyMedium!.copyWith(
                color: color,
                fontFeatures: tabularFigures,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
