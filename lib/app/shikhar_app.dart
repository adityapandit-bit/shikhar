import 'package:flutter/material.dart';

import '../core/auth/auth_gate.dart';
import '../core/theme/app_theme.dart';

class ShikharApp extends StatelessWidget {
  const ShikharApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SHIKHAR',
      debugShowCheckedModeBanner: false,
     theme: AppTheme.light, 
      home: const AuthGate(),
    );
  }
}
