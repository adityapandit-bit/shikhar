import 'package:flutter/material.dart';

import '../core/auth/auth_gate.dart';
import '../core/state/app_settings.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/study_theme.dart';

class ShikharApp extends StatelessWidget {
  const ShikharApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppSettings.instance,
      builder: (context, _) {
        final settings = AppSettings.instance;

        return StudyTheme(
          palette: settings.palette,
          child: MaterialApp(
            title: 'SHIKHAR',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            home: const AuthGate(),
          ),
        );
      },
    );
  }
}
