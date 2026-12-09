import 'dart:async';

const accountCleanupPrefix = '1212_deleted_account_cleanup_v1:';
String accountCleanupKey(String uid) => '$accountCleanupPrefix$uid';

/// After server-confirmed deletion, a failed push unregister must not block
/// the remaining device cleanup or sign-out.
Future<Set<String>> runCleanupSteps(
    Map<String, Future<void> Function()> steps) async {
  final failures = <String>{};
  for (final entry in steps.entries) {
    try {
      await entry.value().timeout(const Duration(seconds: 10));
    } catch (_) {
      failures.add(entry.key);
    }
  }
  return failures;
}
