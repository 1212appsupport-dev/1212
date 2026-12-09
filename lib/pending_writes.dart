/// Account-scoped mutations survive restarts; acknowledgements cannot erase newer edits.
class PendingWrites {
  final Map<String, ({Object? value, int revision})> entries = {};
  int _revision = 0;
  void put(String key, Object? value) =>
      entries[key] = (value: value, revision: ++_revision);
  void acknowledge(String key, int revision) {
    if (entries[key]?.revision == revision) entries.remove(key);
  }

  void clear() => entries.clear();
  Map<String, Object?> toJson() =>
      {for (final e in entries.entries) e.key: e.value.value};
  void restore(Map<String, dynamic> json) {
    clear();
    for (final e in json.entries) {
      put(e.key, e.value);
    }
  }
}
