import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/auth/auth_gate.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';

class ShikharApp extends StatefulWidget {
  final String? startupError;

  const ShikharApp({super.key, this.startupError});

  @override
  State<ShikharApp> createState() => _ShikharAppState();
}

class _ShikharAppState extends State<ShikharApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Follow OS-level brightness changes when the user keeps "System".
  @override
  void didChangePlatformBrightness() {
    // Rebuild so MaterialApp picks the new platform brightness and the
    // AppColors statics are synced before children build this frame.
    if (mounted) setState(() {});
  }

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
          home: AuthGate(startupError: widget.startupError),
        );
      },
    );
  }
}
