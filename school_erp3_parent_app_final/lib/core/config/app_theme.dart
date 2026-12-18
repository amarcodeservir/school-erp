// lib/core/config/app_theme.dart
//
// Centralized theme for the parent app.
//
// The brand-critical tokens (primary/secondary/tertiary + their shades and the
// app-bar text color) are RUNTIME-mutable: they are assigned once at bootstrap
// (and on any branding change) by [AppColors.applyBranding], driven by the
// white-label [Branding] payload. Everything else (status colors, surfaces,
// per-module icon tints) stays compile-time `const`. See the backend
// docs/dynamic-branding-plan.md (§5.3) for the design and rationale.

import 'package:flutter/material.dart';
import '../branding/branding.dart';
import 'app_text_theme.dart';

// =============================================================================
// Semantic Color Tokens
// =============================================================================

/// All brand & semantic colors live here. Import this class anywhere you need
/// a raw color that isn't covered by [Theme.of(context).colorScheme].
///
/// NOTE: the brand tokens below are intentionally NOT `const` — they are set by
/// [applyBranding]. Do not use them inside `const` expressions.
abstract final class AppColors {
  AppColors._();

  // ── Brand Palette (RUNTIME-mutable — set by applyBranding) ──────────────────
  /// Dark navy — primary brand color for headers, AppBar, hero sections
  static Color primary = const Color(0xFF1A365D);

  /// Slightly lighter navy for gradients and hover states
  static Color primaryLight = const Color(0xFF2A4A7F);

  /// Even darker navy for pressed states
  static Color primaryDark = const Color(0xFF0F2341);

  /// Deep crimson — secondary accent for badges, alerts, important CTAs
  static Color secondary = const Color(0xFF9B2C2C);

  /// Heritage gold — highlights, premium accents, star ratings, icons
  static Color tertiary = const Color(0xFFD4AF37);

  /// Lighter crimson variant (not brand-configurable)
  static const Color secondaryLight = Color(0xFFBC4444);

  /// Muted gold for backgrounds and light accents (not brand-configurable)
  static const Color tertiaryLight = Color(0xFFF5ECD0);

  // ── Surfaces ───────────────────────────────────────────────────────────────
  /// Off-white background for the entire app
  static const Color background = Color(0xFFF8FAFC);

  /// Pure white for cards and elevated surfaces
  static const Color surface = Color(0xFFFFFFFF);

  /// Slightly tinted surface for secondary cards
  static const Color surfaceVariant = Color(0xFFF1F5F9);

  /// Card border / divider color
  static const Color border = Color(0xFFE2E8F0);

  // ── Text ───────────────────────────────────────────────────────────────────
  /// Primary text on light backgrounds
  static const Color textPrimary = Color(0xFF1E293B);

  /// Secondary / muted text
  static const Color textSecondary = Color(0xFF64748B);

  /// Hint / placeholder text
  static const Color textHint = Color(0xFF94A3B8);

  /// Text on dark / primary backgrounds (RUNTIME-mutable — luminance-safe via brand)
  static Color textOnPrimary = const Color(0xFFFFFFFF);

  /// Text on secondary backgrounds
  static const Color textOnSecondary = Color(0xFFFFFFFF);

  // ── Status ─────────────────────────────────────────────────────────────────
  /// Success states — attendance present, payment complete
  static const Color success = Color(0xFF16A34A);

  /// Warning states — pending fees, upcoming deadlines
  static const Color warning = Color(0xFFF59E0B);

  /// Error / danger — absent, overdue, failed
  static const Color error = Color(0xFFDC2626);

  /// Informational — neutral alerts, tips
  static const Color info = Color(0xFF3B82F6);

  // ── Quick Action Grid Icon Backgrounds ─────────────────────────────────────
  /// Soft tinted circles behind quick-action icons
  static const Color iconBgAttendance = Color(0xFFDCFCE7);
  static const Color iconBgHomework = Color(0xFFF3E8FF);
  static const Color iconBgExams = Color(0xFFDBEAFE);
  static const Color iconBgTimetable = Color(0xFFFEF3C7);
  static const Color iconBgFees = Color(0xFFFEE2E2);
  static const Color iconBgNotices = Color(0xFFFCE7F3);
  static const Color iconBgTransport = Color(0xFFE0E7FF);
  static const Color iconBgStudyCenter = Color(0xFFCCFBF1);
  static const Color iconBgOnlineExam = Color(0xFFFFEDD5);
  static const Color iconBgLibrary = Color(0xFFE0F2FE);
  static const Color iconBgCalendar = Color(0xFFF1F5F9);
  static const Color iconBgGallery = Color(0xFFFDF2F8);
  static const Color iconBgHealth = Color(0xFFECFDF5);
  static const Color iconBgVisits = Color(0xFFF5F3FF);
  static const Color iconBgComms = Color(0xFFFFF7ED);
  static const Color iconBgSmsHistory = Color(0xFFDBEAFE);    // Soft blue (Android Messages)
  static const Color iconBgWhatsappHistory = Color(0xFFDCFCE7); // Soft green (WhatsApp)
  static const Color iconBgEmailHistory = Color(0xFFFEE2E2);   // Soft red (Gmail)
  static const Color iconBgProfile = Color(0xFFF0F9FF);
  static const Color iconBgPtm = Color(0xFFEDE9FE);
  static const Color iconBgOsm = Color(0xFFFFE4E6);
  static const Color iconBgLessonPlan = Color(0xFFDCFCE7);
  static const Color iconBgClasswork = Color(0xFFE0E7FF);

  // ── Icon Foreground Colors (matching tints) ────────────────────────────────
  static const Color iconFgAttendance = Color(0xFF16A34A);
  static const Color iconFgHomework = Color(0xFF9333EA);
  static const Color iconFgExams = Color(0xFF2563EB);
  static const Color iconFgTimetable = Color(0xFFD97706);
  static const Color iconFgFees = Color(0xFFDC2626);
  static const Color iconFgNotices = Color(0xFFEC4899);
  static const Color iconFgTransport = Color(0xFF4F46E5);
  static const Color iconFgStudyCenter = Color(0xFF0D9488);
  static const Color iconFgOnlineExam = Color(0xFFF97316);
  static const Color iconFgLibrary = Color(0xFF0284C7);
  static const Color iconFgCalendar = Color(0xFF475569);
  static const Color iconFgGallery = Color(0xFFDB2777);
  static const Color iconFgHealth = Color(0xFF059669);
  static const Color iconFgVisits = Color(0xFF7C3AED);
  static const Color iconFgComms = Color(0xFFEA580C);
  static const Color iconFgSmsHistory = Color(0xFF1A73E8);    // Android Messages Blue
  static const Color iconFgWhatsappHistory = Color(0xFF075E54); // WhatsApp Green
  static const Color iconFgEmailHistory = Color(0xFFEA4335);   // Gmail Red
  static const Color iconFgProfile = Color(0xFF0369A1);
  static const Color iconFgPtm = Color(0xFF6D28D9);
  static const Color iconFgOsm = Color(0xFFE11D48);
  static const Color iconFgLessonPlan = Color(0xFF15803D);
  static const Color iconFgClasswork = Color(0xFF4338CA);

  // ── Carousel / Banner (RUNTIME-mutable — follow the primary brand) ──────────
  /// Gradient start for the carousel banner card
  static Color bannerGradientStart = const Color(0xFF1A365D);

  /// Gradient end for the carousel banner card
  static Color bannerGradientEnd = const Color(0xFF2A4A7F);

  /// Live indicator dot
  static const Color liveIndicator = Color(0xFFEF4444);

  /// Apply a resolved [Branding] to the runtime-mutable brand tokens. Called at
  /// bootstrap and on every branding change (via [AppTheme.build]).
  static void applyBranding(Branding b) {
    primary = b.primary;
    primaryLight = b.primaryLight;
    primaryDark = b.primaryDark;
    secondary = b.secondary;
    tertiary = b.tertiary;
    textOnPrimary = b.onPrimary;
    bannerGradientStart = b.primary;
    bannerGradientEnd = b.primaryLight;
  }
}

// =============================================================================
// App Theme Builder
// =============================================================================

abstract final class AppTheme {
  AppTheme._();

  /// Build the app theme from a resolved [Branding]. Applies the brand to
  /// [AppColors] first so direct `AppColors.x` reads across the app stay in sync.
  static ThemeData build(Branding branding) {
    AppColors.applyBranding(branding);
    return _theme();
  }

  /// Convenience: the theme for the compile-time fallback brand.
  static ThemeData get lightTheme => build(const Branding.fallback());

  static ThemeData _theme() {
    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: AppColors.textOnPrimary,
      primaryContainer: AppColors.primaryLight,
      onPrimaryContainer: AppColors.textOnPrimary,
      secondary: AppColors.secondary,
      onSecondary: AppColors.textOnSecondary,
      secondaryContainer: AppColors.secondaryLight,
      onSecondaryContainer: AppColors.textOnSecondary,
      tertiary: AppColors.tertiary,
      onTertiary: AppColors.textPrimary,
      tertiaryContainer: AppColors.tertiaryLight,
      onTertiaryContainer: AppColors.textPrimary,
      error: AppColors.error,
      onError: AppColors.textOnPrimary,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      surfaceContainerHighest: AppColors.surfaceVariant,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.border,
      outlineVariant: AppColors.border,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: AppTextTheme.lightTextTheme.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),

      // ── AppBar ────────────────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.textOnPrimary,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(color: AppColors.textOnPrimary),
      ),

      // ── Card ──────────────────────────────────────────────────────────────
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border, width: 0.5),
        ),
        margin: EdgeInsets.zero,
      ),

      // ── Elevated Button ───────────────────────────────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textOnPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),

      // ── Outlined Button ───────────────────────────────────────────────────
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),

      // ── Text Button ───────────────────────────────────────────────────────
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // ── Input Decoration ──────────────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
        labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
      ),

      // ── Bottom Navigation ─────────────────────────────────────────────────
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textHint,
        elevation: 8,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontSize: 11),
      ),

      // ── Drawer ────────────────────────────────────────────────────────────
      drawerTheme: const DrawerThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
      ),

      // ── Divider ───────────────────────────────────────────────────────────
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 0.5,
        space: 0,
      ),

      // ── Chip ──────────────────────────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceVariant,
        selectedColor: AppColors.primary,
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.border, width: 0.5),
        ),
      ),

      // ── Floating Action Button ────────────────────────────────────────────
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.tertiary,
        foregroundColor: AppColors.primaryDark,
        elevation: 4,
        shape: const CircleBorder(),
      ),

      // ── Snackbar ──────────────────────────────────────────────────────────
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: AppColors.primaryDark,
        contentTextStyle: TextStyle(color: AppColors.textOnPrimary, fontSize: 14),
      ),

      // ── Dialog ────────────────────────────────────────────────────────────
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),

      // ── Tab Bar ───────────────────────────────────────────────────────────
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.textOnPrimary,
        unselectedLabelColor: const Color(0xAAFFFFFF),
        indicatorColor: AppColors.tertiary,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontSize: 13),
      ),

      // ── Switch ────────────────────────────────────────────────────────────
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.primary;
          return AppColors.textHint;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.primaryLight.withAlpha(100);
          return AppColors.border;
        }),
      ),

      // ── Progress Indicator ────────────────────────────────────────────────
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.border,
      ),
    );
  }
}
