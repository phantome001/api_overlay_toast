/// Context-free overlay notifications for Flutter, with automatic REST and
/// WebSocket payload parsing and an optional Hive-backed offline queue.
///
/// Inspired by the public API described by Er. Samir Bogati's
/// `live_api_notification` package. This implementation is written from
/// scratch and is not a copy of that package's source code.
library;

export 'src/offline_config.dart';
export 'src/offline_models.dart';
export 'src/payload_parser.dart';
export 'src/toast_config.dart';
export 'src/toast_manager.dart';
export 'src/toast_overlay.dart';
