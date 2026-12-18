# Changelog

All notable changes to the **School ERP Parent App** are documented in this file.

## [2.0.0] — 2026-05-30

### Robust API & Error Handling Overhaul

Reworked how the app behaves when the backend or an API endpoint crashes, times
out, or returns a non-JSON body (e.g. a Laravel HTML error page). Previously
these failures could surface as raw exception text or a grey/red error screen.
Now every failure mode is caught, classified, and shown through a consistent,
friendly retry UI.

#### Added
- **Typed exception layer** — `lib/core/error/app_exception.dart`
  - `AppErrorType` enum: `noInternet`, `timeout`, `server`, `unauthorized`,
    `notFound`, `badResponse`, `unknown`.
  - `AppException` class with a user-facing `message`, optional `statusCode`,
    and the original `cause`/`stackTrace` (for logging only).
  - `AppException.fromDio()` maps Dio failures (timeouts, connection errors,
    4xx/5xx status codes) to a friendly, classified error.
  - `AppException.from()` normalizes **any** thrown object — `DioException`,
    `SocketException`, parsing `TypeError`/`FormatException`, or a bare `String`.
  - Extracts server-provided messages from Laravel-style `{ "message": ... }`,
    `{ "error": ... }`, and `{ "errors": { field: [msg] } }` bodies.
- **Central error handler** — `lib/core/error/error_handler.dart`
  - `ErrorHandler.handle()` normalizes and logs errors in one place; a single
    seam where a crash reporter (Crashlytics/Sentry) can be added later without
    touching call sites.
- **Safe response parser** — `lib/core/api/response_parser.dart`
  - `asMap`, `dataField`, `dataList`, `dataMap`, `dataMapList` helpers that
    validate the response shape **before** reading it, converting malformed-body
    crashes into a typed `AppException`.
- **Release-mode crash fallback** — `lib/shared/widgets/app_error_fallback.dart`
  - A minimal, friendly widget shown by `ErrorWidget.builder` in release builds
    instead of Flutter's default grey/red error box.

#### Changed
- **`lib/core/api/api_client.dart`** — increased timeouts to eliminate false
  "crash" timeouts on a healthy-but-slow backend:
  - `connectTimeout`: `5s` → `15s`
  - `receiveTimeout`: `3s` → `30s`
  - added `sendTimeout`: `30s`
- **`lib/core/api/auth_interceptor.dart`** — every non-401/503 failure is now
  normalized into a typed `AppException` before propagating, so even
  repositories that don't catch errors yield a friendly, classified result.
  Existing 401 (logout → `/login`) and 503 (maintenance redirect) behavior is
  unchanged.
- **`lib/main.dart`** — added a global crash boundary:
  - `runZonedGuarded` around app startup to catch escaped async errors.
  - `FlutterError.onError` routes framework errors through `ErrorHandler`.
  - `ErrorWidget.builder` shows `AppErrorFallback` in release builds.
- **`lib/shared/widgets/error_state_widget.dart`** — now accepts the raw thrown
  `error` object and derives its icon, title, message, and retry affordance from
  the error **type** (e.g. wifi-off icon for no connection, lock for expired
  session) instead of fragile `.contains()` string matching. The legacy
  `message`-only constructor is retained for back-compatibility.
- **Repositories hardened with safe parsing** — replaced direct
  `response.data['data']` / `Model.fromJson(response.data)` access with the
  `ResponseParser` helpers and removed no-op `try/catch { rethrow }` blocks
  across all feature repositories:
  - `features/dashboard/data/dashboard_repository.dart`
  - `features/attendance/data/attendance_repository.dart`
  - `features/homework/data/homework_repository.dart`
  - `features/notices/data/notice_repository.dart`
  - `features/profile/data/profile_repository.dart`
  - `features/study_center/data/study_center_repository.dart`
  - `features/transport/data/transport_repository.dart`
  - `features/timetable/data/timetable_repository.dart`
  - `features/online_exam/data/online_exam_repository.dart`
  - `features/exams/data/exam_repository.dart`
  - `features/fees/data/fee_repository.dart`
  - `features/communication_history/data/communication_history_repository.dart`
  - `features/health/data/health_repository.dart`
  - `features/school_visits/data/school_visit_repository.dart`
  - `features/gallery/data/gallery_repository.dart`
  - `features/library/data/library_repository.dart`
- **Screen error states migrated** — updated every `AsyncValue.when` error branch
  to pass the typed error object (`error: err`) to `ErrorStateWidget` instead of
  `message: err.toString()`, across all feature screens (attendance, calendar,
  communication history, exams, fees, gallery, health, homework, library,
  notices, online exam, school visits, study center, timetable, transport).

#### Fixed
- **App no longer crashes on malformed/HTML responses.** Indexing a non-JSON
  body (`response.data['data']` on a `String`/`null`) previously threw a
  `TypeError` that bypassed all error handling; it now produces a friendly
  "unexpected response" message with a retry button.
- **Timetable** parsing made resilient to non-JSON bodies while still showing the
  empty state when no timetable is set.

#### Notes
- `features/auth/data/auth_repository.dart` was intentionally left unchanged — it
  already has robust, screen-coupled error handling whose string-based messages
  feed the login screen's snackbars. The new interceptor normalization does not
  affect its existing `on DioException` handling.
- `flutter analyze lib` passes with no new errors or warnings from these changes.
