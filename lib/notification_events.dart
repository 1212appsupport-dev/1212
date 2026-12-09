import 'package:cloud_firestore/cloud_firestore.dart';
import 'saved_search.dart';

DateTime? noticeDate(Object? value) => value is Timestamp
    ? value.toDate()
    : DateTime.tryParse(value?.toString() ?? '');

class AppNotice {
  const AppNotice(
      {required this.id,
      required this.kind,
      required this.text,
      required this.targetId,
      required this.createdAt,
      this.source = const {},
      this.readAt,
      this.persisted = false});
  final String id, kind, text, targetId;
  final DateTime createdAt;
  final DateTime? readAt;
  final bool persisted;
  final Map<String, dynamic> source;
  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'text': text,
        'targetId': targetId,
        'createdAt': createdAt.toIso8601String(),
        'source': source,
        'readAt': readAt?.toIso8601String(),
        'persisted': persisted
      };
  factory AppNotice.fromJson(Map<String, dynamic> j) => AppNotice(
      id: j['id'] as String,
      kind: j['kind'] as String,
      text: j['text'] as String? ?? '',
      targetId: j['targetId'] as String,
      createdAt:
          noticeDate(j['createdAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
      source: Map<String, dynamic>.from(j['source'] as Map? ?? {}),
      readAt: noticeDate(j['readAt']),
      persisted: j['persisted'] == true);
  factory AppNotice.fromDocument(
          QueryDocumentSnapshot<Map<String, dynamic>> d) =>
      AppNotice.fromJson(
          {...d.data(), 'id': d.id, 'persisted': !d.metadata.hasPendingWrites});
}

const notificationPreferenceDefaults = {
  'messages': true,
  'group_messages': true,
  'activity': true,
  'saved_items': true,
  'search_matches': false,
  'push': true
};
String preferenceForNotice(String kind) => switch (kind) {
      'message' => 'messages',
      'circle' => 'group_messages',
      'favorite_sold' => 'saved_items',
      'search_match' => 'search_matches',
      _ => 'activity'
    };
bool noticeEnabled(Map<String, bool> prefs, String kind) {
  final key = preferenceForNotice(kind);
  return prefs[key] ?? notificationPreferenceDefaults[key] ?? true;
}

Map<String, bool> decodeNotificationPreferences(Object? value) => value is Map
    ? {
        for (final key in notificationPreferenceDefaults.keys)
          if (value[key] is bool) key: value[key] as bool
      }
    : {};

// Shared matching contract with functions/notification_events.js; literal tokens, never user regex.
bool matchesSearchNotice(SavedSearch search, Map<String, dynamic> item) {
  if (search.query.trim().isEmpty &&
      search.trades.isEmpty &&
      search.ages.isEmpty &&
      search.categories.isEmpty &&
      search.station == null &&
      search.region == null) {
    return false;
  }
  if (search.trades.isNotEmpty && !search.trades.contains(item['tradeType'])) {
    return false;
  }
  if (search.ages.isNotEmpty && !search.ages.contains(item['ageRange'])) {
    return false;
  }
  if (search.categories.isNotEmpty &&
      !search.categories.contains(item['category'])) {
    return false;
  }
  final stations =
      ((item['meetingStations'] as List?) ?? []).whereType<String>().toSet();
  if (stations.isEmpty && item['station'] is String) {
    stations.add((item['station'] as String).replaceFirst(RegExp(r'站$'), ''));
  }
  if (search.station != null && !stations.contains(search.station)) {
    return false;
  }
  if (search.region != null &&
      search.station == null &&
      search.regionStations.isEmpty) {
    return false;
  }
  // Region-only saved searches carry the canonical station set, including legacy records resolved by the caller.
  if (search.region != null &&
      search.regionStations.isNotEmpty &&
      !stations.any(search.regionStations.contains)) {
    return false;
  }
  const aliases = {
    '玩具': 'toy toys',
    '傢俬': 'furniture',
    '日常用品': 'daily essentials',
    '餵食用品': 'feeding',
    '日常護理': 'baby care',
    '出行用品': 'travel gear stroller pram',
    '書本教材': 'books learning materials'
  };
  final hay = [
    item['title'],
    item['category'],
    item['ageRange'],
    item['condition'],
    item['cleanliness'],
    item['station'],
    item['swapWish'],
    ...stations,
    aliases[item['category']] ?? ''
  ].whereType<String>().join(' ').toLowerCase();
  return search.query
      .trim()
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .every(hay.contains);
}
