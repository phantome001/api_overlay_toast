## 0.1.1

- Queued requests now carry a stable `idempotencyKey`, sent as
  `Idempotency-Key: <key>` on every replay so servers can deduplicate a POST
  whose response was lost. Existing callers can override the header name with
  `OfflineConfig.idempotencyHeader`.
- Added `OfflineConfig.headersBuilder`, called immediately before each replay
  so auth headers can be refreshed instead of reused after they expire.
- Credential-bearing headers (`Authorization`, cookies, API keys and tokens)
  are stripped before a request is persisted; when `headersBuilder` is set no
  headers are stored at all.
- Added tests for idempotency stability, header rebuilding and storage
  sanitisation.

## 0.1.0

- Initial release.
- Context-free toasts via a registered `GlobalKey<NavigatorState>`.
- Semantic toast types: success, error, warning, info, and guest prompt.
- Configurable animation, position, colors, blur, elevation, and timing.
- Swipe-to-dismiss and optional action pill.
- REST/WebSocket payload parsing with nested error-message extraction.
- Optional Hive-backed offline queue with `connectivity_plus` auto-sync and exponential backoff.
- Queue inspection, removal, clearing, and change callbacks.
- Example app and test suite.
