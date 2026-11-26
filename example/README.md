# api_overlay_toast example

A small `WidgetsApp` demo showing every toast type, REST/WebSocket payload parsing, the action pill, and optional Hive-backed offline queueing.

From this directory:

```bash
flutter pub get
flutter run
```

The app registers a `GlobalKey<NavigatorState>` in `main.dart` and passes it to `ApiOverlayToast.init`, so every demo button can call the API without a `BuildContext`.
