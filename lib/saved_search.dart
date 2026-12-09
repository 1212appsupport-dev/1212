import 'dart:convert';

/// A named snapshot of every user-controlled search option.
class SavedSearch {
  const SavedSearch(
      {required this.id,
      required this.query,
      this.sort = '最近刊登',
      this.trades = const [],
      this.ages = const [],
      this.categories = const [],
      this.region,
      this.station,
      this.createdAt,
      this.regionStations = const []});
  final String id, query, sort;
  final List<String> trades, ages, categories;
  final String? region, station;
  final DateTime? createdAt;
  final List<String> regionStations;
  Map<String, dynamic> toJson() => {
        'id': id,
        'query': query,
        'sort': sort,
        'trades': trades,
        'ages': ages,
        'categories': categories,
        'region': region,
        'station': station,
        if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
        if (regionStations.isNotEmpty) 'regionStations': regionStations
      };
  factory SavedSearch.fromJson(Map<String, dynamic> data) => SavedSearch(
      id: data['id'] as String,
      query: data['query'] as String? ?? '',
      sort: data['sort'] as String? ?? '最近刊登',
      trades: List<String>.from(data['trades'] ?? []),
      ages: List<String>.from(data['ages'] ?? []),
      categories: List<String>.from(data['categories'] ?? []),
      region: data['region'] as String?,
      station: data['station'] as String?,
      createdAt: DateTime.tryParse(data['createdAt']?.toString() ?? ''),
      regionStations: List<String>.from(data['regionStations'] ?? []));
}

List<SavedSearch> decodeSavedSearches(Object? value) {
  if (value is! List) return [];
  final searches = <SavedSearch>[];
  for (final item in value.take(20)) {
    if (item is! Map) continue;
    try {
      final saved = SavedSearch.fromJson(Map<String, dynamic>.from(item));
      if (saved.id.isNotEmpty) searches.add(saved);
    } on TypeError catch (_) {
      /* Skip malformed private records from old clients. */
    }
  }
  return searches;
}

String searchSignature(SavedSearch search) {
  final json = search.toJson()
    ..remove('id')
    ..remove('createdAt')
    ..remove('regionStations');
  for (final key in ['trades', 'ages', 'categories']) {
    json[key] = (List<String>.from(json[key] as List)..sort());
  }
  return jsonEncode(json);
}
