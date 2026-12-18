import 'dart:convert';

import '../api/api_client.dart';
import '../storage/secure_storage_service.dart';
import 'branding.dart';

/// Fetches the white-label branding from the backend and caches the RAW payload
/// locally so the next cold start can theme the app before the first frame,
/// fully offline (plan §5.1 Layer B). Total — callers never see an exception.
class BrandingRepository {
  final SecureStorageService _storage = SecureStorageService();

  /// GET /branding (public). Optional [schoolId] resolves the per-school brand.
  /// On success the raw JSON is cached. Throws nothing meaningful to callers
  /// beyond the underlying Dio error — the controller swallows it.
  Future<Branding> fetchAndCache({int? schoolId}) async {
    final response = await ApiClient.instance.dio.get(
      '/branding',
      queryParameters: schoolId != null ? {'school_id': schoolId} : null,
    );

    final data = response.data;
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      // Cache the raw payload (not a re-serialized model) so we round-trip
      // exactly what the server sent.
      await _storage.saveBrandingRaw(jsonEncode(map));
      return Branding.fromJson(map);
    }
    // Unexpected shape → fallback, but don't poison the cache.
    return const Branding.fallback();
  }

  /// Read the cached branding for instant, offline bootstrap. Returns the
  /// compile-time fallback when nothing is cached or the cache is unreadable.
  Future<Branding> loadCached() async {
    try {
      final raw = await _storage.readBrandingRaw();
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          return Branding.fromJson(Map<String, dynamic>.from(decoded));
        }
      }
    } catch (_) {
      // Corrupt cache → fall through to fallback (plan E5/E6).
    }
    return const Branding.fallback();
  }
}
