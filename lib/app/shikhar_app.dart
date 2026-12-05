
import 'package:flutter/material.dart';

import '../features/home/welcome_screen.dart';

class ShikharApp extends StatelessWidget {
  const ShikharApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SHIKHAR',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const WelcomeScreen(),
    );
  }
}
