import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../data/stocks.dart';
import 'live_quote.dart';

/// Symbol and name on the left, live LTP and day change on the right.
///
/// Everything except the two live cells is built once; a tick rebuilds only
/// [LivePrice] and [LiveChange] for its own symbol. The [RepaintBoundary]
/// keeps a flashing row from repainting its neighbours.
class QuoteRow extends StatelessWidget {
  const QuoteRow({super.key, required this.symbol, this.onTap, this.trailing});

  final String symbol;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 10, trailing == null ? 12 : 0, 10),
          child: Row(
            children: [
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
                    const SizedBox(height: 2),
                    Text(
                      kStocksBySymbol[symbol]?.name ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall!.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  LivePrice(
                    symbol: symbol,
                    style: text.titleSmall!.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: LiveChange(symbol: symbol),
                  ),
                ],
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
