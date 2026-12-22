import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';
import 'features/holdings/holdings_screen.dart';
import 'features/market/market_screen.dart';
import 'features/orders/orders_screen.dart';
import 'features/settings/feed_settings_sheet.dart';
import 'features/watchlist/watchlist_screen.dart';

enum HomeTab {
  watchlist('Watchlist', Icons.bookmark_border, Icons.bookmark),
  market('Market', Icons.show_chart, Icons.show_chart),
  holdings('Holdings', Icons.pie_chart_outline, Icons.pie_chart),
  orders('Orders', Icons.receipt_long_outlined, Icons.receipt_long);

  const HomeTab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

final homeTabProvider = NotifierProvider<HomeTabController, HomeTab>(
  HomeTabController.new,
);

class HomeTabController extends Notifier<HomeTab> {
  @override
  HomeTab build() => HomeTab.watchlist;

  void select(HomeTab tab) => state = tab;
}

class TradingApp extends StatelessWidget {
  const TradingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trading Prototype',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(homeTabProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(tab.label),
        actions: [
          IconButton(
            key: const Key('feed-settings'),
            tooltip: 'Mock feed settings',
            icon: const Icon(Icons.tune),
            onPressed: () => showFeedSettings(context),
          ),
        ],
      ),
      // Only the visible tab is built, so off-screen rows hold no feed
      // subscriptions. Each screen reads current quotes when it is rebuilt,
      // so prices are never stale on return.
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: switch (tab) {
              HomeTab.watchlist => const WatchlistScreen(),
              HomeTab.market => const MarketScreen(),
              HomeTab.holdings => const HoldingsScreen(),
              HomeTab.orders => const OrdersScreen(),
            },
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab.index,
        onDestinationSelected: (index) {
          // An "Undo" for one tab should not linger over another.
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ref.read(homeTabProvider.notifier).select(HomeTab.values[index]);
        },
        destinations: [
          for (final tab in HomeTab.values)
            NavigationDestination(
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.selectedIcon),
              label: tab.label,
            ),
        ],
      ),
    );
  }
}
