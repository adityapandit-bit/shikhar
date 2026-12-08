import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/auth/auth_gate.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';

class ShikharApp extends StatelessWidget {
  final String? startupError;

  const ShikharApp({super.key, this.startupError});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) {
        final mode = ThemeController.instance.mode;
        final brightness = ThemeController.resolveBrightness(mode);
        // Flip the theme-aware statics before the tree builds this frame.
        AppColors.sync(brightness);
        SystemChrome.setSystemUIOverlayStyle(
          AppTheme.overlayStyleFor(brightness),
        );

        return MaterialApp(
          title: 'SHIKHAR',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          home: AuthGate(startupError: startupError),
        );
      },
    );
  }
}
