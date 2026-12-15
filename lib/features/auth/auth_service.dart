
import 'package:supabase_flutter/supabase_flutter.dart';

class StaffProfile {
  const StaffProfile({
    required this.id,
    required this.role,
    required this.displayName,
  });

  final String id;
  final String role;
  final String displayName;
}

class AuthService {
  final SupabaseClient _client = Supabase.instance.client;

  // Admin / Cashier email and password login
  Future<StaffProfile> signIn({
    required String email,
    required String password,
    required String requestedRole,
  }) async {
    final role = requestedRole.trim().toLowerCase();

    if (role != 'admin' && role != 'cashier') {
      throw Exception('Invalid account type.');
    }

    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final user = response.user;

      if (user == null) {
        throw Exception('Login failed. Please try again.');
      }

      final profile = await _client
          .from('profiles')
          .select('id, role, display_name, full_name')
          .eq('id', user.id)
          .maybeSingle();

      if (profile == null) {
        await _client.auth.signOut();
        throw Exception('Staff profile was not found.');
      }

      final actualRole =
          (profile['role'] as String? ?? '').trim().toLowerCase();

      if (actualRole != role) {
        await _client.auth.signOut();

        throw Exception(
          'Access denied. This account is not a $role account.',
        );
      }

      return StaffProfile(
        id: user.id,
        role: actualRole,
        displayName: _getDisplayName(profile),
      );
    } catch (error) {
      if (error is AuthException) {
        throw Exception(error.message);
      }

      rethrow;
    }
  }

  // Restore an existing Supabase login session
  Future<StaffProfile?> getCurrentProfile() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      return null;
    }

    try {
      final profile = await _client
          .from('profiles')
          .select('id, role, display_name, full_name')
          .eq('id', user.id)
          .maybeSingle();

      if (profile == null) {
        await _client.auth.signOut();
        return null;
      }

      final role =
          (profile['role'] as String? ?? '').trim().toLowerCase();

      if (role != 'admin' && role != 'cashier') {
        await _client.auth.signOut();
        return null;
      }

      return StaffProfile(
        id: user.id,
        role: role,
        displayName: _getDisplayName(profile),
      );
    } catch (_) {
      rethrow;
    }
  }

  // Get a valid display name from the staff profile
  String _getDisplayName(Map<String, dynamic> profile) {
    final displayName =
        (profile['display_name'] as String?)?.trim() ?? '';

    if (displayName.isNotEmpty) {
      return displayName;
    }

    final fullName =
        (profile['full_name'] as String?)?.trim() ?? '';

    if (fullName.isNotEmpty) {
      return fullName;
    }

    return 'Staff';
  }

  // Logout
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  // Check whether a user is currently logged in
  bool get isLoggedIn => _client.auth.currentUser != null;

  // Get current authenticated user ID
  String? get currentUserId => _client.auth.currentUser?.id;
}
