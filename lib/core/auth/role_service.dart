import 'package:supabase_flutter/supabase_flutter.dart';

class RoleResult {
  final String? role;
  final String? error;

  const RoleResult({this.role, this.error});

  bool get isAdmin => role == 'admin';
  bool get isStudent => role == 'student';
}

class RoleService {
  static Future<RoleResult> fetchRole() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;

    if (user == null) {
      return const RoleResult(error: 'No active session.');
    }

    try {
      final data = await client
          .from('profiles')
          .select('role, is_active')
          .eq('id', user.id)
          .maybeSingle();

      if (data == null) {
        return const RoleResult(
          error: 'Your account is not set up. Contact the administrator.',
        );
      }

      if (data['is_active'] != true) {
        return const RoleResult(
          error: 'Your account is inactive. Contact the administrator.',
        );
      }

      final role = data['role']?.toString();

      if (role != 'admin' && role != 'student') {
        return const RoleResult(error: 'Your account role is invalid.');
      }

      return RoleResult(role: role);
    } catch (_) {
      return const RoleResult(
        error: 'Could not verify access. Check your connection.',
      );
    }
  }
}
