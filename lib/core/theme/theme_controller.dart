import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_colors.dart';

/// Owns the app's [ThemeMode] — Light, Dark or System — and persists the
/// choice with shared_preferences.
///
/// Wire-up (already done in `main.dart` and `shikhar_app.dart`):
/// 1. `await ThemeController.instance.init()` before `runApp`.
/// 2. `MaterialApp(theme, darkTheme, themeMode)` reads [mode]; the
///    `builder` calls [AppColors.sync] with the effective brightness so the
///    theme-aware statics flip in the same frame.
class ThemeController extends ChangeNotifier {
  ThemeController._();

  static final ThemeController instance = ThemeController._();

  static const String _prefsKey = 'shikhar.theme_mode';

  ThemeMode _mode = ThemeMode.system;

  ThemeMode get mode => _mode;

  /// Brightness for a given mode, resolved against the platform.
  static Brightness resolveBrightness(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return Brightness.light;
      case ThemeMode.dark:
        return Brightness.dark;
      case ThemeMode.system:
        return WidgetsBinding.instance.platformDispatcher.platformBrightness;
    }
  }

  /// Effective brightness for the current mode.
  Brightness get effectiveBrightness => resolveBrightness(_mode);

  /// Load the persisted choice. Safe to call before `runApp`.
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      _mode = _fromName(saved);
    } catch (_) {
      _mode = ThemeMode.system;
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, _nameOf(mode));
    } catch (_) {
      // Theme persistence is best-effort; the in-memory choice still applies.
    }
  }

  static String _nameOf(ThemeMode mode) => switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      };

  static ThemeMode _fromName(String? value) => switch (value) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
}

/// Segmented Light / System / Dark toggle, styled to the emerald design
/// system. Drop it into app bars and settings/profile screens.
class ThemeModeSwitcher extends StatelessWidget {
  final bool compact;

  const ThemeModeSwitcher({super.key, this.compact = true});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) {
        final controller = ThemeController.instance;
        if (compact) {
          return PopupMenuButton<ThemeMode>(
            tooltip: 'Theme',
            padding: EdgeInsets.zero,
            icon: Icon(_iconFor(controller.mode), size: 21),
            onSelected: controller.setMode,
            itemBuilder: (context) => [
              _themeMenuItem(ThemeMode.light, Icons.light_mode_outlined, 'Light'),
              _themeMenuItem(ThemeMode.system, Icons.brightness_auto_outlined, 'System'),
              _themeMenuItem(ThemeMode.dark, Icons.dark_mode_outlined, 'Dark'),
            ],
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              backgroundColor: AppColors.surface,
              selectedBackgroundColor: AppColors.primaryLight,
              selectedForegroundColor: AppColors.primary,
              foregroundColor: AppColors.textSecondary,
              side: BorderSide(color: AppColors.border),
              visualDensity: VisualDensity.compact,
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            segments: const [
              ButtonSegment<ThemeMode>(
                value: ThemeMode.light,
                icon: Icon(Icons.light_mode_outlined, size: 17),
                label: Text('Light'),
              ),
              ButtonSegment<ThemeMode>(
                value: ThemeMode.system,
                icon: Icon(Icons.brightness_auto_outlined, size: 17),
                label: Text('System'),
              ),
              ButtonSegment<ThemeMode>(
                value: ThemeMode.dark,
                icon: Icon(Icons.dark_mode_outlined, size: 17),
                label: Text('Dark'),
              ),
            ],
            selected: {controller.mode},
            onSelectionChanged: (selection) {
              if (selection.isNotEmpty) {
                controller.setMode(selection.first);
              }
            },
          ),
        );
      },
    );
  }

  static IconData _iconFor(ThemeMode mode) => switch (mode) {
        ThemeMode.light => Icons.light_mode_outlined,
        ThemeMode.dark => Icons.dark_mode_outlined,
        ThemeMode.system => Icons.brightness_auto_outlined,
      };

  PopupMenuItem<ThemeMode> _themeMenuItem(
    ThemeMode value,
    IconData icon,
    String label,
  ) {
    final selected = ThemeController.instance.mode == value;
    return PopupMenuItem<ThemeMode>(
      value: value,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Text(label),
          if (selected) ...[
            const SizedBox(width: 14),
            Icon(Icons.check_rounded, size: 18, color: AppColors.primary),
          ],
        ],
      ),
    );
  }
}
