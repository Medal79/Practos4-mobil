class Animal {
  Animal({
    required this.name,
    required Map<String, String> taxonomy,
    required List<String> locations,
    required Map<String, String> characteristics,
  }) : taxonomy = Map.unmodifiable(taxonomy),
       locations = List.unmodifiable(locations),
       characteristics = Map.unmodifiable(characteristics);

  final String name;
  final Map<String, String> taxonomy;
  final List<String> locations;
  final Map<String, String> characteristics;

  String get id => '${taxonomy['scientific_name'] ?? ''}|$name';
  String get scientificName => taxonomy['scientific_name'] ?? 'Не указано';
  String get diet => characteristics['diet'] ?? 'Не указано';
  String get lifespan => characteristics['lifespan'] ?? 'Не указано';

  factory Animal.fromJson(Map<String, dynamic> json) {
    Map<String, String> readMap(Object? value) {
      if (value is! Map) return {};
      return value.map((key, value) => MapEntry('$key', '${value ?? ''}'));
    }

    final locations = json['locations'];
    return Animal(
      name: json['name']?.toString() ?? 'Без названия',
      taxonomy: readMap(json['taxonomy']),
      locations: locations is List ? locations.map((e) => '$e').toList() : [],
      characteristics: readMap(json['characteristics']),
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'taxonomy': taxonomy,
    'locations': locations,
    'characteristics': characteristics,
  };
}
