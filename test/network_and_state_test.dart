import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fauna_guide/cubit/catalog_cubit.dart';
import 'package:fauna_guide/cubit/catalog_state.dart';
import 'package:fauna_guide/services/animal_service.dart';
import 'package:fauna_guide/entities/animal.dart';
import 'package:fauna_guide/interceptors/network_interceptor.dart';

import 'support.dart';

void main() {
  late Dio dio;
  late RecordingAdapter adapter;
  late ApiSession session;
  late MemoryStorage storage;
  late CatalogCubit cubit;

  setUp(() {
    session = ApiSession()..setKey(' test-key ');
    adapter = RecordingAdapter();
    dio = Dio(BaseOptions(baseUrl: 'https://api.api-ninjas.com/v1'));
    dio.httpClientAdapter = adapter;
    dio.interceptors.add(NetworkInterceptor(session));
    storage = MemoryStorage();
    cubit = CatalogCubit(AnimalService(dio), storage, session);
  });

  tearDown(() async {
    await cubit.close();
    dio.close(force: true);
  });

  test('Interceptor sends latest key in the API Ninjas header', () async {
    await cubit.search('fox');
    expect(adapter.lastRequest!.headers['X-Api-Key'], 'test-key');
    expect(adapter.lastRequest!.path, '/animals');
    expect(adapter.lastRequest!.queryParameters, {'name': 'fox'});
    session.setKey('new-key');
    await cubit.search('tiger');
    expect(adapter.lastRequest!.headers['X-Api-Key'], 'new-key');
  });

  test('Missing key blocks the network call in the interceptor', () async {
    session.setKey('');
    await expectLater(
      AnimalService(dio).fetchAnimals('fox'),
      throwsA(isA<DioException>()),
    );
    expect(adapter.calls, 0);
  });

  test('Search parses JSON and stores unique recent queries', () async {
    await cubit.search('fox');
    await cubit.search('tiger');
    await cubit.search('FOX');
    expect(cubit.state.results.single.name, 'Red Fox');
    expect(cubit.state.history, ['FOX', 'tiger']);
    expect(storage.history, ['FOX', 'tiger']);
    expect(cubit.state.status, SearchStatus.success);
  });

  test('Empty results remain a successful response', () async {
    adapter.body = <Object>[];
    await cubit.search('unknown');
    expect(cubit.state.status, SearchStatus.success);
    expect(cubit.state.results, isEmpty);
  });

  test('401 is shown as an API key error', () async {
    adapter.status = 401;
    adapter.body = {'error': 'Invalid API Key.'};
    await cubit.search('fox');
    expect(cubit.state.status, SearchStatus.failure);
    expect(cubit.state.error, contains('API-ключ неверный'));
  });

  test('Malformed JSON shape produces a readable error', () async {
    adapter.body = {'unexpected': true};
    await cubit.search('fox');
    expect(cubit.state.status, SearchStatus.failure);
    expect(cubit.state.error, contains('ответ сервера'));
  });

  test(
    'Favorites survive controller recreation and work without key',
    () async {
      final fox = animal('Red Fox');
      await cubit.toggleFavorite(fox);
      final restored = CatalogCubit(AnimalService(dio), storage, ApiSession());
      await restored.initialize();
      expect(restored.state.isFavorite(fox), isTrue);
      await restored.toggleFavorite(fox);
      expect(storage.favorites, isEmpty);
      await restored.close();
    },
  );

  test('Rapid favorite actions persist the last state', () async {
    final fox = animal('Red Fox');
    await Future.wait([
      cubit.toggleFavorite(fox),
      cubit.toggleFavorite(fox),
      cubit.toggleFavorite(animal('Tiger')),
    ]);
    expect(cubit.state.favorites.single.name, 'Tiger');
    expect(storage.favorites.single.name, 'Tiger');
  });

  test('Older search response cannot overwrite a newer one', () async {
    final repository = DelayedRepository();
    final controller = CatalogCubit(repository, storage, session);
    final first = controller.search('fox');
    final second = controller.search('tiger');
    repository.requests['tiger']!.complete([animal('Tiger')]);
    await second;
    repository.requests['fox']!.complete([animal('Fox')]);
    await first;
    expect(controller.state.query, 'tiger');
    expect(controller.state.results.single.name, 'Tiger');
    await controller.close();
    repository.dio.close();
  });

  test('Changing credentials invalidates the in-flight search', () async {
    final repository = DelayedRepository();
    final controller = CatalogCubit(repository, storage, session);
    final request = controller.search('fox');
    controller.setApiKey('replacement');
    repository.requests['fox']!.complete([animal('Fox')]);
    await request;
    expect(controller.state.results, isEmpty);
    expect(controller.state.status, SearchStatus.initial);
    await controller.close();
    repository.dio.close();
  });

  test('Filter and sorting do not modify the stored source list', () {
    final state = CatalogState(
      results: [
        animal('Zebra', diet: 'Herbivore'),
        animal('Tiger'),
        animal('Fox'),
      ],
    );
    final filtered = state.copyWith(dietFilter: 'carnivore', ascending: false);
    expect(filtered.visibleAnimals(favoritesOnly: false).map((e) => e.name), [
      'Tiger',
      'Fox',
    ]);
    expect(state.results.first.name, 'Zebra');
    expect(() => state.results.add(animal('Lion')), throwsUnsupportedError);
  });

  test('Animal JSON round trip preserves offline data', () {
    final original = animal('Fox');
    final restored = Animal.fromJson(original.toJson());
    expect(restored.id, original.id);
    expect(restored.characteristics, original.characteristics);
  });
}
