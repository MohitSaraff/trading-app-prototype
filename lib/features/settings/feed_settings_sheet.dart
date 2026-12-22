import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../feed/market_feed.dart';
import '../../providers.dart';
import '../portfolio/portfolio_controller.dart';

Future<void> showFeedSettings(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (_) => const FeedSettingsSheet(),
  );
}

/// Debug controls for the mock feed: tick rate, pause, and demo reset.
class FeedSettingsSheet extends ConsumerStatefulWidget {
  const FeedSettingsSheet({super.key});

  /// Ticks per second, per stock.
  static const rates = <double>[0.5, 1, 2, 5, 10, 20, 50];

  @override
  ConsumerState<FeedSettingsSheet> createState() => _FeedSettingsSheetState();
}

class _FeedSettingsSheetState extends ConsumerState<FeedSettingsSheet> {
  late final MockMarketFeed _feed = ref.read(marketFeedProvider);
  late int _lastTotal = _feed.totalTicks;
  int _measuredPerSecond = 0;
  Timer? _meter;

  @override
  void initState() {
    super.initState();
    _meter = Timer.periodic(const Duration(seconds: 1), (_) {
      final total = _feed.totalTicks;
      setState(() {
        _measuredPerSecond = total - _lastTotal;
        _lastTotal = total;
      });
    });
  }

  @override
  void dispose() {
    _meter?.cancel();
    super.dispose();
  }

  int get _rateIndex {
    const rates = FeedSettingsSheet.rates;
    var best = 0;
    for (var i = 1; i < rates.length; i++) {
      if ((rates[i] - _feed.ticksPerSecond).abs() <
          (rates[best] - _feed.ticksPerSecond).abs()) {
        best = i;
      }
    }
    return best;
  }

  void _setRate(double rate) {
    setState(() => _feed.ticksPerSecond = rate);
    ref.read(keyValueStoreProvider).write(tickRateStorageKey, rate);
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset portfolio?'),
        content: const Text(
          'This clears all holdings and order history and restores the '
          'starting wallet balance. Watchlists are kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    ref.read(portfolioProvider.notifier).reset();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const rates = FeedSettingsSheet.rates;
    final rate = rates[_rateIndex];
    final stocks = _feed.symbols.length;
    String label(double r) => r == r.roundToDouble() ? '${r.round()}' : '$r';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mock feed settings', style: text.titleMedium),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(child: Text('Tick rate')),
                Text(
                  '${label(rate)} ticks/sec per stock',
                  style: text.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            Slider(
              key: const Key('tick-rate-slider'),
              min: 0,
              max: rates.length - 1,
              divisions: rates.length - 1,
              value: _rateIndex.toDouble(),
              label: label(rate),
              onChanged: (value) => _setRate(rates[value.round()]),
            ),
            Text(
              'Target ${(rate * stocks).round()} ticks/sec across $stocks '
              'stocks  ·  measured ${_feed.isRunning ? _measuredPerSecond : 0}'
              '/sec',
              style: text.bodySmall!.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Feed running'),
              subtitle: const Text('Pause to freeze all prices'),
              value: _feed.isRunning,
              onChanged: (running) =>
                  setState(() => running ? _feed.start() : _feed.stop()),
            ),
            const Divider(height: 24),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _confirmReset,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Reset portfolio'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
