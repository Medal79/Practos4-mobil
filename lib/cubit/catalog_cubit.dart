import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/animal_service.dart';
import '../entities/animal.dart';
import '../interceptors/network_interceptor.dart';
import 'catalog_state.dart';

class CatalogCubit extends Cubit<CatalogState> {
  CatalogCubit(this.service, this.storage, this.session)
    : super(CatalogState(hasKey: session.hasKey));

  final AnimalService service;
  final CatalogStorage storage;
  final ApiSession session;
  CancelToken? _cancelToken;
  int _requestId = 0;
  Future<void> _storageQueue = Future.value();

  Future<void> initialize() async {
    try {
      final favorites = await storage.loadFavorites();
      final history = await storage.loadHistory();
      if (!isClosed) {
        emit(state.copyWith(favorites: favorites, history: history));
      }
    } catch (_) {
      if (!isClosed) {
        emit(
          state.copyWith(notice: 'Не удалось прочитать сохранённые данные.'),
        );
      }
    }
  }

  void setApiKey(String value) {
    _requestId++;
    _cancelToken?.cancel();
    session.setKey(value);
    emit(
      state.copyWith(
        hasKey: session.hasKey,
        status: SearchStatus.initial,
        results: [],
        query: '',
        clearError: true,
      ),
    );
  }

  Future<void> search(String value) async {
    final query = value.trim();
    if (query.isEmpty) return;
    if (!session.hasKey) {
      emit(state.copyWith(notice: 'Сначала укажи API-ключ в настройках.'));
      return;
    }
    final requestId = ++_requestId;
    _cancelToken?.cancel();
    final cancelToken = CancelToken();
    _cancelToken = cancelToken;
    emit(
      state.copyWith(
        status: SearchStatus.loading,
        query: query,
        results: [],
        clearError: true,
        clearNotice: true,
      ),
    );
    try {
      final animals = await service.fetchAnimals(
        query,
        cancelToken: cancelToken,
      );
      if (isClosed || requestId != _requestId) return;
      final history = [
        query,
        ...state.history.where((e) => e.toLowerCase() != query.toLowerCase()),
      ].take(8).toList();
      emit(
        state.copyWith(
          status: SearchStatus.success,
          results: animals,
          history: history,
        ),
      );
      await _persist(() => storage.saveHistory(history));
    } on DioException catch (error) {
      if (isClosed || requestId != _requestId) return;
      emit(
        state.copyWith(status: SearchStatus.failure, error: _message(error)),
      );
    } catch (_) {
      if (isClosed || requestId != _requestId) return;
      emit(
        state.copyWith(
          status: SearchStatus.failure,
          error: 'Не удалось обработать ответ сервера. Попробуй ещё раз.',
        ),
      );
    }
  }

  Future<void> toggleFavorite(Animal animal) async {
    final favorites = state.isFavorite(animal)
        ? state.favorites.where((e) => e.id != animal.id).toList()
        : [...state.favorites, animal];
    emit(state.copyWith(favorites: favorites));
    await _persist(() => storage.saveFavorites(favorites));
  }

  void setDietFilter(String value) => emit(state.copyWith(dietFilter: value));
  void toggleSort() => emit(state.copyWith(ascending: !state.ascending));
  void clearNotice() => emit(state.copyWith(clearNotice: true));

  Future<void> clearHistory() async {
    emit(state.copyWith(history: []));
    await _persist(() => storage.saveHistory([]));
  }

  Future<void> _persist(Future<void> Function() operation) async {
    _storageQueue = _storageQueue.then((_) => operation()).catchError((
      Object _,
    ) {
      if (!isClosed) {
        emit(
          state.copyWith(
            notice:
                'Изменения доступны сейчас, но не сохранились на устройстве.',
          ),
        );
      }
    });
    await _storageQueue;
  }

  String _message(DioException error) {
    final status = error.response?.statusCode;
    if (status == 401) return 'API-ключ неверный. Проверь его в настройках.';
    if (status == 403) {
      return 'Доступ запрещён. Проверь ключ и доступность Animals API в аккаунте.';
    }
    if (status == 429) return 'Лимит запросов исчерпан. Повтори запрос позже.';
    if (status != null && status >= 500) {
      return 'Сервер временно недоступен. Попробуй позже.';
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return 'Сервер не ответил вовремя. Проверь интернет и повтори запрос.';
    }
    if (error.type == DioExceptionType.connectionError) {
      return 'Нет соединения. Проверь интернет и попробуй ещё раз.';
    }
    return 'Не удалось выполнить запрос. Проверь соединение и API-ключ.';
  }

  @override
  Future<void> close() {
    _requestId++;
    _cancelToken?.cancel();
    return super.close();
  }
}
