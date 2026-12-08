import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/admin/admin_dashboard.dart';
import '../../features/home/welcome_screen.dart';
import '../../features/students/student_dashboard.dart';
import '../config/supabase_config.dart';
import '../theme/app_theme.dart';
import '../updates/update_prompt.dart';
import '../widgets/app_widgets.dart';
import 'role_service.dart';

class AuthGate extends StatefulWidget {
  final String? startupError;

  const AuthGate({super.key, this.startupError});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _checking = true;
  String? _retryError;
  Widget _screen = const WelcomeScreen();

  @override
  void initState() {
    super.initState();
    _resolve();
    _scheduleUpdateCheck();
  }

  /// Non-blocking cloud update check (GitHub Releases). Runs once per launch,
  /// silently does nothing when the app is up to date or offline.
  void _scheduleUpdateCheck() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        maybeShowUpdatePrompt(context);
      }
    });
  }

  Future<void> _resolve() async {
    if (widget.startupError != null) {
      _show(WelcomeScreen(notice: widget.startupError));
      return;
    }

    if (!SupabaseConfig.isConfigured) {
      _show(const WelcomeScreen());
      return;
    }

    if (mounted && (!_checking || _retryError != null)) {
      setState(() {
        _checking = true;
        _retryError = null;
      });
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

    if (result.isRetryable) {
      setState(() {
        _checking = false;
        _retryError = result.error ?? 'Could not verify your session.';
      });
      return;
    }

    await Supabase.instance.client.auth.signOut();
    _show(WelcomeScreen(notice: result.error));
  }

  Future<void> _signOut() async {
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {
      // Ignore sign-out errors and return cleanly to the welcome screen.
    }
    _show(const WelcomeScreen());
  }

  void _show(Widget screen) {
    if (!mounted) return;
    setState(() {
      _screen = screen;
      _retryError = null;
      _checking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return Scaffold(
        body: AppBackground(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppBrandMark(size: 72, radius: 22, glow: true),
                const SizedBox(height: 20),
                Text(
                  'SHIKHAR',
                  style: AppFonts.heading(
                    size: 24,
                    weight: FontWeight.w800,
                    letterSpacing: 2.8,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'LEARN  •  GROW  •  ACHIEVE',
                  style: TextStyle(
                    color: AppColors.violet,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.8,
                  ),
                ),
                const SizedBox(height: 28),
                const SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_retryError != null) {
      return Scaffold(
        body: AppBackground(
          child: SafeArea(
            child: ErrorStateView(
              title: 'Connection issue',
              message: _retryError!,
              onRetry: _resolve,
              secondaryLabel: 'Sign out',
              onSecondary: _signOut,
            ),
          ),
        ),
      );
    }

    return _screen;
  }
}
