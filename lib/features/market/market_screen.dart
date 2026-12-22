import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../providers.dart';
import '../../widgets/quote_row.dart';
import '../ticket/order_ticket_screen.dart';

/// Live prices for every stock in the feed.
class MarketScreen extends ConsumerWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The symbol list is fixed for the feed's lifetime, so this screen
    // itself never rebuilds on a tick; only the cells inside each row do.
    final symbols = ref.watch(marketFeedProvider).symbols;
    final caption = Theme.of(context).textTheme.labelSmall!
        .copyWith(color: AppColors.muted);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              Expanded(child: Text('SYMBOL', style: caption)),
              Text('LTP  ·  CHG (CHG %)', style: caption),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: ListView.separated(
            key: const PageStorageKey('market-list'),
            itemCount: symbols.length,
            separatorBuilder: (_, _) => const Divider(indent: 16),
            itemBuilder: (context, index) {
              final symbol = symbols[index];
              return QuoteRow(
                key: ValueKey(symbol),
                symbol: symbol,
                onTap: () => openOrderTicket(context, symbol),
              );
            },
          ),
        ),
      ],
    );
  }
}
