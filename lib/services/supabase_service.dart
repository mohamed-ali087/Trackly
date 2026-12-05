import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static bool get isInitialized {
    try {
      Supabase.instance;
      return true;
    } catch (_) {
      return false;
    }
  }

  static SupabaseClient get client => Supabase.instance.client;

  static User? get currentUser {
    try {
      if (!isInitialized) return null;
      return client.auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  static Session? get currentSession {
    try {
      if (!isInitialized) return null;
      return client.auth.currentSession;
    } catch (_) {
      return null;
    }
  }

  static bool get isAuthenticated => currentSession != null;

  static Stream<AuthState> get authStateChanges {
    try {
      if (!isInitialized) return const Stream<AuthState>.empty();
      return client.auth.onAuthStateChange;
    } catch (_) {
      return const Stream<AuthState>.empty();
    }
  }
}
