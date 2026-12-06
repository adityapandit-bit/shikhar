import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/auth/dashboard/admin_dashboard.dart';
import '../../features/home/welcome_screen.dart';
import '../../features/students/student_dashboard.dart';
import '../config/supabase_config.dart';
import 'role_service.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  static const Color background = Color(0xFF090D0B);
  static const Color green = Color(0xFF35E879);

  bool _checking = true;
  Widget _screen = const WelcomeScreen();

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    if (SupabaseConfig.url.isEmpty ||
        SupabaseConfig.publishableKey.isEmpty) {
      _show(const WelcomeScreen());
      return;
    }

    final session = Supabase.instance.client.auth.currentSession;

    if (session == null) {
      _show(const WelcomeScreen());
      return;
    }

    final result = await RoleService.fetchRole();

    if (!mounted) return;

    if (result.isAdmin) {
      _show(const AdminDashboard());
      return;
    }

    if (result.isStudent) {
      _show(const StudentDashboard());
      return;
    }

    await Supabase.instance.client.auth.signOut();
    _show(const WelcomeScreen());
  }

  void _show(Widget screen) {
    if (!mounted) return;
    setState(() {
      _screen = screen;
      _checking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        backgroundColor: background,
        body: Center(
          child: CircularProgressIndicator(color: green),
        ),
      );
    }

    return _screen;
  }
}
