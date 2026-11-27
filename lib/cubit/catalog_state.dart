import '../entities/animal.dart';

enum SearchStatus { initial, loading, success, failure }

class CatalogState {
  CatalogState({
    this.status = SearchStatus.initial,
    List<Animal> results = const [],
    List<Animal> favorites = const [],
    List<String> history = const [],
    this.query = '',
    this.error,
    this.notice,
    this.hasKey = false,
    this.dietFilter = 'Все',
    this.ascending = true,
  }) : results = List.unmodifiable(results),
       favorites = List.unmodifiable(favorites),
       history = List.unmodifiable(history);

  final SearchStatus status;
  final List<Animal> results;
  final List<Animal> favorites;
  final List<String> history;
  final String query;
  final String? error;
  final String? notice;
  final bool hasKey;
  final String dietFilter;
  final bool ascending;

  bool isFavorite(Animal animal) => favorites.any((e) => e.id == animal.id);

  List<Animal> visibleAnimals({required bool favoritesOnly}) {
    final items = (favoritesOnly ? favorites : results).where((animal) {
      return dietFilter == 'Все' || animal.diet.toLowerCase() == dietFilter;
    }).toList();
    items.sort((a, b) {
      final order = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      return ascending ? order : -order;
    });
    return items;
  }

  CatalogState copyWith({
    SearchStatus? status,
    List<Animal>? results,
    List<Animal>? favorites,
    List<String>? history,
    String? query,
    String? error,
    String? notice,
    bool? hasKey,
    String? dietFilter,
    bool? ascending,
    bool clearError = false,
    bool clearNotice = false,
  }) => CatalogState(
    status: status ?? this.status,
    results: results ?? this.results,
    favorites: favorites ?? this.favorites,
    history: history ?? this.history,
    query: query ?? this.query,
    error: clearError ? null : error ?? this.error,
    notice: clearNotice ? null : notice ?? this.notice,
    hasKey: hasKey ?? this.hasKey,
    dietFilter: dietFilter ?? this.dietFilter,
    ascending: ascending ?? this.ascending,
  );
}
