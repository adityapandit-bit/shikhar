import 'package:flutter/material.dart';

import '../core/auth/auth_gate.dart';
import '../core/theme/app_theme.dart';

class ShikharApp extends StatelessWidget {
  final String? startupError;

  const ShikharApp({super.key, this.startupError});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SHIKHAR',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      home: AuthGate(startupError: startupError),
    );
  }
}
