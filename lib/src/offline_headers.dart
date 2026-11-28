import 'dart:async';

import 'offline_config.dart';
import 'offline_models.dart';

/// Headers that must never be written to the persistent queue box.
const Set<String> sensitiveHeaderNames = <String>{
  'authorization',
  'proxy-authorization',
  'cookie',
  'set-cookie',
  'x-api-key',
  'api-key',
  'x-auth-token',
  'x-csrf-token',
};

/// Removes credential-bearing headers before a request is persisted.
Map<String, String> headersForStorage(
  Map<String, String> headers, {
  bool rebuildOnReplay = false,
}) {
  if (rebuildOnReplay) return const <String, String>{};
  return <String, String>{
    for (final MapEntry<String, String> entry in headers.entries)
      if (!sensitiveHeaderNames.contains(entry.key.toLowerCase()))
        entry.key: entry.value,
  };
}

/// Builds the headers for one replay attempt.
///
/// A stable [OfflineQueueItem.idempotencyKey] is added unless the caller
/// already supplied the same header (case-insensitively), so a server that
/// honours idempotency keys can safely deduplicate a retried POST.
Future<Map<String, String>> replayHeaders(
  OfflineQueueItem item,
  OfflineConfig config,
) async {
  final builder = config.headersBuilder;
  final headers = <String, String>{
    ...(builder == null ? item.headers : await builder(item)),
  };
  final name = config.idempotencyHeader;
  final exists = headers.keys.any(
    (String key) => key.toLowerCase() == name.toLowerCase(),
  );
  if (!exists) headers[name] = item.idempotencyKey;
  return headers;
}
