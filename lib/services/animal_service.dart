import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../entities/animal.dart';

class AnimalService {
  AnimalService(this.dio);
  final Dio dio;

  Future<List<Animal>> fetchAnimals(
    String name, {
    CancelToken? cancelToken,
  }) async {
    final response = await dio.get<dynamic>(
      '/animals',
      queryParameters: {'name': name},
      cancelToken: cancelToken,
    );
    final data = response.data;
    if (data is! List) {
      throw const FormatException('Ожидался список животных');
    }
    return data.map((item) {
      if (item is! Map) {
        throw const FormatException('Неверный формат животного');
      }
      return Animal.fromJson(Map<String, dynamic>.from(item));
    }).toList();
  }
}

abstract class CatalogStorage {
  Future<List<Animal>> loadFavorites();
  Future<void> saveFavorites(List<Animal> animals);
  Future<List<String>> loadHistory();
  Future<void> saveHistory(List<String> history);
}

class PreferencesCatalogStorage implements CatalogStorage {
  PreferencesCatalogStorage(this.preferences);
  final SharedPreferencesAsync preferences;

  @override
  Future<List<Animal>> loadFavorites() async {
    final raw = await preferences.getString('favorite_animals');
    if (raw == null) return [];
    final data = jsonDecode(raw) as List<dynamic>;
    return data
        .map((e) => Animal.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<void> saveFavorites(List<Animal> animals) => preferences.setString(
    'favorite_animals',
    jsonEncode(animals.map((e) => e.toJson()).toList()),
  );

  @override
  Future<List<String>> loadHistory() async =>
      await preferences.getStringList('search_history') ?? [];

  @override
  Future<void> saveHistory(List<String> history) =>
      preferences.setStringList('search_history', history);
}
