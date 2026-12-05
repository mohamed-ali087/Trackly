import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';
import 'supabase_service.dart';
import 'supabase_config.dart';

class AuthService {
  static SupabaseClient get _supabase => SupabaseService.client;

  /// Register new user with email and password, then create profile in public.users
  static Future<User?> signUp({
    required String email,
    required String password,
    required String username,
    required String firstName,
    required String lastName,
    DateTime? dob,
    String? phone,
  }) async {
    if (dob != null) {
      final today = DateTime.now();
      final birthDate = DateTime(dob.year, dob.month, dob.day);
      if (!birthDate.isBefore(DateTime(today.year, today.month, today.day))) {
        throw const AuthException('Date of birth must be before today.');
      }
    }

    final authResponse = await _supabase.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'username': username.trim(),
        'first_name': firstName.trim(),
        'second_name': lastName.trim(),
        'dob': (dob ?? DateTime(2000, 1, 1)).toIso8601String().split('T').first,
        'phone_number': phone?.trim(),
      },
    );

    final user = authResponse.user;
    if (user == null) {
      throw const AuthException('Failed to register user.');
    }

    return user;
  }

  /// Sign in using either Email or Username
  static Future<AuthResponse> login({
    required String identifier,
    required String password,
  }) async {
    String targetEmail = identifier.trim();

    // If identifier is a username, look up the email in public.users
    if (!targetEmail.contains('@')) {
      final res = await _supabase.rpc(
        'get_email_for_login',
        params: {'requested_username': targetEmail},
      );

      if (res is! String || res.isEmpty) {
        throw const AuthException('Invalid username or password.');
      }
      targetEmail = res;
    }

    return await _supabase.auth.signInWithPassword(
      email: targetEmail,
      password: password,
    );
  }

  /// Sign out current user
  static Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  static Future<void> deleteAccount() async {
    final user = SupabaseService.currentUser;
    if (user == null) {
      throw const AuthException('User is not authenticated.');
    }
    await _supabase.rpc('delete_current_account');
    await _supabase.auth.signOut();
  }

  static Future<void> updateEmail(String email) async {
    if (email.trim().isEmpty) {
      throw const AuthException('Email is required.');
    }
    await _supabase.auth.updateUser(UserAttributes(email: email.trim()));
    await _supabase
        .from('users')
        .update({'email': email.trim()})
        .eq('user_id', _supabase.auth.currentUser!.id);
  }

  static Future<void> updatePassword(String password) async {
    if (password.length < 6) {
      throw const AuthException('Password must be at least 6 characters.');
    }
    await _supabase.auth.updateUser(UserAttributes(password: password));
  }

  /// Reset password for given email
  static Future<void> resetPassword(String email) async {
    await _supabase.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: SupabaseConfig.resetRedirectUrl.isEmpty
          ? null
          : SupabaseConfig.resetRedirectUrl,
    );
  }

  /// Fetch UserProfile for current authenticated user
  static Future<UserProfile?> fetchCurrentUserProfile() async {
    final user = SupabaseService.currentUser;
    if (user == null) return null;

    final userRes = await _supabase
        .from('users')
        .select()
        .eq('user_id', user.id)
        .maybeSingle();

    if (userRes == null) return null;

    final phoneRes = await _supabase
        .from('user_phones')
        .select('phone_number')
        .eq('user_id', user.id)
        .eq('is_primary', true)
        .maybeSingle();

    final String? primaryPhone = phoneRes != null
        ? phoneRes['phone_number'] as String?
        : null;

    return UserProfile.fromMap(userRes, phone: primaryPhone);
  }
}
