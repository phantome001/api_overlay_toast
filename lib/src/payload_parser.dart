/// Helpers for turning REST or WebSocket payloads into toast messages.
class PayloadParser {
  const PayloadParser._();

  static const int _maxDepth = 6;

  static const List<String> _messageKeys = <String>[
    'message',
    'error',
    'msg',
    'detail',
    'reason',
    'status_message',
    'errorMessage',
    'description',
  ];

  static const List<String> _nestedKeys = <String>[
    'data',
    'error',
    'response',
    'result',
    'payload',
  ];

  /// Extracts a human-readable message from [payload].
  ///
  /// Supports plain strings, nested maps, validation error lists and
  /// validation error maps. Returns `null` when no message is found.
  static String? extractMessage(Object? payload, [int depth = 0]) {
    if (depth > _maxDepth) return null;

    if (payload is String) {
      final value = payload.trim();
      return value.isEmpty ? null : value;
    }

    if (payload is num || payload is bool) {
      return payload.toString();
    }

    if (payload is List) {
      for (final value in payload) {
        final message = extractMessage(value, depth + 1);
        if (message != null) return message;
      }
      return null;
    }

    final map = _asStringKeyedMap(payload);
    if (map == null) return null;

    for (final key in _messageKeys) {
      final value = map[key];
      if (value == null) continue;
      if (value is String || value is num || value is bool) {
        final message = extractMessage(value, depth + 1);
        if (message != null) return message;
      }
    }

    final errors = map['errors'];
    if (errors != null) {
      final message = extractMessage(errors, depth + 1);
      if (message != null) return message;
    }

    for (final key in _nestedKeys) {
      final value = map[key];
      if (value == null) continue;
      final message = extractMessage(value, depth + 1);
      if (message != null) return message;
    }

    return null;
  }

  /// Returns `true` when [payload] represents a successful operation.
  ///
  /// Recognizes 2xx status codes, `success: true`, `status: 'success'`,
  /// `status: 'ok'`, and numeric `statusCode`, `status_code` or `code` fields.
  static bool isSuccessResponse(Object? payload, [int depth = 0]) {
    if (depth > _maxDepth) return false;

    if (payload is num) {
      final code = payload.toInt();
      return code >= 200 && code < 300;
    }

    final map = _asStringKeyedMap(payload);
    if (map == null) return false;

    final success = map['success'];
    if (success is bool) return success;
    if (success is num) return success.toInt() == 1;

    final ok = map['ok'];
    if (ok is bool) return ok;

    final status = map['status'];
    if (status is String) {
      final normalized = status.toLowerCase().trim();
      if (normalized == 'success' ||
          normalized == 'ok' ||
          normalized == 'true') {
        return true;
      }
      if (normalized == 'error' ||
          normalized == 'fail' ||
          normalized == 'false') {
        return false;
      }
    }

    for (final key in const <String>['statusCode', 'status_code', 'code']) {
      final value = map[key];
      if (value is num) {
        final code = value.toInt();
        if (code >= 100 && code < 600) {
          return code >= 200 && code < 300;
        }
      }
      if (value is String) {
        final parsed = int.tryParse(value);
        if (parsed != null) {
          return parsed >= 200 && parsed < 300;
        }
      }
    }

    for (final key in _nestedKeys) {
      final value = map[key];
      if (value is Map || value is List) {
        final nested = _asStringKeyedMap(value);
        if (nested != null && isSuccessResponse(nested, depth + 1)) return true;
      }
    }

    return false;
  }

  static Map<String, dynamic>? _asStringKeyedMap(Object? value) {
    if (value is! Map) return null;
    return value.map(
      (dynamic key, dynamic item) =>
          MapEntry<String, dynamic>(key.toString(), item),
    );
  }
}
