import 'dart:math';

/// A single HTTP request stored in the offline queue.
class OfflineQueueItem {
  /// Creates a queue item.
  OfflineQueueItem({
    required this.id,
    required this.method,
    required this.url,
    this.headers = const <String, String>{},
    this.body,
    required this.createdAt,
    this.attempts = 0,
    this.nextAttemptAt,
    String? idempotencyKey,
  }) : idempotencyKey = idempotencyKey ?? id;

  /// Creates a queue item with a generated id and the current timestamp.
  factory OfflineQueueItem.create({
    required String method,
    required String url,
    Map<String, String> headers = const <String, String>{},
    Object? body,
  }) {
    final suffix = Random().nextInt(1 << 32).toRadixString(16);
    final id = '${DateTime.now().microsecondsSinceEpoch}-$suffix';
    return OfflineQueueItem(
      id: id,
      idempotencyKey: id,
      method: method,
      url: url,
      headers: headers,
      body: body,
      createdAt: DateTime.now(),
    );
  }

  /// Stable queue key.
  final String id;

  /// Key sent with every replay of this item so a server can deduplicate a
  /// request whose response was lost. Generated once and never rotated.
  final String idempotencyKey;

  /// HTTP verb, for example `POST`.
  final String method;

  /// Absolute request URL.
  final String url;

  /// Request headers.
  final Map<String, String> headers;

  /// Request body, either a raw string or a JSON-encodable value.
  final Object? body;

  /// Time the item was first queued.
  final DateTime createdAt;

  /// Number of retry attempts already made.
  final int attempts;

  /// Earliest time the next retry may run.
  final DateTime? nextAttemptAt;

  /// Converts this item to a Hive-compatible map.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'idempotencyKey': idempotencyKey,
      'method': method,
      'url': url,
      'headers': headers.map(
        (key, value) => MapEntry<String, dynamic>(key, value),
      ),
      'body': body,
      'createdAt': createdAt.toIso8601String(),
      'attempts': attempts,
      'nextAttemptAt': nextAttemptAt?.toIso8601String(),
    };
  }

  /// Restores an item from a Hive-compatible map.
  factory OfflineQueueItem.fromMap(Map<dynamic, dynamic> map) {
    return OfflineQueueItem(
      id: map['id']?.toString() ?? '',
      idempotencyKey:
          map['idempotencyKey']?.toString() ?? map['id']?.toString() ?? '',
      method: map['method']?.toString() ?? 'GET',
      url: map['url']?.toString() ?? '',
      headers: _stringMap(map['headers']),
      body: map['body'],
      createdAt:
          DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      attempts: map['attempts'] is int ? map['attempts'] as int : 0,
      nextAttemptAt: DateTime.tryParse(map['nextAttemptAt']?.toString() ?? ''),
    );
  }

  /// Creates a copy with the provided fields replaced.
  OfflineQueueItem copyWith({
    String? id,
    String? idempotencyKey,
    String? method,
    String? url,
    Map<String, String>? headers,
    Object? body,
    DateTime? createdAt,
    int? attempts,
    DateTime? nextAttemptAt,
  }) {
    return OfflineQueueItem(
      id: id ?? this.id,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      method: method ?? this.method,
      url: url ?? this.url,
      headers: headers ?? this.headers,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      attempts: attempts ?? this.attempts,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
    );
  }

  static Map<String, String> _stringMap(Object? value) {
    if (value is! Map) return const <String, String>{};
    return value.map(
      (dynamic key, dynamic item) =>
          MapEntry<String, String>(key.toString(), item.toString()),
    );
  }
}
