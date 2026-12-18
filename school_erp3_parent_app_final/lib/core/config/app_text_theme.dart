import 'package:flutter/material.dart';

/// Centralized typography scale for the entire parent app.
///
/// Provides both a Material [TextTheme] (for `Theme.of(context).textTheme.*`)
/// and static constants for edge-case styles (map labels, tiny badges).
///
/// Design scale (7 semantic tokens):
/// ```
/// Token          Size   Weight       Material3 Slot
/// ─────────────  ────   ──────────   ──────────────
/// displayLarge    24    Bold         headlineMedium
/// titleLarge      20    Bold         titleLarge
/// titleMedium     16    SemiBold     titleMedium
/// titleSmall      14    SemiBold     titleSmall
/// bodyMedium      13    Normal       bodyMedium
/// bodySmall       12    Normal       bodySmall
/// labelLarge      12    w600         labelLarge
/// labelMedium     11    w500         labelMedium
/// labelSmall      10    w500         labelSmall
/// ```
abstract final class AppTextTheme {
  AppTextTheme._();

  // ---------------------------------------------------------------------------
  // Core Text Theme — wire into ThemeData.textTheme
  // ---------------------------------------------------------------------------

  static const TextTheme lightTextTheme = TextTheme(
    // Screen-level titles, big hero numbers
    headlineMedium: TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.bold,
      letterSpacing: -0.5,
      height: 1.2,
    ),

    // Section headers, popup titles, large values
    titleLarge: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.bold,
      letterSpacing: -0.3,
      height: 1.3,
    ),

    // Card titles, dialog amounts, sub-section headers
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      height: 1.3,
    ),

    // Subtitle text, card names, list item titles
    titleSmall: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 1.3,
    ),

    // Primary body text, dashboard card labels
    bodyMedium: TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.normal,
      height: 1.4,
    ),

    // Secondary info, legends, calendar day headers
    bodySmall: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.normal,
      height: 1.4,
    ),

    // Tab labels, emphasized small text
    labelLarge: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      height: 1.3,
    ),

    // Metadata lines — dates, teachers, stop times
    labelMedium: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w500,
      height: 1.3,
    ),

    // Chips, badges, status tags
    labelSmall: TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.3,
      height: 1.3,
    ),
  );

  // ---------------------------------------------------------------------------
  // Edge-case styles — for map labels, tiny badges where theme slots don't fit
  // ---------------------------------------------------------------------------

  /// 9sp — Map pin labels, notification badges, ultra-compact tags.
  static const TextStyle nano = TextStyle(
    fontSize: 9,
    fontWeight: FontWeight.bold,
    height: 1.2,
  );

  /// 8sp — Absolute minimum. "YOUR STOP" badge on map only.
  static const TextStyle pico = TextStyle(
    fontSize: 8,
    fontWeight: FontWeight.bold,
    letterSpacing: 0.5,
    height: 1.2,
  );
}
