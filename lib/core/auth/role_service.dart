import 'package:supabase_flutter/supabase_flutter.dart';

enum RoleErrorType {
  noSession,
  profileNotFound,
  inactive,
  unsupportedRole,
  network,
}

class RoleResult {
  final String? role;
  final String? error;
  final RoleErrorType? errorType;

  const RoleResult({
    this.role,
    this.error,
    this.errorType,
  });

  bool get isAdmin => role == 'admin';
  bool get isStudent => role == 'student';
  bool get hasValidRole => isAdmin || isStudent;

  /// True for transient connection or database failures where keeping the
  /// session and allowing retry is safer than signing the user out.
  bool get isRetryable => errorType == RoleErrorType.network;
}

class RoleService {
  RoleService._();

  static Future<RoleResult> fetchRole() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;

    if (user == null) {
      return const RoleResult(
        error: 'No active session. Please sign in again.',
        errorType: RoleErrorType.noSession,
      );
    }

    try {
      final data = await client
          .from('profiles')
          .select('role, is_active')
          .eq('id', user.id)
          .maybeSingle();

      if (data == null) {
        return const RoleResult(
          error:
              'Your account profile could not be found. Please contact your administrator.',
          errorType: RoleErrorType.profileNotFound,
        );
      }

      if (data['is_active'] != true) {
        return const RoleResult(
          error:
              'Your account is currently inactive. Please contact your administrator.',
          errorType: RoleErrorType.inactive,
        );
      }

      final role = data['role']?.toString().trim().toLowerCase();

      if (role != 'admin' && role != 'student') {
        return const RoleResult(
          error:
              'Your account role is not enabled for this app. Contact your administrator.',
          errorType: RoleErrorType.unsupportedRole,
        );
      }

      return RoleResult(role: role);
    } on PostgrestException {
      return const RoleResult(
        error: 'Unable to verify your account right now. Please try again.',
        errorType: RoleErrorType.network,
      );
    } catch (_) {
      return const RoleResult(
        error:
            'Could not reach the server. Check your internet connection and retry.',
        errorType: RoleErrorType.network,
      );
    }
  }
}
