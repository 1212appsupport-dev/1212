/// Private account state; public listings never carry these values to Firestore.
class SavedItems {
  final Set<String> ids = {};
  final Map<String, ({bool value, int revision})> changes = {};
  int _revision = 0;

  void toggle(String id) {
    final value = !ids.contains(id);
    value ? ids.add(id) : ids.remove(id);
    changes[id] = (value: value, revision: ++_revision);
  }

  void merge(Iterable<String> remote) {
    ids
      ..clear()
      ..addAll(remote);
    for (final entry in changes.entries) {
      entry.value.value ? ids.add(entry.key) : ids.remove(entry.key);
    }
  }

  void acknowledge(Map<String, ({bool value, int revision})> sent) {
    for (final entry in sent.entries) {
      if (changes[entry.key] == entry.value) changes.remove(entry.key);
    }
  }

  void clear() {
    ids.clear();
    changes.clear();
  }

  Map<String, Object> toJson() => {
        'ids': ids.toList(),
        'changes': {for (final e in changes.entries) e.key: e.value.value},
      };

  void restore(Map<String, dynamic> json) {
    clear();
    ids.addAll(((json['ids'] as List?) ?? []).whereType<String>());
    final pending = (json['changes'] as Map?) ?? {};
    for (final entry in pending.entries) {
      if (entry.key is String && entry.value is bool) {
        changes[entry.key as String] =
            (value: entry.value as bool, revision: ++_revision);
      }
    }
    merge(ids.toList());
  }
}
