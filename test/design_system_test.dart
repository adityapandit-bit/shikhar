import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shikhar/core/theme/app_colors.dart';
import 'package:shikhar/core/theme/theme_controller.dart';

void main() {
  tearDown(() {
    // Restore a neutral default for other tests in the same process.
    AppColors.sync(Brightness.light);
  });

  group('ShikharPalette (Minimal Emerald Hybrid brief values)', () {
    test('light scheme matches the signed-off hex values', () {
      expect(ShikharPalette.lightBackground, const Color(0xFFF6F9F7));
      expect(ShikharPalette.lightSurface, const Color(0xFFFFFFFF));
      expect(ShikharPalette.lightSurfaceMuted, const Color(0xFFEDF4EF));
      expect(ShikharPalette.lightPrimary, const Color(0xFF087F5B));
      expect(ShikharPalette.lightPrimaryLight, const Color(0xFFD9F3E5));
      expect(ShikharPalette.lightTextPrimary, const Color(0xFF17251D));
      expect(ShikharPalette.lightTextSecondary, const Color(0xFF64756A));
      expect(ShikharPalette.lightBorder, const Color(0xFFE1EAE3));
    });

    test('dark scheme matches the signed-off hex values', () {
      expect(ShikharPalette.darkBackground, const Color(0xFF08110D));
      expect(ShikharPalette.darkSurface, const Color(0xFF101C15));
      expect(ShikharPalette.darkSurfaceMuted, const Color(0xFF17251C));
      expect(ShikharPalette.darkPrimary, const Color(0xFF35D99A));
      expect(ShikharPalette.darkPrimaryLight, const Color(0xFF183D2C));
      expect(ShikharPalette.darkTextPrimary, const Color(0xFFF1F7F3));
      expect(ShikharPalette.darkTextSecondary, const Color(0xFFA1B2A6));
      expect(ShikharPalette.darkBorder, const Color(0xFF26382D));
    });
  });

  group('AppColors.sync', () {
    test('flips the facade between light and dark', () {
      AppColors.sync(Brightness.light);
      expect(AppColors.primary, const Color(0xFF087F5B));
      expect(AppColors.background, const Color(0xFFF6F9F7));
      expect(AppColors.textPrimary, const Color(0xFF17251D));
      expect(AppColors.isDark, isFalse);

      AppColors.sync(Brightness.dark);
      expect(AppColors.primary, const Color(0xFF35D99A));
      expect(AppColors.background, const Color(0xFF08110D));
      expect(AppColors.textPrimary, const Color(0xFFF1F7F3));
      expect(AppColors.isDark, isTrue);
    });

    test('legacy violet alias always resolves to the primary', () {
      AppColors.sync(Brightness.light);
      expect(AppColors.violet, AppColors.primary);
      AppColors.sync(Brightness.dark);
      expect(AppColors.violet, AppColors.primary);
    });
  });

  group('ThemeController.resolveBrightness', () {
    test('explicit modes resolve deterministically', () {
      expect(
        ThemeController.resolveBrightness(ThemeMode.light),
        Brightness.light,
      );
      expect(
        ThemeController.resolveBrightness(ThemeMode.dark),
        Brightness.dark,
      );
    });
  });
}
