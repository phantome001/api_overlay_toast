import 'dart:async';

import 'package:flutter/widgets.dart';

import 'offline_models.dart';

/// Immutable configuration for the offline queue.
@immutable
class OfflineConfig {
  /// Creates an offline configuration.
  const OfflineConfig({
    this.enabled = true,
    this.maxRetries = 3,
    this.baseRetryDelay = const Duration(seconds: 1),
    this.maxRetryDelay = const Duration(seconds: 60),
    this.queueName = 'api_overlay_toast_offline_queue',
    this.showOfflineNotification = true,
    this.showRetryNotification = true,
    this.showExhaustedNotification = true,
    this.autoSyncOnConnectivity = true,
    this.maxQueueSize = 100,
    this.persistQueue = true,
    this.offlineMessage = "You're offline. Request queued.",
    this.retryMessage = 'Connection restored. Retrying...',
    this.exhaustedMessage = 'Failed after max retries.',
    this.headersBuilder,
    this.idempotencyHeader = 'Idempotency-Key',
  });

  /// Master switch for offline mode.
  final bool enabled;

  /// Maximum retry attempts per queued request.
  final int maxRetries;

  /// Base delay used for exponential backoff.
  final Duration baseRetryDelay;

  /// Upper bound for exponential backoff.
  final Duration maxRetryDelay;

  /// Hive box name used when [persistQueue] is true.
  final String queueName;

  /// Whether to show a toast when a request is queued.
  final bool showOfflineNotification;

  /// Whether to show a toast when a retry starts.
  final bool showRetryNotification;

  /// Whether to show a toast when retries are exhausted.
  final bool showExhaustedNotification;

  /// Whether to sync automatically when connectivity returns.
  final bool autoSyncOnConnectivity;

  /// Maximum number of queued requests.
  final int maxQueueSize;

  /// Whether the queue is persisted with Hive instead of kept in memory.
  final bool persistQueue;

  /// Message shown when a request is queued while offline.
  final String offlineMessage;

  /// Message shown before a retry attempt.
  final String retryMessage;

  /// Message shown when a request is removed after exhausting retries.
  final String exhaustedMessage;

  /// Rebuilds request headers immediately before a queued item is replayed.
  ///
  /// Use this to fetch a fresh token instead of reusing one that was saved
  /// when the request was queued. When set, stored headers are not persisted
  /// at all and the map returned here becomes the full header set.
  final FutureOr<Map<String, String>> Function(OfflineQueueItem item)?
  headersBuilder;

  /// Header name used to deduplicate replays of the same queued request.
  final String idempotencyHeader;

  /// Returns the delay for retry attempt [attempt], starting at 1.
  Duration retryDelayFor(int attempt) {
    final exponent = attempt < 1 ? 0 : attempt - 1;
    final multiplier = 1 << exponent;
    final microseconds = baseRetryDelay.inMicroseconds * multiplier;
    final capped = microseconds > maxRetryDelay.inMicroseconds
        ? maxRetryDelay.inMicroseconds
        : microseconds;
    return Duration(microseconds: capped);
  }

  /// Creates a copy with the provided fields replaced.
  OfflineConfig copyWith({
    bool? enabled,
    int? maxRetries,
    Duration? baseRetryDelay,
    Duration? maxRetryDelay,
    String? queueName,
    bool? showOfflineNotification,
    bool? showRetryNotification,
    bool? showExhaustedNotification,
    bool? autoSyncOnConnectivity,
    int? maxQueueSize,
    bool? persistQueue,
    String? offlineMessage,
    String? retryMessage,
    String? exhaustedMessage,
    FutureOr<Map<String, String>> Function(OfflineQueueItem item)?
    headersBuilder,
    String? idempotencyHeader,
  }) {
    return OfflineConfig(
      enabled: enabled ?? this.enabled,
      maxRetries: maxRetries ?? this.maxRetries,
      baseRetryDelay: baseRetryDelay ?? this.baseRetryDelay,
      maxRetryDelay: maxRetryDelay ?? this.maxRetryDelay,
      queueName: queueName ?? this.queueName,
      showOfflineNotification:
          showOfflineNotification ?? this.showOfflineNotification,
      showRetryNotification:
          showRetryNotification ?? this.showRetryNotification,
      showExhaustedNotification:
          showExhaustedNotification ?? this.showExhaustedNotification,
      autoSyncOnConnectivity:
          autoSyncOnConnectivity ?? this.autoSyncOnConnectivity,
      maxQueueSize: maxQueueSize ?? this.maxQueueSize,
      persistQueue: persistQueue ?? this.persistQueue,
      offlineMessage: offlineMessage ?? this.offlineMessage,
      retryMessage: retryMessage ?? this.retryMessage,
      exhaustedMessage: exhaustedMessage ?? this.exhaustedMessage,
      headersBuilder: headersBuilder ?? this.headersBuilder,
      idempotencyHeader: idempotencyHeader ?? this.idempotencyHeader,
    );
  }
}
