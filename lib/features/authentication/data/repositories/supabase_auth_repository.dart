import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/repositories/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  final SupabaseClient _client;

  SupabaseAuthRepository(this._client);

  @override
  bool get hasSession => _client.auth.currentSession != null;

  @override
  Stream<bool> get sessionChanges =>
      _client.auth.onAuthStateChange.map((event) => event.session != null);

  @override
  Future<SignUpResult> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': fullName.trim()},
    );

    if (response.session != null) {
      return SignUpResult.signedIn;
    }

    return SignUpResult.checkEmail;
  }

  @override
  Future<bool> signIn({required String email, required String password}) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    return response.session != null;
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut(scope: SignOutScope.local);
  }

  @override
  Future<void> requestPasswordReset({required String email}) async {
    await _client.auth.resetPasswordForEmail(email.trim());
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    if (hasSession) {
      throw const AuthException('Sign out before resetting the password.');
    }

    try {
      final response = await _client.auth.verifyOTP(
        email: email.trim(),
        token: token.trim(),
        type: OtpType.recovery,
      );

      if (response.session == null) {
        throw const AuthException('Password recovery session was not created.');
      }

      await _client.auth.updateUser(UserAttributes(password: newPassword));
    } finally {
      if (hasSession) {
        try {
          await signOut();
        } on Exception {
          if (hasSession) rethrow;
        }
      }
    }
  }
}
