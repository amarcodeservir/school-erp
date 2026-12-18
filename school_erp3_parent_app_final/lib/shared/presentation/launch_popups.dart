/// Serializes launch-time popups (birthday wish, News Alert, …) so they never
/// stack on top of each other. Each enqueued popup only runs after the previous
/// one has been dismissed.
///
/// Usage:
///   LaunchPopups.enqueue(() => showDialog(context: ..., builder: ...));
/// `showDialog` returns a Future that completes when the dialog closes, so the
/// queue naturally waits for one dialog to be dismissed before showing the next.
class LaunchPopups {
  LaunchPopups._();

  static Future<void> _chain = Future<void>.value();

  static void enqueue(Future<void> Function() show) {
    _chain = _chain.then((_) => show()).catchError((_) {});
  }
}
