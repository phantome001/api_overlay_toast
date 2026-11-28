import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;

import 'offline_config.dart';
import 'offline_headers.dart';
import 'offline_models.dart';
import 'payload_parser.dart';
import 'toast_config.dart';
import 'toast_overlay.dart';

/// Context-free entry point for showing toasts and managing the offline queue.
class ApiOverlayToast {
  const ApiOverlayToast._();

  /// Global toast styling defaults. Replace before calling any show method.
  static ToastConfig config = const ToastConfig();

  static GlobalKey<NavigatorState>? _navigatorKey;
  static OverlayEntry? _entry;
  static Timer? _timer;
  static GlobalKey<AnimatedToastOverlayState>? _toastKey;

  static OfflineConfig? _offlineConfig;
  static Box<dynamic>? _box;
  static final Map<String, Map<dynamic, dynamic>> _memoryQueue =
      <String, Map<dynamic, dynamic>>{};
  static StreamSubscription<List<ConnectivityResult>>?
  _connectivitySubscription;
  static bool _isOnline = true;
  static bool _syncing = false;
  static void Function()? _queueChangedCallback;

  /// Registers the navigator key that enables context-free notifications.
  ///
  /// Pass the same key to `MaterialApp(navigatorKey: key)`.
  static void init({
    required GlobalKey<NavigatorState> navigatorKey,
    ToastConfig? config,
  }) {
    _navigatorKey = navigatorKey;
    if (config != null) ApiOverlayToast.config = config;
  }

  /// Shows a green success toast.
  static void success({
    required String message,
    BuildContext? context,
    String? actionLabel,
    VoidCallback? onAction,
    ToastConfig? config,
  }) {
    show(
      type: ToastType.success,
      message: message,
      context: context,
      actionLabel: actionLabel,
      onAction: onAction,
      config: config,
    );
  }

  /// Shows a red error toast.
  static void error({
    required String message,
    BuildContext? context,
    String? actionLabel,
    VoidCallback? onAction,
    ToastConfig? config,
  }) {
    show(
      type: ToastType.error,
      message: message,
      context: context,
      actionLabel: actionLabel,
      onAction: onAction,
      config: config,
    );
  }

  /// Shows an amber warning toast.
  static void warning({
    required String message,
    BuildContext? context,
    String? actionLabel,
    VoidCallback? onAction,
    ToastConfig? config,
  }) {
    show(
      type: ToastType.warning,
      message: message,
      context: context,
      actionLabel: actionLabel,
      onAction: onAction,
      config: config,
    );
  }

  /// Shows a blue informational toast.
  static void info({
    required String message,
    BuildContext? context,
    String? actionLabel,
    VoidCallback? onAction,
    ToastConfig? config,
  }) {
    show(
      type: ToastType.info,
      message: message,
      context: context,
      actionLabel: actionLabel,
      onAction: onAction,
      config: config,
    );
  }

  /// Shows a purple toast with an optional action pill.
  static void guestPrompt({
    required String message,
    BuildContext? context,
    String? actionLabel,
    VoidCallback? onAction,
    ToastConfig? config,
  }) {
    show(
      type: ToastType.guestPrompt,
      message: message,
      context: context,
      actionLabel: actionLabel ?? 'OK',
      onAction: onAction,
      config: config,
    );
  }

  /// Shows a toast of an explicit [type].
  ///
  /// If [context] is supplied its nearest [OverlayState] is used. Otherwise
  /// the key registered through [init] is used. A new toast replaces the
  /// current one, so rapid calls never stack or leak tickers.
  static void show({
    required ToastType type,
    required String message,
    BuildContext? context,
    String? actionLabel,
    VoidCallback? onAction,
    ToastConfig? config,
  }) {
    _showOverlay(
      overlay: _overlayFor(context),
      type: type,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      config: config,
    );
  }

  /// Resolves the overlay once, before any asynchronous work starts.
  static OverlayState? _overlayFor(BuildContext? context) {
    if (context != null && context.mounted) {
      final overlay = context.findAncestorStateOfType<OverlayState>();
      if (overlay != null) return overlay;
    }
    return _navigatorKey?.currentState?.overlay;
  }

  static void _showOverlay({
    required OverlayState? overlay,
    required ToastType type,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
    ToastConfig? config,
  }) {
    if (overlay == null || !overlay.mounted) return;
    final effective = config ?? ApiOverlayToast.config;

    _removeEntry();

    final key = GlobalKey<AnimatedToastOverlayState>();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => AnimatedToastOverlay(
        key: key,
        type: type,
        message: message,
        config: effective,
        actionLabel: actionLabel,
        onAction: onAction,
        onDismissed: () {
          if (identical(_entry, entry)) _removeEntry();
        },
      ),
    );

    _toastKey = key;
    _entry = entry;
    overlay.insert(entry);
    _timer = Timer(effective.duration, _dismiss);
  }

  /// Dismisses the current toast immediately.
  static void dismiss() => _removeEntry();

  static void _dismiss() {
    final state = _toastKey?.currentState;
    if (state != null) {
      unawaited(state.dismiss());
    } else {
      _removeEntry();
    }
  }

  static void _removeEntry() {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry = null;
    _toastKey = null;
  }

  /// Parses a REST response payload and shows the matching semantic toast.
  static void fromApi(
    Object? payload, {
    BuildContext? context,
    String? fallbackMessage,
    String? actionLabel,
    VoidCallback? onAction,
    ToastConfig? config,
  }) {
    final message =
        PayloadParser.extractMessage(payload) ??
        fallbackMessage ??
        'Request completed';
    if (PayloadParser.isSuccessResponse(payload)) {
      success(
        message: message,
        context: context,
        actionLabel: actionLabel,
        onAction: onAction,
        config: config,
      );
    } else {
      error(
        message: message,
        context: context,
        actionLabel: actionLabel,
        onAction: onAction,
        config: config,
      );
    }
  }

  /// Decodes a WebSocket JSON string and calls [fromApi].
  static void fromSocket(
    String source, {
    BuildContext? context,
    String? fallbackMessage,
    ToastConfig? config,
  }) {
    try {
      fromApi(
        jsonDecode(source),
        context: context,
        fallbackMessage: fallbackMessage,
        config: config,
      );
    } on Object {
      error(
        message: 'Invalid socket payload',
        context: context,
        config: config,
      );
    }
  }

  /// Shows an error toast only when [payload] contains a message.
  static void errorFromApi(
    Object? payload, {
    BuildContext? context,
    ToastConfig? config,
  }) {
    final message = PayloadParser.extractMessage(payload);
    if (message == null) return;
    error(message: message, context: context, config: config);
  }

  /// Shows a success toast only when [payload] contains a message.
  static void successFromApi(
    Object? payload, {
    BuildContext? context,
    ToastConfig? config,
  }) {
    final message = PayloadParser.extractMessage(payload);
    if (message == null) return;
    success(message: message, context: context, config: config);
  }

  /// Initializes offline mode.
  ///
  /// Call `Hive.initFlutter()` before this method when [config.persistQueue]
  /// is true. Connectivity changes are observed and the queue is synced
  /// automatically when [OfflineConfig.autoSyncOnConnectivity] is enabled.
  static Future<void> initOffline({required OfflineConfig config}) async {
    _offlineConfig = config;

    if (config.persistQueue) {
      _box = Hive.isBoxOpen(config.queueName)
          ? Hive.box<dynamic>(config.queueName)
          : await Hive.openBox<dynamic>(config.queueName);
    } else {
      _box = null;
      _memoryQueue.clear();
    }

    await _connectivitySubscription?.cancel();
    _isOnline = await _checkOnline();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) {
      _isOnline = results.any((result) => result != ConnectivityResult.none);
      if (_isOnline && _offlineConfig?.autoSyncOnConnectivity == true) {
        unawaited(syncOfflineQueue());
      }
    });
    _notifyQueueChanged();
  }

  /// Whether offline mode has been initialized and enabled.
  static bool get isOfflineModeEnabled => _offlineConfig?.enabled ?? false;

  /// Last known connectivity state.
  static bool get isOnline => _isOnline;

  /// Whether a queue sync is currently running.
  static bool get isSyncing => _syncing;

  /// Number of queued requests.
  static int get offlineQueueLength => _queueKeys.length;

  /// Returns a snapshot of all queued requests.
  static List<OfflineQueueItem> getOfflineQueue() {
    final items = <OfflineQueueItem>[];
    for (final key in _queueKeys) {
      final raw = _readRaw(key);
      if (raw != null) items.add(OfflineQueueItem.fromMap(raw));
    }
    items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return items;
  }

  /// Registers a callback invoked whenever the queue changes.
  static void setOfflineQueueChangedCallback(void Function()? callback) {
    _queueChangedCallback = callback;
  }

  /// Removes every queued request.
  static Future<void> clearOfflineQueue() async {
    await _clearRaw();
    _notifyQueueChanged();
  }

  /// Removes one queued request by [id].
  static Future<void> removeOfflineQueueItem(String id) async {
    await _deleteRaw(id);
    _notifyQueueChanged();
  }

  /// Cancels connectivity listening. The Hive box is left open for reuse.
  static Future<void> disposeOffline() async {
    await _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
  }

  /// Executes an HTTP call, queueing it when the device is offline.
  ///
  /// The response body is parsed with [PayloadParser] and shown as a toast.
  /// Returns the [http.Response] for successful online calls, otherwise null.
  static Future<http.Response?> callApiWithOffline({
    required String method,
    required String url,
    Map<String, String> headers = const <String, String>{},
    Object? body,
    BuildContext? context,
    String? fallbackSuccessMessage,
    String? fallbackErrorMessage,
  }) async {
    final overlay = _overlayFor(context);
    final offline = _offlineConfig;
    if (offline == null || !offline.enabled) {
      return _sendAndReport(
        method: method,
        url: url,
        headers: headers,
        body: body,
        overlay: overlay,
        fallbackSuccessMessage: fallbackSuccessMessage,
        fallbackErrorMessage: fallbackErrorMessage,
      );
    }

    if (!_isOnline) {
      await _enqueue(method: method, url: url, headers: headers, body: body);
      if (offline.showOfflineNotification) {
        _showOverlay(
          overlay: overlay,
          type: ToastType.warning,
          message: offline.offlineMessage,
        );
      }
      return null;
    }

    try {
      return await _sendAndReport(
        method: method,
        url: url,
        headers: headers,
        body: body,
        overlay: overlay,
        fallbackSuccessMessage: fallbackSuccessMessage,
        fallbackErrorMessage: fallbackErrorMessage,
      );
    } on Object catch (exception) {
      if (!_isOnline) {
        await _enqueue(method: method, url: url, headers: headers, body: body);
        if (offline.showOfflineNotification) {
          _showOverlay(
            overlay: overlay,
            type: ToastType.warning,
            message: offline.offlineMessage,
          );
        }
        return null;
      }
      _showOverlay(
        overlay: overlay,
        type: ToastType.error,
        message: fallbackErrorMessage ?? 'Request failed: $exception',
      );
      return null;
    }
  }

  /// Retries queued requests whose backoff delay has elapsed.
  static Future<void> syncOfflineQueue({BuildContext? context}) async {
    final overlay = _overlayFor(context);
    final offline = _offlineConfig;
    if (offline == null || !offline.enabled || _syncing || !_isOnline) return;

    _syncing = true;
    try {
      for (final item in getOfflineQueue()) {
        final next = item.nextAttemptAt;
        if (next != null && next.isAfter(DateTime.now())) continue;

        try {
          final response = await _sendRequest(
            method: item.method,
            url: item.url,
            headers: await replayHeaders(item, offline),
            body: item.body,
          );
          if (response.statusCode >= 200 && response.statusCode < 300) {
            await _deleteRaw(item.id);
            _notifyQueueChanged();
          } else {
            await _handleFailedAttempt(item, offline, overlay);
          }
        } on Object {
          await _handleFailedAttempt(item, offline, overlay);
        }
      }
    } finally {
      _syncing = false;
    }
  }

  static Future<http.Response?> _sendAndReport({
    required String method,
    required String url,
    required Map<String, String> headers,
    required Object? body,
    required OverlayState? overlay,
    required String? fallbackSuccessMessage,
    required String? fallbackErrorMessage,
  }) async {
    final response = await _sendRequest(
      method: method,
      url: url,
      headers: headers,
      body: body,
    );
    _showResponse(
      response,
      overlay: overlay,
      fallbackSuccessMessage: fallbackSuccessMessage,
      fallbackErrorMessage: fallbackErrorMessage,
    );
    return response;
  }

  static Future<http.Response> _sendRequest({
    required String method,
    required String url,
    required Map<String, String> headers,
    required Object? body,
  }) async {
    final client = http.Client();
    try {
      final request = http.Request(method.toUpperCase(), Uri.parse(url))
        ..headers.addAll(headers);
      if (body != null) {
        request.body = body is String ? body : jsonEncode(body);
      }
      final streamed = await client.send(request);
      return await http.Response.fromStream(streamed);
    } finally {
      client.close();
    }
  }

  static void _showResponse(
    http.Response response, {
    required OverlayState? overlay,
    required String? fallbackSuccessMessage,
    required String? fallbackErrorMessage,
  }) {
    Object? parsed;
    try {
      parsed = response.body.isEmpty ? null : jsonDecode(response.body);
    } on Object {
      parsed = response.body.isEmpty ? null : response.body;
    }

    final message = PayloadParser.extractMessage(parsed);
    final ok = response.statusCode >= 200 && response.statusCode < 300;
    final text =
        message ??
        (ok
            ? fallbackSuccessMessage ?? 'Request succeeded'
            : fallbackErrorMessage ??
                  'Request failed (${response.statusCode})');

    _showOverlay(
      overlay: overlay,
      type: ok ? ToastType.success : ToastType.error,
      message: text,
    );
  }

  static Future<void> _enqueue({
    required String method,
    required String url,
    required Map<String, String> headers,
    required Object? body,
  }) async {
    final offline = _offlineConfig;
    if (offline == null) return;

    final keys = _queueKeys.toList();
    if (keys.length >= offline.maxQueueSize && keys.isNotEmpty) {
      await _deleteRaw(keys.first);
    }

    final item = OfflineQueueItem.create(
      method: method,
      url: url,
      headers: headersForStorage(
        headers,
        rebuildOnReplay: offline.headersBuilder != null,
      ),
      body: body,
    );
    await _writeRaw(item.id, item.toMap());
    _notifyQueueChanged();
  }

  static Future<void> _handleFailedAttempt(
    OfflineQueueItem item,
    OfflineConfig offline,
    OverlayState? overlay,
  ) async {
    final attempts = item.attempts + 1;
    if (attempts >= offline.maxRetries) {
      await _deleteRaw(item.id);
      if (offline.showExhaustedNotification) {
        _showOverlay(
          overlay: overlay,
          type: ToastType.error,
          message: offline.exhaustedMessage,
        );
      }
    } else {
      final delay = offline.retryDelayFor(attempts);
      final next = DateTime.now().add(delay);
      await _writeRaw(
        item.id,
        item.copyWith(attempts: attempts, nextAttemptAt: next).toMap(),
      );
      if (offline.showRetryNotification) {
        _showOverlay(
          overlay: overlay,
          type: ToastType.info,
          message: '${offline.retryMessage} (${delay.inSeconds}s)',
        );
      }
    }
    _notifyQueueChanged();
  }

  static Future<bool> _checkOnline() async {
    final results = await Connectivity().checkConnectivity();
    return results.any((result) => result != ConnectivityResult.none);
  }

  static Iterable<String> get _queueKeys {
    if (_offlineConfig?.persistQueue == true) {
      return _box?.keys.map((Object? key) => key.toString()) ??
          const Iterable<String>.empty();
    }
    return _memoryQueue.keys;
  }

  static Map<dynamic, dynamic>? _readRaw(String id) {
    if (_offlineConfig?.persistQueue == true) {
      final value = _box?.get(id);
      return value is Map ? value : null;
    }
    return _memoryQueue[id];
  }

  static Future<void> _writeRaw(String id, Map<String, dynamic> value) async {
    if (_offlineConfig?.persistQueue == true) {
      await _box?.put(id, value);
    } else {
      _memoryQueue[id] = value;
    }
  }

  static Future<void> _deleteRaw(String id) async {
    if (_offlineConfig?.persistQueue == true) {
      await _box?.delete(id);
    } else {
      _memoryQueue.remove(id);
    }
  }

  static Future<void> _clearRaw() async {
    if (_offlineConfig?.persistQueue == true) {
      await _box?.clear();
    } else {
      _memoryQueue.clear();
    }
  }

  static void _notifyQueueChanged() => _queueChangedCallback?.call();
}
