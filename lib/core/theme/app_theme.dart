import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../widgets/peaceful_background.dart';
import 'app_colors.dart';

export 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static const SystemUiOverlayStyle lightOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: ShikharPalette.lightBackground,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  static const SystemUiOverlayStyle darkOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: ShikharPalette.darkBackground,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  static SystemUiOverlayStyle overlayStyleFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkOverlay : lightOverlay;

  /// @deprecated Use [overlayStyleFor] with the active brightness.
  static const SystemUiOverlayStyle overlayStyle = lightOverlay;

  static ThemeData get light =>
      _build(brightness: Brightness.light, palette: _light);

  static ThemeData get dark =>
      _build(brightness: Brightness.dark, palette: _dark);

  static final _light = _ThemePalette(
    scheme: const ColorScheme.light(
      primary: ShikharPalette.lightPrimary,
      onPrimary: ShikharPalette.lightOnPrimary,
      secondary: ShikharPalette.lightPrimaryDeep,
      onSecondary: Colors.white,
      surface: ShikharPalette.lightSurface,
      onSurface: ShikharPalette.lightTextPrimary,
      error: ShikharPalette.lightDanger,
      onError: Colors.white,
    ),
    background: ShikharPalette.lightBackground,
    surface: ShikharPalette.lightSurface,
    surfaceMuted: ShikharPalette.lightSurfaceMuted,
    textPrimary: ShikharPalette.lightTextPrimary,
    textSecondary: ShikharPalette.lightTextSecondary,
    textMuted: ShikharPalette.lightTextMuted,
    border: ShikharPalette.lightBorder,
    primary: ShikharPalette.lightPrimary,
    primaryLight: ShikharPalette.lightPrimaryLight,
    outline: ShikharPalette.lightPrimary,
    focusedRing: ShikharPalette.lightPrimary,
    inverseSurface: ShikharPalette.lightTextPrimary,
    onInverseSurface: ShikharPalette.lightBackground,
    overlay: lightOverlay,
  );

  static final _dark = _ThemePalette(
    scheme: const ColorScheme.dark(
      primary: ShikharPalette.darkPrimary,
      onPrimary: ShikharPalette.darkOnPrimary,
      secondary: ShikharPalette.darkPrimaryDeep,
      onSecondary: ShikharPalette.darkOnPrimary,
      surface: ShikharPalette.darkSurface,
      onSurface: ShikharPalette.darkTextPrimary,
      error: ShikharPalette.darkDanger,
      onError: Color(0xFF330000),
    ),
    background: ShikharPalette.darkBackground,
    surface: ShikharPalette.darkSurface,
    surfaceMuted: ShikharPalette.darkSurfaceMuted,
    textPrimary: ShikharPalette.darkTextPrimary,
    textSecondary: ShikharPalette.darkTextSecondary,
    textMuted: ShikharPalette.darkTextMuted,
    border: ShikharPalette.darkBorder,
    primary: ShikharPalette.darkPrimary,
    primaryLight: ShikharPalette.darkPrimaryLight,
    outline: ShikharPalette.darkPrimary,
    focusedRing: ShikharPalette.darkPrimary,
    inverseSurface: ShikharPalette.darkSurfaceMuted,
    onInverseSurface: ShikharPalette.darkTextPrimary,
    overlay: darkOverlay,
  );

  static ThemeData _build({
    required Brightness brightness,
    required _ThemePalette palette,
  }) {
    final isDark = brightness == Brightness.dark;

    final textTheme = GoogleFonts.interTextTheme(
      isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
    ).apply(
      bodyColor: palette.textPrimary,
      displayColor: palette.textPrimary,
    );

    OutlineInputBorder inputBorder(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: palette.scheme,
      scaffoldBackgroundColor: palette.background,
      textTheme: textTheme,
      canvasColor: palette.background,
      dividerColor: palette.border,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: palette.overlay,
        titleTextStyle: AppFonts.heading(size: 16, letterSpacing: 0.35),
        iconTheme: IconThemeData(color: palette.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: palette.border),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: palette.scheme.onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14.5,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.textPrimary,
          backgroundColor: palette.surface,
          side: BorderSide(color: palette.border),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: inputBorder(palette.border),
        enabledBorder: inputBorder(palette.border),
        focusedBorder: inputBorder(palette.focusedRing, 1.4),
        errorBorder: inputBorder(palette.scheme.error),
        focusedErrorBorder: inputBorder(palette.scheme.error, 1.5),
        labelStyle: TextStyle(color: palette.textSecondary),
        hintStyle: TextStyle(color: palette.textMuted),
        prefixIconColor: palette.primary,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.inverseSurface,
        contentTextStyle: TextStyle(
          color: palette.onInverseSurface,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        titleTextStyle: AppFonts.heading(size: 18),
        contentTextStyle: TextStyle(
          color: palette.textSecondary,
          fontSize: 14,
          height: 1.5,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.surface,
        selectedColor: palette.primary.withValues(alpha: isDark ? 0.28 : 0.14),
        side: BorderSide(color: palette.border),
        labelStyle: TextStyle(
          color: palette.textSecondary,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(99),
        ),
      ),
      listTileTheme: ListTileThemeData(
        textColor: palette.textPrimary,
        iconColor: palette.primary,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? palette.primary
              : palette.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? palette.primary.withValues(alpha: 0.25)
              : palette.border;
        }),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.primary,
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: 1,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: palette.primary,
        foregroundColor: palette.scheme.onPrimary,
        elevation: 1,
      ),
    );
  }
}

class _ThemePalette {
  const _ThemePalette({
    required this.scheme,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.border,
    required this.primary,
    required this.primaryLight,
    required this.outline,
    required this.focusedRing,
    required this.inverseSurface,
    required this.onInverseSurface,
    required this.overlay,
  });

  final ColorScheme scheme;
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color border;
  final Color primary;
  final Color primaryLight;
  final Color outline;
  final Color focusedRing;
  final Color inverseSurface;
  final Color onInverseSurface;
  final SystemUiOverlayStyle overlay;
}

class AppBackground extends StatelessWidget {
  final Widget child;
  final Color? tintColor;
  final bool quiet;

  const AppBackground({
    super.key,
    required this.child,
    this.tintColor,
    this.quiet = false,
  });

  @override
  Widget build(BuildContext context) {
    return PeacefulBackground(
      tintColor: tintColor,
      quiet: quiet,
      child: child,
    );
  }
}

/// Elevated surface card with a crisp hairline border. Minimal hybrid:
/// depth comes from borders and spacing, not from tinted shadows.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool glow;
  final Color? color;
  final double radius;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.glow = false,
    this.color,
    this.radius = 18,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    final background = color ?? AppColors.surface;
    final border = Border.all(
      color: glow ? AppColors.primary.withValues(alpha: 0.45) : AppColors.border,
      width: glow ? 1.2 : 1,
    );

    if (onTap == null) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          color: background,
          borderRadius: borderRadius,
          border: border,
        ),
        child: child,
      );
    }

    return Material(
      color: background,
      borderRadius: borderRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        splashColor: AppColors.primary.withValues(alpha: 0.08),
        highlightColor: AppColors.primary.withValues(alpha: 0.04),
        child: Ink(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: border,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Flat emerald CTA. (Kept under the legacy name so existing screens migrate
/// for free; gradients were intentionally removed from the design language.)
class GradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isLoading;
  final VoidCallback? onPressed;

  const GradientButton({
    super.key,
    required this.label,
    this.icon,
    this.isLoading = false,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || isLoading;

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: disabled ? AppColors.border : AppColors.primary,
          foregroundColor: disabled ? AppColors.textMuted : AppColors.onPrimary,
          disabledBackgroundColor: AppColors.border,
          disabledForegroundColor: AppColors.textMuted,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: isLoading
            ? SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: AppColors.onPrimary,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20, color: disabled ? AppColors.textMuted : AppColors.onPrimary),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      color: disabled ? AppColors.textMuted : AppColors.onPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Small uppercase emerald eyebrow label used above dashboard & form sections.
class SectionLabel extends StatelessWidget {
  final String text;
  final EdgeInsetsGeometry padding;

  const SectionLabel(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.only(bottom: 11),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w800,
          fontSize: 11.5,
          letterSpacing: 1.4,
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color? accent;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final color = accent ?? AppColors.primary;

    return GlassCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: AppFonts.heading(size: 25, weight: FontWeight.w700),
              ),
            ),
          ),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
