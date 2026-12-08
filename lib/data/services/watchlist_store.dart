import 'package:flutter/foundation.dart';
import '../../core/constants/stock_catalog.dart';
import '../../core/storage/app_storage.dart';
import '../models/watchlist.dart';

/// Manages multiple persisted watchlists, their stock ordering, and selection.
class WatchlistStore extends ChangeNotifier {
  WatchlistStore(this._storage) {
    _load();
  }

  static const String _watchlistsKey = 'watchlists_v1';
  static const String _initializedKey = 'watchlists_initialized_v1';
  static const String _activeIdKey = 'active_watchlist_id_v1';

  final AppStorage _storage;
  final List<Watchlist> _watchlists = [];
  String? _activeWatchlistId;
  int _idCounter = 0;

  List<Watchlist> get watchlists => List<Watchlist>.unmodifiable(_watchlists);

  String? get activeWatchlistId => _activeWatchlistId;

  Watchlist? get activeWatchlist {
    if (_watchlists.isEmpty) return null;
    for (final wl in _watchlists) {
      if (wl.id == _activeWatchlistId) return wl;
    }
    return _watchlists.first;
  }

  Watchlist? byId(String id) {
    for (final wl in _watchlists) {
      if (wl.id == id) return wl;
    }
    return null;
  }

  void selectWatchlist(String id) {
    if (_activeWatchlistId == id) return;
    if (!_watchlists.any((w) => w.id == id)) return;
    _activeWatchlistId = id;
    _persistActiveId();
    notifyListeners();
  }

  Watchlist createWatchlist(String rawName) {
    final name = rawName.trim();
    if (name.isEmpty) {
      throw ArgumentError('Watchlist name cannot be empty');
    }
    _idCounter++;
    final id = 'wl_${DateTime.now().microsecondsSinceEpoch}_$_idCounter';
    final created = Watchlist(id: id, name: name, symbols: const []);
    _watchlists.add(created);
    _activeWatchlistId = created.id;
    _persistAll();
    notifyListeners();
    return created;
  }

  bool renameWatchlist(String id, String rawName) {
    final name = rawName.trim();
    if (name.isEmpty) return false;
    final index = _watchlists.indexWhere((w) => w.id == id);
    if (index == -1) return false;
    if (_watchlists[index].name == name) return true;
    _watchlists[index] = _watchlists[index].copyWith(name: name);
    _persistWatchlists();
    notifyListeners();
    return true;
  }

  void deleteWatchlist(String id) {
    final index = _watchlists.indexWhere((w) => w.id == id);
    if (index == -1) return;
    _watchlists.removeAt(index);
    if (_activeWatchlistId == id) {
      if (_watchlists.isEmpty) {
        _activeWatchlistId = null;
      } else {
        final nextIndex = index < _watchlists.length ? index : _watchlists.length - 1;
        _activeWatchlistId = _watchlists[nextIndex].id;
      }
    }
    _persistAll();
    notifyListeners();
  }

  bool addStock(String watchlistId, String symbol) {
    if (!StockCatalog.containsSymbol(symbol)) return false;
    final index = _watchlists.indexWhere((w) => w.id == watchlistId);
    if (index == -1) return false;
    final current = _watchlists[index];
    if (current.symbols.contains(symbol)) return false;

    final updatedSymbols = List<String>.from(current.symbols)..add(symbol);
    _watchlists[index] = current.copyWith(symbols: updatedSymbols);
    _persistWatchlists();
    notifyListeners();
    return true;
  }

  bool removeStock(String watchlistId, String symbol) {
    final index = _watchlists.indexWhere((w) => w.id == watchlistId);
    if (index == -1) return false;
    final current = _watchlists[index];
    if (!current.symbols.contains(symbol)) return false;

    final updatedSymbols = List<String>.from(current.symbols)..remove(symbol);
    _watchlists[index] = current.copyWith(symbols: updatedSymbols);
    _persistWatchlists();
    notifyListeners();
    return true;
  }

  void toggleStock(String watchlistId, String symbol) {
    final wl = byId(watchlistId);
    if (wl == null) return;
    if (wl.symbols.contains(symbol)) {
      removeStock(watchlistId, symbol);
    } else {
      addStock(watchlistId, symbol);
    }
  }

  /// Reorders a stock using Flutter [ReorderableListView] index semantics
  /// (if [newIndex] > [oldIndex], [newIndex] is adjusted down by 1).
  void reorderStock(String watchlistId, int oldIndex, int newIndex) {
    final index = _watchlists.indexWhere((w) => w.id == watchlistId);
    if (index == -1) return;
    final current = _watchlists[index];
    if (oldIndex < 0 ||
        oldIndex >= current.symbols.length ||
        newIndex < 0 ||
        newIndex > current.symbols.length) {
      return;
    }

    var targetIndex = newIndex;
    if (targetIndex > oldIndex) {
      targetIndex -= 1;
    }
    if (targetIndex == oldIndex) return;

    final updated = List<String>.from(current.symbols);
    final item = updated.removeAt(oldIndex);
    updated.insert(targetIndex, item);

    _watchlists[index] = current.copyWith(symbols: updated);
    _persistWatchlists();
    notifyListeners();
  }

  void _load() {
    final initialized = _storage.getBool(_initializedKey) ?? false;
    final rawList = _storage.getJsonList(_watchlistsKey);

    if (!initialized && rawList == null) {
      _watchlists.addAll([
        Watchlist(
          id: 'wl_core',
          name: 'Core Picks',
          symbols: const ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ICICIBANK'],
        ),
        Watchlist(
          id: 'wl_banking_infra',
          name: 'Banking & Infra',
          symbols: const ['SBIN', 'AXISBANK', 'ICICIBANK', 'LT', 'BHARTIARTL'],
        ),
      ]);
      _activeWatchlistId = _watchlists.first.id;
      _storage.setBool(_initializedKey, true);
      _persistAll();
      return;
    }

    if (rawList != null) {
      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          final wl = Watchlist.fromJson(item);
          // Filter out any unknown or duplicate symbols defensively.
          final seen = <String>{};
          final validSymbols = <String>[];
          for (final sym in wl.symbols) {
            if (StockCatalog.containsSymbol(sym) && seen.add(sym)) {
              validSymbols.add(sym);
            }
          }
          _watchlists.add(
            Watchlist(id: wl.id, name: wl.name, symbols: validSymbols),
          );
        }
      }
    }

    final savedActive = _storage.getString(_activeIdKey);
    if (savedActive != null && _watchlists.any((w) => w.id == savedActive)) {
      _activeWatchlistId = savedActive;
    } else if (_watchlists.isNotEmpty) {
      _activeWatchlistId = _watchlists.first.id;
    }
  }

  Future<void> _persistAll() async {
    await _persistWatchlists();
    await _persistActiveId();
  }

  Future<void> _persistWatchlists() async {
    await _storage.setBool(_initializedKey, true);
    await _storage.setJsonList(
      _watchlistsKey,
      _watchlists.map((w) => w.toJson()).toList(),
    );
  }

  Future<void> _persistActiveId() async {
    if (_activeWatchlistId == null) {
      await _storage.remove(_activeIdKey);
    } else {
      await _storage.setString(_activeIdKey, _activeWatchlistId!);
    }
  }
}
