import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_trade/core/storage/app_storage.dart';
import 'package:pulse_trade/data/services/watchlist_store.dart';

void main() {
  group('WatchlistStore', () {
    test('seeds initial watchlists once and persists CRUD + reorder', () {
      final storage = MemoryAppStorage();
      final store1 = WatchlistStore(storage);

      expect(store1.watchlists.length, 2);
      final custom = store1.createWatchlist('IT Leaders');
      expect(store1.activeWatchlistId, custom.id);

      expect(store1.addStock(custom.id, 'TCS'), isTrue);
      expect(store1.addStock(custom.id, 'INFY'), isTrue);
      expect(store1.addStock(custom.id, 'RELIANCE'), isTrue);
      // Duplicate prevented.
      expect(store1.addStock(custom.id, 'TCS'), isFalse);

      // Move TCS (index 0) to end (index 2).
      store1.reorderStock(custom.id, 0, 2);
      expect(store1.byId(custom.id)!.symbols, ['INFY', 'RELIANCE', 'TCS']);

      // Move TCS (index 2) to index 0.
      store1.reorderStock(custom.id, 2, 0);
      expect(store1.byId(custom.id)!.symbols, ['TCS', 'INFY', 'RELIANCE']);

      // Remove INFY and rename.
      expect(store1.removeStock(custom.id, 'INFY'), isTrue);
      expect(store1.renameWatchlist(custom.id, 'Tech & Energy'), isTrue);

      // Restart with same storage -> state restored identically.
      final store2 = WatchlistStore(storage);
      final restored = store2.byId(custom.id);
      expect(restored, isNotNull);
      expect(restored!.name, 'Tech & Energy');
      expect(restored.symbols, ['TCS', 'RELIANCE']);
      expect(store2.activeWatchlistId, custom.id);
    });

    test('deleting all watchlists persists empty state across restart', () {
      final storage = MemoryAppStorage();
      final store1 = WatchlistStore(storage);
      final ids = store1.watchlists.map((w) => w.id).toList();
      for (final id in ids) {
        store1.deleteWatchlist(id);
      }
      expect(store1.watchlists, isEmpty);

      final store2 = WatchlistStore(storage);
      expect(store2.watchlists, isEmpty);
      expect(store2.activeWatchlist, isNull);
    });
  });
}
