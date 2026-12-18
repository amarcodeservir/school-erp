import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_erp_parent_app/core/branding/branding.dart';

void main() {
  group('Branding.fromJson resilience', () {
    test('parses a complete valid payload', () {
      final b = Branding.fromJson({
        'schema_version': 1,
        'branding_dynamic_enabled': true,
        'app_name': 'Heritage School',
        'logo_url': 'https://example.com/logo.png',
        'colors': {
          'primary': '#0A7E3D',
          'secondary': '#123456',
          'tertiary': '#ABCDEF',
          'onPrimary': '#FFFFFF',
        },
      });
      expect(b.dynamicEnabled, isTrue);
      expect(b.appName, 'Heritage School');
      expect(b.logoUrl, 'https://example.com/logo.png');
      expect(b.primary, const Color(0xFF0A7E3D));
      expect(b.secondary, const Color(0xFF123456));
    });

    test('missing colors map → per-field fallback (no throw)', () {
      const fb = Branding.fallback();
      final b = Branding.fromJson({'app_name': 'X'});
      expect(b.primary, fb.primary);
      expect(b.secondary, fb.secondary);
      expect(b.tertiary, fb.tertiary);
    });

    test('malformed hex → that token falls back, others survive', () {
      const fb = Branding.fallback();
      final b = Branding.fromJson({
        'branding_dynamic_enabled': true,
        'colors': {'primary': '#00FF00', 'secondary': 'NOTHEX'},
      });
      expect(b.primary, const Color(0xFF00FF00)); // valid kept
      expect(b.secondary, fb.secondary); // invalid → fallback
    });

    test('garbage types never throw', () {
      final b = Branding.fromJson({
        'schema_version': 'oops',
        'app_name': 123,
        'logo_url': 42,
        'colors': 'not-a-map',
      });
      const fb = Branding.fallback();
      expect(b.schemaVersion, fb.schemaVersion);
      expect(b.appName, fb.appName);
      expect(b.logoUrl, isNull);
      expect(b.primary, fb.primary);
    });

    test('non-https logo_url is rejected', () {
      final b = Branding.fromJson({'logo_url': 'ftp://evil/logo.png'});
      expect(b.logoUrl, isNull);
    });

    test('effective collapses to fallback when dynamic disabled', () {
      final b = Branding.fromJson({
        'branding_dynamic_enabled': false,
        'app_name': 'Custom',
        'colors': {'primary': '#00FF00'},
      });
      const fb = Branding.fallback();
      expect(b.effective.appName, fb.appName);
      expect(b.effective.primary, fb.primary);
    });

    test('hex accepted with or without leading #', () {
      final b = Branding.fromJson({
        'branding_dynamic_enabled': true,
        'colors': {'primary': 'AABBCC'},
      });
      expect(b.primary, const Color(0xFFAABBCC));
    });
  });
}
