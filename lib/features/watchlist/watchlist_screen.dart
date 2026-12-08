import 'package:flutter/material.dart';
import '../../app/app_scope.dart';
import '../../app/theme/app_theme.dart';
import '../../data/models/watchlist.dart';
import '../shared/widgets/empty_state_view.dart';
import '../trade/order_ticket_screen.dart';
import 'widgets/stock_picker_sheet.dart';
import 'widgets/watchlist_manage_dialogs.dart';
import 'widgets/watchlist_row.dart';

class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({
    super.key,
    required this.onNavigateToHoldings,
  });

  final VoidCallback onNavigateToHoldings;

  Future<void> _createWatchlist(BuildContext context) async {
    final store = AppScope.read(context).watchlistStore;
    final name = await showWatchlistNameDialog(
      context,
      title: 'New Watchlist',
      confirmLabel: 'Create',
    );
    if (name != null) {
      store.createWatchlist(name);
    }
  }

  Future<void> _renameWatchlist(BuildContext context, Watchlist wl) async {
    final store = AppScope.read(context).watchlistStore;
    final name = await showWatchlistNameDialog(
      context,
      title: 'Rename Watchlist',
      confirmLabel: 'Save',
      initialValue: wl.name,
    );
    if (name != null) {
      store.renameWatchlist(wl.id, name);
    }
  }

  Future<void> _deleteWatchlist(BuildContext context, Watchlist wl) async {
    final store = AppScope.read(context).watchlistStore;
    final confirmed = await showDeleteWatchlistDialog(
      context,
      watchlistName: wl.name,
    );
    if (confirmed) {
      store.deleteWatchlist(wl.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final watchlistStore = AppScope.of(context).watchlistStore;

    return ListenableBuilder(
      listenable: watchlistStore,
      builder: (context, _) {
        final watchlists = watchlistStore.watchlists;
        final active = watchlistStore.activeWatchlist;

        if (watchlists.isEmpty || active == null) {
          return EmptyStateView(
            icon: Icons.bookmark_add_outlined,
            title: 'No Watchlists Yet',
            subtitle:
                'Create a watchlist to track live prices and jump straight into orders.',
            actionLabel: 'Create Watchlist',
            onAction: () => _createWatchlist(context),
          );
        }

        return Column(
          children: [
            // Watchlist selector + management toolbar
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  bottom: BorderSide(color: AppColors.border, width: 1),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final wl in watchlists)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text('${wl.name} (${wl.symbols.length})'),
                                selected: wl.id == active.id,
                                onSelected: (_) =>
                                    watchlistStore.selectWatchlist(wl.id),
                                selectedColor:
                                    AppColors.accent.withValues(alpha: 0.18),
                                backgroundColor: AppColors.surfaceElevated,
                                labelStyle: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: wl.id == active.id
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: wl.id == active.id
                                      ? AppColors.accent
                                      : AppColors.textSecondary,
                                ),
                                side: BorderSide(
                                  color: wl.id == active.id
                                      ? AppColors.accent
                                      : AppColors.border,
                                ),
                              ),
                            ),
                          ActionChip(
                            avatar: const Icon(
                              Icons.add,
                              size: 16,
                              color: AppColors.accent,
                            ),
                            label: const Text('New'),
                            backgroundColor: AppColors.surfaceElevated,
                            side: const BorderSide(color: AppColors.border),
                            labelStyle: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.accent,
                            ),
                            onPressed: () => _createWatchlist(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Add Stocks',
                    onPressed: () =>
                        StockPickerSheet.show(context, watchlistId: active.id),
                    icon: const Icon(
                      Icons.playlist_add,
                      color: AppColors.accent,
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Manage Watchlist',
                    icon: const Icon(
                      Icons.more_vert,
                      color: AppColors.textSecondary,
                    ),
                    onSelected: (action) {
                      switch (action) {
                        case 'add':
                          StockPickerSheet.show(
                            context,
                            watchlistId: active.id,
                          );
                        case 'rename':
                          _renameWatchlist(context, active);
                        case 'delete':
                          _deleteWatchlist(context, active);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'add',
                        child: ListTile(
                          leading: Icon(Icons.add_circle_outline),
                          title: Text('Add / Remove Stocks'),
                          dense: true,
                        ),
                      ),
                      PopupMenuItem(
                        value: 'rename',
                        child: ListTile(
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Rename Watchlist'),
                          dense: true,
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: ListTile(
                          leading: Icon(
                            Icons.delete_outline,
                            color: AppColors.loss,
                          ),
                          title: Text(
                            'Delete Watchlist',
                            style: TextStyle(color: AppColors.loss),
                          ),
                          dense: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Stock rows or empty state
            Expanded(
              child: active.symbols.isEmpty
                  ? EmptyStateView(
                      icon: Icons.show_chart,
                      title: '"${active.name}" is Empty',
                      subtitle:
                          'Add stocks from the 10 NSE leaders to monitor live prices and place quick orders.',
                      actionLabel: 'Add Stocks',
                      onAction: () => StockPickerSheet.show(
                        context,
                        watchlistId: active.id,
                      ),
                    )
                  : ReorderableListView.builder(
                      buildDefaultDragHandles: false,
                      padding: const EdgeInsets.only(bottom: 80),
                      itemCount: active.symbols.length,
                      onReorderItem: (oldIndex, newIndex) =>
                          watchlistStore.reorderStock(
                            active.id,
                            oldIndex,
                            newIndex,
                          ),
                      itemBuilder: (context, index) {
                        final symbol = active.symbols[index];
                        return WatchlistRow(
                          key: ValueKey('${active.id}:$symbol'),
                          symbol: symbol,
                          index: index,
                          onTap: () => OrderTicketScreen.open(
                            context,
                            symbol: symbol,
                            onNavigateToHoldings: onNavigateToHoldings,
                          ),
                          onRemove: () =>
                              watchlistStore.removeStock(active.id, symbol),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
