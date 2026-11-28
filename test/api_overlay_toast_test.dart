import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:api_overlay_toast/api_overlay_toast.dart';
import 'package:api_overlay_toast/src/offline_headers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PayloadParser', () {
    test('extracts messages from common REST shapes', () {
      expect(PayloadParser.extractMessage('Saved'), 'Saved');
      expect(
        PayloadParser.extractMessage(<String, dynamic>{
          'data': <String, dynamic>{'message': 'Created'},
        }),
        'Created',
      );
      expect(
        PayloadParser.extractMessage(<String, dynamic>{
          'errors': <String>['Email is required'],
        }),
        'Email is required',
      );
      expect(
        PayloadParser.extractMessage(<String, dynamic>{
          'error': <String, dynamic>{'description': 'Bad token'},
        }),
        'Bad token',
      );
      expect(PayloadParser.extractMessage(<String, dynamic>{}), isNull);
    });

    test('detects successful and failed responses', () {
      expect(PayloadParser.isSuccessResponse(200), isTrue);
      expect(
        PayloadParser.isSuccessResponse(<String, dynamic>{
          'success': true,
          'message': 'Done',
        }),
        isTrue,
      );
      expect(
        PayloadParser.isSuccessResponse(<String, dynamic>{
          'status': 'error',
          'message': 'Nope',
        }),
        isFalse,
      );
      expect(
        PayloadParser.isSuccessResponse(<String, dynamic>{
          'response': <String, dynamic>{'statusCode': 201},
        }),
        isTrue,
      );
    });
  });

  test('ToastConfig copyWith replaces only the provided values', () {
    const config = ToastConfig(position: ToastPosition.bottom);
    final copy = config.copyWith(
      duration: const Duration(seconds: 9),
      successColor: const Color(0xFF000001),
    );

    expect(copy.position, ToastPosition.bottom);
    expect(copy.duration, const Duration(seconds: 9));
    expect(copy.successColor, const Color(0xFF000001));
    expect(copy.errorColor, config.errorColor);
    expect(config.glyphFor(ToastType.success), '✓');
    expect(config.colorFor(ToastType.error), config.errorColor);
  });

  test('OfflineConfig uses capped exponential backoff', () {
    const config = OfflineConfig(
      baseRetryDelay: Duration(seconds: 1),
      maxRetryDelay: Duration(seconds: 4),
    );

    expect(config.retryDelayFor(1), const Duration(seconds: 1));
    expect(config.retryDelayFor(2), const Duration(seconds: 2));
    expect(config.retryDelayFor(3), const Duration(seconds: 4));
    expect(config.retryDelayFor(8), const Duration(seconds: 4));
  });

  test('OfflineQueueItem round-trips through Hive-compatible maps', () {
    final item = OfflineQueueItem.create(
      method: 'PATCH',
      url: 'https://example.com/items/1',
      headers: <String, String>{'Authorization': 'Bearer test'},
      body: <String, dynamic>{'done': true},
    );

    final restored = OfflineQueueItem.fromMap(item.toMap());

    expect(restored.id, item.id);
    expect(restored.method, 'PATCH');
    expect(restored.url, item.url);
    expect(restored.headers['Authorization'], 'Bearer test');
    expect(restored.body, isA<Map>());
    expect(restored.createdAt, item.createdAt);
    expect(restored.idempotencyKey, item.id);
    expect(item.copyWith(attempts: 2).idempotencyKey, item.idempotencyKey);
  });

  test('idempotency key survives a Hive round-trip of an old map', () {
    final restored = OfflineQueueItem.fromMap(<String, dynamic>{
      'id': 'legacy-1',
      'method': 'POST',
      'url': 'https://example.com/events',
      'headers': <String, String>{},
      'createdAt': DateTime.now().toIso8601String(),
    });
    expect(restored.idempotencyKey, 'legacy-1');
  });

  test('stored headers drop credentials and can defer to a builder', () {
    const headers = <String, String>{
      'Content-Type': 'application/json',
      'Authorization': 'Bearer secret',
      'cookie': 'session=abc',
      'X-Api-Key': 'key',
    };

    final stored = headersForStorage(headers);
    expect(stored['Content-Type'], 'application/json');
    expect(stored.containsKey('Authorization'), isFalse);
    expect(stored.containsKey('cookie'), isFalse);
    expect(stored.containsKey('X-Api-Key'), isFalse);

    expect(headersForStorage(headers, rebuildOnReplay: true), isEmpty);
  });

  test('replay adds a stable idempotency key and rebuilds headers', () async {
    final item = OfflineQueueItem.create(
      method: 'POST',
      url: 'https://example.com/charge',
      headers: const <String, String>{'Content-Type': 'application/json'},
    );

    final first = await replayHeaders(item, const OfflineConfig());
    expect(first['Idempotency-Key'], item.idempotencyKey);
    expect(first['Content-Type'], 'application/json');

    final second = await replayHeaders(
      item.copyWith(attempts: 1),
      const OfflineConfig(),
    );
    expect(second['Idempotency-Key'], first['Idempotency-Key']);

    final rebuilt = await replayHeaders(
      item,
      OfflineConfig(
        headersBuilder: (queued) async => <String, String>{
          'Authorization': 'Bearer fresh-${queued.attempts}',
        },
      ),
    );
    expect(rebuilt['Authorization'], 'Bearer fresh-0');
    expect(rebuilt.containsKey('Content-Type'), isFalse);
    expect(rebuilt['Idempotency-Key'], item.idempotencyKey);
  });

  test('an explicit idempotency header is not overwritten', () async {
    final item = OfflineQueueItem.create(
      method: 'POST',
      url: 'https://example.com/charge',
      headers: const <String, String>{'idempotency-key': 'caller-value'},
    );
    final headers = await replayHeaders(item, const OfflineConfig());
    expect(headers['idempotency-key'], 'caller-value');
    expect(headers.containsKey('Idempotency-Key'), isFalse);
  });

  group('overlay', () {
    testWidgets('shows a toast and dismisses it on swipe', (tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      ApiOverlayToast.init(
        navigatorKey: navigatorKey,
        config: const ToastConfig(
          duration: Duration(seconds: 30),
          animationDuration: Duration(milliseconds: 1),
        ),
      );
      addTearDown(ApiOverlayToast.dismiss);

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Navigator(
            key: navigatorKey,
            onGenerateRoute: (_) => PageRouteBuilder<void>(
              pageBuilder: (_, _, _) => const SizedBox.expand(),
            ),
          ),
        ),
      );

      ApiOverlayToast.success(message: 'Saved successfully');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(find.text('Saved successfully'), findsOneWidget);

      await tester.fling(
        find.text('Saved successfully'),
        const Offset(0, -600),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('Saved successfully'), findsNothing);
    });

    testWidgets('action pill invokes the callback', (tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      var tapped = false;
      ApiOverlayToast.init(
        navigatorKey: navigatorKey,
        config: const ToastConfig(
          duration: Duration(seconds: 30),
          animationDuration: Duration(milliseconds: 1),
        ),
      );
      addTearDown(ApiOverlayToast.dismiss);

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Navigator(
            key: navigatorKey,
            onGenerateRoute: (_) => PageRouteBuilder<void>(
              pageBuilder: (_, _, _) => const SizedBox.expand(),
            ),
          ),
        ),
      );

      ApiOverlayToast.guestPrompt(
        message: 'Create an account to sync',
        actionLabel: 'Sign up',
        onAction: () => tapped = true,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));

      expect(find.text('Sign up'), findsOneWidget);
      await tester.tap(find.text('Sign up'));
      expect(tapped, isTrue);
    });
  });

  testWidgets('queues requests while offline and manages the queue', (
    tester,
  ) async {
    const methodChannel = MethodChannel(
      'dev.fluttercommunity.plus/connectivity',
    );
    const eventChannel = EventChannel(
      'dev.fluttercommunity.plus/connectivity_status',
    );
    MockStreamHandlerEventSink? events;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(methodChannel, (call) async {
        if (call.method == 'check') return <String>['wifi'];
        return null;
      })
      ..setMockStreamHandler(
        eventChannel,
        MockStreamHandler.inline(
          onListen: (_, sink) {
            events = sink;
          },
          onCancel: (_) {},
        ),
      );

    addTearDown(() async {
      await ApiOverlayToast.disposeOffline();
      await ApiOverlayToast.clearOfflineQueue();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(methodChannel, null)
        ..setMockStreamHandler(eventChannel, null);
    });

    await ApiOverlayToast.initOffline(
      config: const OfflineConfig(
        persistQueue: false,
        autoSyncOnConnectivity: false,
        showOfflineNotification: false,
        showRetryNotification: false,
        showExhaustedNotification: false,
      ),
    );
    expect(ApiOverlayToast.isOnline, isTrue);

    events!.success(<String>['none']);
    await tester.pump();
    expect(ApiOverlayToast.isOnline, isFalse);

    final response = await ApiOverlayToast.callApiWithOffline(
      method: 'POST',
      url: 'https://example.com/events',
      headers: const <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer expired-token',
      },
      body: <String, dynamic>{'id': 1},
    );
    expect(response, isNull);
    expect(ApiOverlayToast.offlineQueueLength, 1);

    final item = ApiOverlayToast.getOfflineQueue().single;
    expect(item.method, 'POST');
    expect(item.body, isA<Map>());
    expect(item.headers['Content-Type'], 'application/json');
    expect(item.headers.containsKey('Authorization'), isFalse);
    expect(item.idempotencyKey, isNotEmpty);

    await ApiOverlayToast.removeOfflineQueueItem(item.id);
    expect(ApiOverlayToast.offlineQueueLength, 0);

    await ApiOverlayToast.callApiWithOffline(
      method: 'POST',
      url: 'https://example.com/events',
    );
    expect(ApiOverlayToast.offlineQueueLength, 1);

    await ApiOverlayToast.clearOfflineQueue();
    expect(ApiOverlayToast.offlineQueueLength, 0);
  });
}
