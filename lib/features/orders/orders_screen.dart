import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/date_format.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../widgets/empty_state.dart';
import '../portfolio/portfolio.dart';
import '../portfolio/portfolio_controller.dart';

/// Wallet balance and order history, newest first.
class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portfolio = ref.watch(portfolioProvider);
    final orders = portfolio.orders;
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.account_balance_wallet_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Wallet balance',
                      style: text.bodyMedium!.copyWith(color: AppColors.muted),
                    ),
                  ),
                  Text(
                    portfolio.balance.format(symbol: true),
                    key: const Key('wallet-balance'),
                    style: text.titleMedium!.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: tabularFigures,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: orders.isEmpty
              ? const EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'No orders yet',
                  message:
                      'Orders you place from a watchlist, the market '
                      'screen or your holdings show up here.',
                )
              : ListView.separated(
                  key: const PageStorageKey('orders-list'),
                  itemCount: orders.length,
                  separatorBuilder: (_, _) => const Divider(indent: 16),
                  itemBuilder: (context, index) =>
                      _OrderRow(order: orders[orders.length - 1 - index]),
                ),
        ),
      ],
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = order.side == OrderSide.buy ? AppColors.up : AppColors.down;
    final realized = order.realizedPnl;
    final muted = text.bodySmall!.copyWith(
      color: AppColors.muted,
      fontFeatures: tabularFigures,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 44,
            padding: const EdgeInsets.symmetric(vertical: 3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              order.side.label.toUpperCase(),
              style: text.labelSmall!.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.symbol,
                  style: text.titleSmall!.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${formatQuantity(order.quantity)} × ${order.price.format()}',
                  style: muted,
                ),
                Text(formatDateTime(order.placedAt), style: muted),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                order.value.format(symbol: true),
                style: text.titleSmall!.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: tabularFigures,
                ),
              ),
              if (realized != null) ...[
                const SizedBox(height: 2),
                Text(
                  'P&L ${realized.format(sign: true)}',
                  style: muted.copyWith(
                    color: AppColors.forSign(realized.paise),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
