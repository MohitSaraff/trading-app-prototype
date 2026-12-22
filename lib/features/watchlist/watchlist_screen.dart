import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/quote_row.dart';
import '../ticket/order_ticket_screen.dart';
import 'watchlist.dart';
import 'watchlist_dialogs.dart';
import 'watchlists_controller.dart';

class WatchlistScreen extends ConsumerWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(watchlistsProvider);
    final selected = state.selected;

    if (selected == null) {
      return EmptyState(
        icon: Icons.bookmark_add_outlined,
        title: 'No watchlists',
        message: 'Create a watchlist to track the stocks you care about.',
        actionLabel: 'Create watchlist',
        onAction: () => showWatchlistNameDialog(context),
      );
    }

    return Column(
      children: [
        _WatchlistTabs(lists: state.lists, selectedId: selected.id),
        _WatchlistHeader(list: selected),
        const Divider(),
        Expanded(
          child: selected.symbols.isEmpty
              ? EmptyState(
                  icon: Icons.playlist_add,
                  title: '${selected.name} is empty',
                  message: 'Add stocks to see their live prices here.',
                  actionLabel: 'Add stocks',
                  onAction: () => showStockPicker(context, selected),
                )
              : _WatchlistBody(list: selected),
        ),
      ],
    );
  }
}

class _WatchlistTabs extends ConsumerWidget {
  const _WatchlistTabs({required this.lists, required this.selectedId});

  final List<Watchlist> lists;
  final String selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          for (final list in lists)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                showCheckmark: false,
                label: Text(list.name),
                selected: list.id == selectedId,
                onSelected: (_) =>
                    ref.read(watchlistsProvider.notifier).select(list.id),
              ),
            ),
          ActionChip(
            key: const Key('new-watchlist'),
            avatar: const Icon(Icons.add, size: 18),
            label: const Text('New'),
            onPressed: () => showWatchlistNameDialog(context),
          ),
        ],
      ),
    );
  }
}

class _WatchlistHeader extends ConsumerWidget {
  const _WatchlistHeader({required this.list});

  final Watchlist list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = list.symbols.length;
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$count ${count == 1 ? 'stock' : 'stocks'}'
              '${count > 1 ? '  ·  drag ≡ to reorder, swipe to remove' : ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall!
                  .copyWith(color: AppColors.muted),
            ),
          ),
          IconButton(
            key: const Key('add-stocks'),
            tooltip: 'Add stocks',
            icon: const Icon(Icons.add),
            onPressed: () => showStockPicker(context, list),
          ),
          PopupMenuButton<String>(
            key: const Key('watchlist-menu'),
            tooltip: 'Watchlist options',
            onSelected: (action) async {
              if (action == 'rename') {
                await showWatchlistNameDialog(context, existing: list);
              } else if (await confirmDeleteWatchlist(context, list)) {
                ref.read(watchlistsProvider.notifier).delete(list.id);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'rename', child: Text('Rename')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }
}

class _WatchlistBody extends ConsumerWidget {
  const _WatchlistBody({required this.list});

  final Watchlist list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(watchlistsProvider.notifier);
    return ReorderableListView.builder(
      // A new key per list resets scroll and drag state when switching.
      key: PageStorageKey('watchlist-${list.id}'),
      buildDefaultDragHandles: false,
      itemCount: list.symbols.length,
      onReorderItem: (oldIndex, newIndex) =>
          controller.reorder(list.id, oldIndex, newIndex),
      itemBuilder: (context, index) {
        final symbol = list.symbols[index];
        // Rows are keyed by symbol, so after a reorder each row keeps its
        // own state and feed subscription: prices cannot swap between rows.
        return Dismissible(
          key: ValueKey(symbol),
          direction: DismissDirection.endToStart,
          background: Container(
            color: AppColors.down,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            child: const Icon(Icons.delete_outline, color: Colors.white),
          ),
          onDismissed: (_) {
            controller.removeSymbol(list.id, symbol);
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  // Snack bars with an action stay up until dismissed
                  // unless told otherwise. Keep that for screen readers,
                  // whose users need longer to reach Undo.
                  persist: MediaQuery.accessibleNavigationOf(context),
                  duration: const Duration(seconds: 4),
                  content: Text('Removed $symbol from ${list.name}'),
                  action: SnackBarAction(
                    label: 'Undo',
                    onPressed: () =>
                        controller.insertSymbol(list.id, symbol, index),
                  ),
                ),
              );
          },
          child: DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.outline)),
            ),
            child: QuoteRow(
              symbol: symbol,
              onTap: () => openOrderTicket(context, symbol),
              trailing: ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Icon(Icons.drag_handle, color: AppColors.muted),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
