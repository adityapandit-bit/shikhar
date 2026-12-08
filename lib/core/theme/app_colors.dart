import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Canonical **Minimal Emerald Hybrid** palettes.
///
/// Light theme
/// - Background #F6F9F7 · Surface #FFFFFF · Secondary Surface #EDF4EF
/// - Primary #087F5B · Primary Light #D9F3E5
/// - Text #17251D / #64756A · Border #E1EAE3
///
/// Dark theme
/// - Background #08110D · Surface #101C15 · Secondary Surface #17251C
/// - Primary #35D99A · Primary Light #183D2C
/// - Text #F1F7F3 / #A1B2A6 · Border #26382D
class ShikharPalette {
  ShikharPalette._();

  // ---- LIGHT ----
  static const Color lightBackground = Color(0xFFF6F9F7);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceMuted = Color(0xFFEDF4EF);
  static const Color lightPrimary = Color(0xFF087F5B);
  static const Color lightPrimaryDeep = Color(0xFF056647);
  static const Color lightPrimaryLight = Color(0xFFD9F3E5);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightTextPrimary = Color(0xFF17251D);
  static const Color lightTextSecondary = Color(0xFF64756A);
  static const Color lightTextMuted = Color(0xFF93A89B);
  static const Color lightBorder = Color(0xFFE1EAE3);
  static const Color lightSuccess = Color(0xFF1F9D66);
  static const Color lightWarning = Color(0xFFC47A08);
  static const Color lightDanger = Color(0xFFD64545);

  // ---- DARK ----
  static const Color darkBackground = Color(0xFF08110D);
  static const Color darkSurface = Color(0xFF101C15);
  static const Color darkSurfaceMuted = Color(0xFF17251C);
  static const Color darkPrimary = Color(0xFF35D99A);
  static const Color darkPrimaryDeep = Color(0xFF27B97C);
  static const Color darkPrimaryLight = Color(0xFF183D2C);
  static const Color darkOnPrimary = Color(0xFF052116);
  static const Color darkTextPrimary = Color(0xFFF1F7F3);
  static const Color darkTextSecondary = Color(0xFFA1B2A6);
  static const Color darkTextMuted = Color(0xFF7E9083);
  static const Color darkBorder = Color(0xFF26382D);
  static const Color darkSuccess = Color(0xFF4ADE9E);
  static const Color darkWarning = Color(0xFFF2B950);
  static const Color darkDanger = Color(0xFFFF8A80);
}

/// Theme-aware color facade.
///
/// Kept as static members so the 400+ existing `AppColors.*` references in
/// SHIKHAR resolve without touching call sites. Values flip automatically
/// between light and dark via [sync], which the root app calls from the
/// `MaterialApp.builder` (after ThemeController picks the active brightness).
class AppColors {
  AppColors._();

  static Brightness _brightness = Brightness.light;

  /// Called by the root widget on every build cycle before children build.
  static void sync(Brightness brightness) {
    _brightness = brightness;
  }

  static bool get isDark => _brightness == Brightness.dark;

  static T _pick<T>(T light, T dark) => isDark ? dark : light;

  // Brand
  static Color get primary =>
      _pick(ShikharPalette.lightPrimary, ShikharPalette.darkPrimary);
  static Color get primaryDeep =>
      _pick(ShikharPalette.lightPrimaryDeep, ShikharPalette.darkPrimaryDeep);
  static Color get primaryLight =>
      _pick(ShikharPalette.lightPrimaryLight, ShikharPalette.darkPrimaryLight);
  static Color get onPrimary =>
      _pick(ShikharPalette.lightOnPrimary, ShikharPalette.darkOnPrimary);

  /// Legacy accent — resolves to [primary]. New code should use [primary].
  static Color get violet => primary;

  // Surfaces
  static Color get background =>
      _pick(ShikharPalette.lightBackground, ShikharPalette.darkBackground);
  static Color get surface =>
      _pick(ShikharPalette.lightSurface, ShikharPalette.darkSurface);
  static Color get surfaceMuted =>
      _pick(ShikharPalette.lightSurfaceMuted, ShikharPalette.darkSurfaceMuted);

  // Typography
  static Color get textPrimary =>
      _pick(ShikharPalette.lightTextPrimary, ShikharPalette.darkTextPrimary);
  static Color get textSecondary =>
      _pick(ShikharPalette.lightTextSecondary, ShikharPalette.darkTextSecondary);
  static Color get textMuted =>
      _pick(ShikharPalette.lightTextMuted, ShikharPalette.darkTextMuted);

  // Semantic & dividers
  static Color get border => _pick(ShikharPalette.lightBorder, ShikharPalette.darkBorder);
  static Color get danger => _pick(ShikharPalette.lightDanger, ShikharPalette.darkDanger);
  static Color get success => _pick(ShikharPalette.lightSuccess, ShikharPalette.darkSuccess);
  static Color get warning => _pick(ShikharPalette.lightWarning, ShikharPalette.darkWarning);
}

/// Subtle emerald gradients. Screens should prefer flat surfaces; gradients
/// are reserved for hero moments (brand mark, primary CTA backdrop).
class AppGradients {
  AppGradients._();

  static LinearGradient get primary => const LinearGradient(
        colors: [Color(0xFF087F5B), Color(0xFF0EA968)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static LinearGradient get darkPrimary => const LinearGradient(
        colors: [Color(0xFF35D99A), Color(0xFF22B574)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static LinearGradient get primaryActive =>
      AppColors.isDark ? darkPrimary : primary;

  static LinearGradient get subtleTint => LinearGradient(
        colors: [
          AppColors.surfaceMuted,
          AppColors.background,
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );
}

/// Typography helpers. `heading` defaults to the theme-aware text color.
class AppFonts {
  AppFonts._();

  static TextStyle heading({
    double size = 18,
    FontWeight weight = FontWeight.w700,
    Color? color,
    double? height,
    double letterSpacing = -0.25,
  }) {
    return GoogleFonts.sora(
      fontSize: size,
      fontWeight: weight,
      color: color ?? AppColors.textPrimary,
      height: height,
      letterSpacing: letterSpacing,
    );
  }
}
