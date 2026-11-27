import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fauna_guide/services/animal_service.dart';
import 'package:fauna_guide/entities/animal.dart';

Map<String, dynamic> animalJson(String name, {String diet = 'Carnivore'}) => {
  'name': name,
  'taxonomy': {'scientific_name': '$name scientific'},
  'locations': ['Europe'],
  'characteristics': {'diet': diet, 'lifespan': '10 years'},
};

Animal animal(String name, {String diet = 'Carnivore'}) =>
    Animal.fromJson(animalJson(name, diet: diet));

class RecordingAdapter implements HttpClientAdapter {
  RecordingAdapter({this.status = 200, this.body});
  int status;
  Object? body;
  RequestOptions? lastRequest;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    calls++;
    return ResponseBody.fromString(
      jsonEncode(body ?? [animalJson('Red Fox')]),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class MemoryStorage implements CatalogStorage {
  List<Animal> favorites = [];
  List<String> history = [];

  @override
  Future<List<Animal>> loadFavorites() async => List.of(favorites);
  @override
  Future<List<String>> loadHistory() async => List.of(history);
  @override
  Future<void> saveFavorites(List<Animal> animals) async {
    favorites = List.of(animals);
  }

  @override
  Future<void> saveHistory(List<String> values) async {
    history = List.of(values);
  }
}

class DelayedRepository extends AnimalService {
  DelayedRepository() : super(Dio());
  final requests = <String, Completer<List<Animal>>>{};

  @override
  Future<List<Animal>> fetchAnimals(String name, {CancelToken? cancelToken}) {
    final request = Completer<List<Animal>>();
    requests[name] = request;
    return request.future;
  }
}
