enum SignUpResult { signedIn, checkEmail }

abstract class AuthRepository {
  bool get hasSession;

  Stream<bool> get sessionChanges;

  Future<SignUpResult> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  Future<bool> signIn({required String email, required String password});

  Future<void> signOut();
}
