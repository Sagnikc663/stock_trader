import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/features/watchlist/domain/entities/watchlist.dart';
import 'package:stock_trader/features/watchlist/domain/repositories/watchlist_repository.dart';
import 'package:uuid/uuid.dart';

class WatchlistsState extends Equatable {
  const WatchlistsState({this.watchlists = const [], this.selectedId});

  final List<Watchlist> watchlists;
  final String? selectedId;

  Watchlist? get selected {
    if (selectedId == null) return null;
    try {
      return watchlists.firstWhere((w) => w.id == selectedId);
    } catch (_) {
      return null;
    }
  }

  WatchlistsState copyWith({List<Watchlist>? watchlists, String? selectedId}) {
    return WatchlistsState(
      watchlists: watchlists ?? this.watchlists,
      selectedId: selectedId ?? this.selectedId,
    );
  }

  @override
  List<Object?> get props => [watchlists, selectedId];
}

class WatchlistsCubit extends Cubit<WatchlistsState> {
  WatchlistsCubit(this._repository) : super(const WatchlistsState()) {
    load();
  }

  final WatchlistRepository _repository;
  final _uuid = const Uuid();

  void load() {
    final lists = _repository.getWatchlists();
    emit(
      WatchlistsState(
        watchlists: lists,
        selectedId: lists.isNotEmpty ? lists.first.id : null,
      ),
    );
  }

  Future<void> _persist(List<Watchlist> lists) async {
    await _repository.saveWatchlists(lists);
    emit(state.copyWith(watchlists: lists));
  }

  Future<void> createWatchlist(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final list = Watchlist(
      id: _uuid.v4(),
      name: trimmed,
      orderedSymbols: const [],
    );
    final updated = [...state.watchlists, list];
    await _persist(updated);
    emit(state.copyWith(selectedId: list.id));
  }

  Future<void> renameWatchlist(String id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final updated = state.watchlists
        .map((w) => w.id == id ? w.copyWith(name: trimmed) : w)
        .toList();
    await _persist(updated);
  }

  Future<void> deleteWatchlist(String id) async {
    final updated = state.watchlists.where((w) => w.id != id).toList();
    await _persist(updated);
    final nextSelected =
        state.selectedId == id && updated.isNotEmpty ? updated.first.id : state.selectedId;
    emit(state.copyWith(selectedId: nextSelected));
  }

  void selectWatchlist(String id) {
    emit(state.copyWith(selectedId: id));
  }

  Future<void> addSymbol(String watchlistId, String symbol) async {
    final updated = state.watchlists.map((w) {
      if (w.id != watchlistId) return w;
      if (w.orderedSymbols.contains(symbol)) return w;
      return w.copyWith(orderedSymbols: [...w.orderedSymbols, symbol]);
    }).toList();
    await _persist(updated);
  }

  Future<void> removeSymbol(String watchlistId, String symbol) async {
    final updated = state.watchlists.map((w) {
      if (w.id != watchlistId) return w;
      return w.copyWith(
        orderedSymbols: w.orderedSymbols.where((s) => s != symbol).toList(),
      );
    }).toList();
    await _persist(updated);
  }

  Future<void> reorderSymbol(String watchlistId, int oldIndex, int newIndex) async {
    final updated = state.watchlists.map((w) {
      if (w.id != watchlistId) return w;
      final symbols = List<String>.from(w.orderedSymbols);
      if (newIndex > oldIndex) newIndex -= 1;
      final item = symbols.removeAt(oldIndex);
      symbols.insert(newIndex, item);
      return w.copyWith(orderedSymbols: symbols);
    }).toList();
    await _persist(updated);
  }
}
