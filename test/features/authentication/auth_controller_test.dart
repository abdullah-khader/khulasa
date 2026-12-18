import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:khulasa/features/authentication/domain/repositories/auth_repository.dart';
import 'package:khulasa/features/authentication/presentation/controllers/auth_controller.dart';

class FakeAuthRepository implements AuthRepository {
  final _sessionController = StreamController<bool>.broadcast(sync: true);

  bool _hasSession = false;

  bool shouldFail = false;
  int signInCalls = 0;

  SignUpResult signUpResult = SignUpResult.checkEmail;

  Completer<bool>? signInCompleter;

  @override
  Future<void> requestPasswordReset({required String email}) async {
    throw UnimplementedError();
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    throw UnimplementedError();
  }

  @override
  bool get hasSession => _hasSession;

  @override
  Stream<bool> get sessionChanges => _sessionController.stream;

  bool get hasListener => _sessionController.hasListener;

  void setSession(bool value) {
    _hasSession = value;
    _sessionController.add(value);
  }

  @override
  Future<SignUpResult> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (shouldFail) {
      throw Exception('Sign up failed');
    }

    if (signUpResult == SignUpResult.signedIn) {
      setSession(true);
    }

    return signUpResult;
  }

  @override
  Future<bool> signIn({required String email, required String password}) async {
    signInCalls++;

    if (shouldFail) {
      throw Exception('Sign in failed');
    }

    final result = signInCompleter == null
        ? true
        : await signInCompleter!.future;

    if (result) {
      setSession(true);
    }

    return result;
  }

  @override
  Future<void> signOut() async {
    if (shouldFail) {
      throw Exception('Sign out failed');
    }

    setSession(false);
  }

  Future<void> dispose() async {
    await _sessionController.close();
  }
}

void main() {
  late FakeAuthRepository repository;
  late AuthController controller;

  setUp(() {
    repository = FakeAuthRepository();
    controller = AuthController(repository);
  });

  tearDown(() async {
    controller.dispose();
    await repository.dispose();
  });

  group('AuthController', () {
    test('initial state is correct', () {
      expect(controller.hasSession, isFalse);
      expect(controller.isLoading, isFalse);
      expect(controller.hasError, isFalse);
    });

    test('sign up requires email confirmation', () async {
      final result = await controller.signUp(
        fullName: 'Test Student',
        email: 'student@example.com',
        password: 'TestPassword123',
      );

      expect(result, SignUpResult.checkEmail);
      expect(controller.hasSession, isFalse);
      expect(controller.hasError, isFalse);
      expect(controller.isLoading, isFalse);
    });

    test('sign up can return an active session', () async {
      repository.signUpResult = SignUpResult.signedIn;

      final result = await controller.signUp(
        fullName: 'Test Student',
        email: 'student@example.com',
        password: 'TestPassword123',
      );

      expect(result, SignUpResult.signedIn);
      expect(controller.hasSession, isTrue);
    });

    test('sign up failure is handled', () async {
      repository.shouldFail = true;

      final result = await controller.signUp(
        fullName: 'Test Student',
        email: 'student@example.com',
        password: 'TestPassword123',
      );

      expect(result, isNull);
      expect(controller.hasError, isTrue);
      expect(controller.isLoading, isFalse);
    });

    test('sign in succeeds', () async {
      final result = await controller.signIn(
        email: 'student@example.com',
        password: 'TestPassword123',
      );

      expect(result, isTrue);
      expect(controller.hasSession, isTrue);
      expect(controller.hasError, isFalse);
      expect(controller.isLoading, isFalse);
    });

    test('sign in failure is handled', () async {
      repository.shouldFail = true;

      final result = await controller.signIn(
        email: 'student@example.com',
        password: 'WrongPassword',
      );

      expect(result, isFalse);
      expect(controller.hasSession, isFalse);
      expect(controller.hasError, isTrue);
      expect(controller.isLoading, isFalse);
    });

    test('loading prevents duplicate requests', () async {
      final completer = Completer<bool>();

      repository.signInCompleter = completer;

      final firstRequest = controller.signIn(
        email: 'student@example.com',
        password: 'TestPassword123',
      );

      expect(controller.isLoading, isTrue);

      final secondResult = await controller.signIn(
        email: 'student@example.com',
        password: 'TestPassword123',
      );

      expect(secondResult, isFalse);
      expect(repository.signInCalls, 1);

      completer.complete(true);

      expect(await firstRequest, isTrue);
      expect(controller.isLoading, isFalse);
    });

    test('sign out ends the session', () async {
      repository.setSession(true);

      final result = await controller.signOut();

      expect(result, isTrue);
      expect(controller.hasSession, isFalse);
      expect(controller.hasError, isFalse);
      expect(controller.isLoading, isFalse);
    });

    test('sign out failure is handled', () async {
      repository.setSession(true);
      repository.shouldFail = true;

      final result = await controller.signOut();

      expect(result, isFalse);
      expect(controller.hasSession, isTrue);
      expect(controller.hasError, isTrue);
      expect(controller.isLoading, isFalse);
    });

    test('session changes update the controller', () {
      repository.setSession(true);

      expect(controller.hasSession, isTrue);

      repository.setSession(false);

      expect(controller.hasSession, isFalse);
    });

    test('unchanged session does not notify listeners', () {
      int notificationCount = 0;

      controller.addListener(() {
        notificationCount++;
      });

      repository.setSession(false);
      expect(notificationCount, 0);

      repository.setSession(true);
      expect(notificationCount, 1);

      repository.setSession(true);
      expect(notificationCount, 1);
    });

    test('successful retry clears the previous error', () async {
      repository.shouldFail = true;

      await controller.signIn(
        email: 'student@example.com',
        password: 'TestPassword123',
      );

      expect(controller.hasError, isTrue);

      repository.shouldFail = false;

      final result = await controller.signIn(
        email: 'student@example.com',
        password: 'TestPassword123',
      );

      expect(result, isTrue);
      expect(controller.hasError, isFalse);
    });
  });

  test('controller restores an existing session', () async {
    final existingRepository = FakeAuthRepository();

    existingRepository.setSession(true);

    final existingController = AuthController(existingRepository);

    try {
      expect(existingController.hasSession, isTrue);
    } finally {
      existingController.dispose();
      await existingRepository.dispose();
    }
  });

  test('dispose cancels the session subscription', () async {
    final localRepository = FakeAuthRepository();
    final localController = AuthController(localRepository);

    expect(localRepository.hasListener, isTrue);

    localController.dispose();

    expect(localRepository.hasListener, isFalse);

    await localRepository.dispose();
  });
}
