import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/money.dart';
import '../core/theme.dart';
import '../feed/quote.dart';
import '../providers.dart';

/// Rebuilds [builder] whenever [symbol] ticks, and only then.
///
/// This is how every live number in the app binds to the feed: the
/// subscription is per symbol and lives exactly as long as the widget, so a
/// row that is removed or scrolled away stops receiving updates.
class QuoteBuilder extends ConsumerWidget {
  const QuoteBuilder({super.key, required this.symbol, required this.builder});

  final String symbol;
  final Widget Function(BuildContext context, Quote quote) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ValueListenableBuilder<Quote>(
      valueListenable: ref.watch(marketFeedProvider).quoteOf(symbol),
      builder: (context, quote, _) => builder(context, quote),
    );
  }
}

/// The LTP of [symbol], with a brief green (up) or red (down) flash behind
/// it on every price change.
class LivePrice extends ConsumerStatefulWidget {
  const LivePrice({
    super.key,
    required this.symbol,
    this.style,
    this.showArrow = true,
  });

  final String symbol;
  final TextStyle? style;
  final bool showArrow;

  @override
  ConsumerState<LivePrice> createState() => _LivePriceState();
}

class _LivePriceState extends ConsumerState<LivePrice>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
    value: 1,
  );
  late ValueListenable<Quote> _source;
  late Quote _quote;

  @override
  void initState() {
    super.initState();
    _bind();
  }

  @override
  void didUpdateWidget(LivePrice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.symbol != widget.symbol) {
      // Never show another stock's price or flash under a new symbol.
      _source.removeListener(_onTick);
      _flash.value = 1;
      _bind();
    }
  }

  void _bind() {
    _source = ref.read(marketFeedProvider).quoteOf(widget.symbol);
    _quote = _source.value;
    _source.addListener(_onTick);
  }

  void _onTick() {
    final next = _source.value;
    final moved = next.ltp != _quote.ltp;
    setState(() => _quote = next);
    if (moved) _flash.forward(from: 0);
  }

  @override
  void dispose() {
    _source.removeListener(_onTick);
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final direction = _quote.direction;
    final color = switch (direction) {
      TickDirection.up => AppColors.up,
      TickDirection.down => AppColors.down,
      TickDirection.none => Colors.transparent,
    };
    final style = (widget.style ?? Theme.of(context).textTheme.bodyLarge!)
        .copyWith(fontFeatures: tabularFigures);
    return AnimatedBuilder(
      animation: _flash,
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.38 * (1 - _flash.value)),
          borderRadius: BorderRadius.circular(4),
        ),
        child: child,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.showArrow)
              Icon(
                direction == TickDirection.down
                    ? Icons.arrow_drop_down
                    : Icons.arrow_drop_up,
                size: (style.fontSize ?? 16) + 4,
                color: color,
                semanticLabel: direction.name,
              ),
            Text(_quote.ltp.format(), style: style),
          ],
        ),
      ),
    );
  }
}

/// Day change of [symbol] as `+12.35 (+0.42%)`, coloured by sign.
class LiveChange extends StatelessWidget {
  const LiveChange({super.key, required this.symbol, this.style});

  final String symbol;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.bodySmall!;
    return QuoteBuilder(
      symbol: symbol,
      builder: (context, quote) => Text(
        '${quote.change.format(sign: true)} '
        '(${formatBasisPoints(quote.changeBasisPoints)})',
        style: base.copyWith(
          color: AppColors.forSign(quote.change.paise),
          fontFeatures: tabularFigures,
        ),
      ),
    );
  }
}
