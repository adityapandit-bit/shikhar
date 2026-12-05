
import 'package:flutter/material.dart';
import '../features/auth/login_screen.dart';

class ShikharApp extends StatelessWidget {
  const ShikharApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SHIKHAR',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3157D5),
        ),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}
