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
    final normalizedEmail = email.trim();
    final normalizedUsername = username.trim().toLowerCase();
    final normalizedFirstName = firstName.trim();
    final normalizedLastName = lastName.trim();
    final normalizedPhone = phone?.trim();

    if (normalizedEmail.isEmpty || normalizedEmail.length > 255) {
      throw const AuthException('Enter an email address under 256 characters.');
    }
    if (normalizedUsername.isEmpty || normalizedUsername.length > 50) {
      throw const AuthException(
        'Username must be between 1 and 50 characters.',
      );
    }
    if (normalizedFirstName.isEmpty || normalizedFirstName.length > 50) {
      throw const AuthException(
        'First name must be between 1 and 50 characters.',
      );
    }
    if (normalizedLastName.isEmpty || normalizedLastName.length > 50) {
      throw const AuthException(
        'Last name must be between 1 and 50 characters.',
      );
    }
    if (normalizedPhone != null && normalizedPhone.length > 20) {
      throw const AuthException('Phone number must be 20 characters or fewer.');
    }
    if (password.length < 6) {
      throw const AuthException('Password must be at least 6 characters.');
    }

    if (dob != null) {
      final today = DateTime.now();
      final birthDate = DateTime(dob.year, dob.month, dob.day);
      if (!birthDate.isBefore(DateTime(today.year, today.month, today.day))) {
        throw const AuthException('Date of birth must be before today.');
      }
    }

    final isUsernameAvailable = await _supabase.rpc(
      'fn_is_username_available',
      params: {'p_username': normalizedUsername},
    );
    if (isUsernameAvailable is! bool) {
      throw const AuthException('Could not verify username availability.');
    }
    if (!isUsernameAvailable) {
      throw const AuthException('That username is already taken.');
    }

    final authResponse = await _supabase.auth.signUp(
      email: normalizedEmail,
      password: password,
      data: {
        'username': normalizedUsername,
        'first_name': normalizedFirstName,
        'second_name': normalizedLastName,
        'dob': (dob ?? DateTime(2000, 1, 1)).toIso8601String().split('T').first,
        'phone_number': normalizedPhone,
      },
    );

    final user = authResponse.user;
    if (user == null) {
      throw const AuthException('Failed to register user.');
    }

    return user;
  }

  /// Sign in using an email address.
  static Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim();
    if (!normalizedEmail.contains('@')) {
      throw const AuthException('Enter the email address on your account.');
    }

    return await _supabase.auth.signInWithPassword(
      email: normalizedEmail,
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
    await _supabase.rpc('fn_delete_current_account');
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
