import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'branding.dart';
import 'branding_repository.dart';

/// Current branding for the app. Seeded synchronously at bootstrap (from the
/// local cache or the compile-time fallback) so the very first frame is themed,
/// then refreshed from the network in the background. Every screen reads its
/// theme via `Theme.of(context)`; this notifier drives `MaterialApp.theme`.
final brandingProvider =
    NotifierProvider<BrandingNotifier, Branding>(BrandingNotifier.new);

class BrandingNotifier extends Notifier<Branding> {
  /// Set in `main()` BEFORE `runApp` so the initial state is the cached brand.
  static Branding seed = const Branding.fallback();

  final BrandingRepository _repo = BrandingRepository();

  @override
  Branding build() => seed;

  /// Background refresh. On any failure the current state is kept (plan E7) —
  /// branding is cosmetic and must never disrupt the app.
  Future<void> refresh({int? schoolId}) async {
    try {
      final fetched = await _repo.fetchAndCache(schoolId: schoolId);
      state = fetched.effective;
    } catch (_) {
      // keep current state
    }
  }

  /// Apply a branding object obtained elsewhere (e.g. embedded in the login
  /// response, which already carries the resolved per-school brand).
  void apply(Branding branding) => state = branding.effective;
}
