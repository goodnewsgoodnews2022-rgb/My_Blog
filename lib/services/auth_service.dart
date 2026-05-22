import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Sign Up: Used by your RegisterPage
  Future<AuthResponse> signUp(
    String email,
    String password,
    String username,
  ) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'username': username},
      );
      return response;
    } on AuthException catch (e) {
      // Catch specific Supabase Auth errors (like 404 or 400)
      throw e.message;
    } catch (e) {
      throw 'An unexpected error occurred during registration.';
    }
  }

  // Sign In: Used by your LoginPage
  Future<AuthResponse> signIn(
    String email,
    String password,
  ) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      return response;
    } on AuthException catch (e) {
      // This will catch "Invalid login credentials" or "Invalid path"
      throw e.message;
    } catch (e) {
      throw 'An unexpected error occurred during login.';
    }
  }

  // Sign Out
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  // Session Management
  User? get currentUser => _supabase.auth.currentUser;
  Session? get currentSession => _supabase.auth.currentSession;
  
  // Stream to listen to auth changes (used by AuthGate in main.dart)
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;
}