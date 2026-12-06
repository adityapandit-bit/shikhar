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
        return RoleResult(
          error: 'DEBUG: profile row not found for ${user.email}',
        );
      }

      if (data['is_active'] != true) {
        return const RoleResult(
          error: 'Your account is inactive. Contact the administrator.',
        );
      }

      final role = data['role']?.toString().trim().toLowerCase();

      if (role != 'admin' && role != 'student') {
        return RoleResult(error: 'DEBUG: unsupported role: $role');
      }

      return RoleResult(role: role);
    } on PostgrestException catch (error) {
      return RoleResult(
        error: 'DEBUG DB: ${error.code} | ${error.message}',
      );
    } catch (error) {
      return RoleResult(error: 'DEBUG: $error');
    }
  }
}
