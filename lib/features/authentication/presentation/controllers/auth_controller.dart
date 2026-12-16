import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/repositories/auth_repository.dart';

class AuthController extends ChangeNotifier {
  final AuthRepository _repository;

  late final StreamSubscription<bool> _sessionSubscription;

  bool _hasSession;
  bool _isLoading = false;
  bool _hasError = false;
  bool _isDisposed = false;

  AuthController(this._repository) : _hasSession = _repository.hasSession {
    _sessionSubscription = _repository.sessionChanges.listen(
      _onSessionChanged,
      onError: (Object error, StackTrace stackTrace) {
        if (kDebugMode) {
          debugPrint('Auth session stream error.');
        }
      },
    );
  }

  bool get hasSession => _hasSession;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;

  void _onSessionChanged(bool hasSession) {
    if (_isDisposed || _hasSession == hasSession) return;

    _hasSession = hasSession;

    notifyListeners();
  }

  Future<SignUpResult?> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (_isLoading || _isDisposed) return null;

    _isLoading = true;
    _hasError = false;
    notifyListeners();

    try {
      return await _repository.signUp(
        fullName: fullName,
        email: email,
        password: password,
      );
    } on Exception {
      _hasError = true;
      return null;
    } finally {
      _isLoading = false;

      if (!_isDisposed) {
        notifyListeners();
      }
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    if (_isLoading || _isDisposed) return false;

    _isLoading = true;
    _hasError = false;
    notifyListeners();

    try {
      final result = await _repository.signIn(email: email, password: password);

      _hasError = !result;

      return result;
    } on Exception {
      _hasError = true;
      return false;
    } finally {
      _isLoading = false;

      if (!_isDisposed) {
        notifyListeners();
      }
    }
  }

  Future<bool> signOut() async {
    if (_isLoading || _isDisposed) return false;

    _isLoading = true;
    _hasError = false;
    notifyListeners();

    try {
      await _repository.signOut();

      final result = !_repository.hasSession;

      _hasError = !result;

      return result;
    } on Exception {
      _hasError = true;
      return false;
    } finally {
      _hasSession = _repository.hasSession;
      _isLoading = false;

      if (!_isDisposed) {
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;

    unawaited(_sessionSubscription.cancel());

    super.dispose();
  }
}
