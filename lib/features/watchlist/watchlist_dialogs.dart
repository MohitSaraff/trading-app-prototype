import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/stocks.dart';
import '../../widgets/quote_row.dart';
import 'watchlist.dart';
import 'watchlists_controller.dart';

/// Asks for a watchlist name. Creates a list when [existing] is null,
/// otherwise renames [existing].
Future<void> showWatchlistNameDialog(
  BuildContext context, {
  Watchlist? existing,
}) {
  return showDialog(
    context: context,
    builder: (_) => _NameDialog(existing: existing),
  );
}

class _NameDialog extends ConsumerStatefulWidget {
  const _NameDialog({this.existing});

  final Watchlist? existing;

  @override
  ConsumerState<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends ConsumerState<_NameDialog> {
  late final _controller = TextEditingController(text: widget.existing?.name);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final controller = ref.read(watchlistsProvider.notifier);
    final existing = widget.existing;
    final error = controller.validateName(
      _controller.text,
      excludingId: existing?.id,
    );
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    if (existing == null) {
      controller.create(_controller.text);
    } else {
      controller.rename(existing.id, _controller.text);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null ? 'New watchlist' : 'Rename watchlist',
      ),
      content: TextField(
        key: const Key('watchlist-name-field'),
        controller: _controller,
        autofocus: true,
        maxLength: WatchlistsController.maxNameLength,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: 'Name',
          errorText: _error,
          errorMaxLines: 2,
        ),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(widget.existing == null ? 'Create' : 'Save'),
        ),
      ],
    );
  }
}

Future<bool> confirmDeleteWatchlist(
  BuildContext context,
  Watchlist list,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Delete "${list.name}"?'),
      content: const Text('This watchlist and its stocks will be removed.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Picker listing every available stock; ticked ones are in [list].
Future<void> showStockPicker(BuildContext context, Watchlist list) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _StockPicker(list: list),
  );
}

class _StockPicker extends ConsumerStatefulWidget {
  const _StockPicker({required this.list});

  final Watchlist list;

  @override
  ConsumerState<_StockPicker> createState() => _StockPickerState();
}

class _StockPickerState extends ConsumerState<_StockPicker> {
  late final Set<String> _selected = {...widget.list.symbols};

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Add stocks to ${widget.list.name}',
                    style: Theme.of(context).textTheme.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                FilledButton(
                  key: const Key('picker-done'),
                  onPressed: () {
                    ref
                        .read(watchlistsProvider.notifier)
                        .setSymbols(widget.list.id, _selected);
                    Navigator.of(context).pop();
                  },
                  child: Text('Done (${_selected.length})'),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              itemCount: kStocks.length,
              itemBuilder: (context, index) {
                final symbol = kStocks[index].symbol;
                final selected = _selected.contains(symbol);
                void toggle() => setState(
                  () => selected
                      ? _selected.remove(symbol)
                      : _selected.add(symbol),
                );
                return QuoteRow(
                  key: ValueKey(symbol),
                  symbol: symbol,
                  onTap: toggle,
                  trailing: Checkbox(
                    value: selected,
                    onChanged: (_) => toggle(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
