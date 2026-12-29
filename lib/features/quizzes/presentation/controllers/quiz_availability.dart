import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../domain/repositories/quiz_repository.dart';

class QuizAvailability extends ValueNotifier<bool> {
  final QuizRepository? _repository;

  AppLifecycleListener? _lifecycle;

  Future<bool>? _pending;

  DateTime? _lastCheck;

  bool _disposed = false;

  QuizAvailability(this._repository) : super(false) {
    if (_repository == null) return;

    _lifecycle = AppLifecycleListener(onResume: _reload);

    _reload();
  }

  void _reload() {
    unawaited(check());
  }

  void refreshIfStale() {
    final last = _lastCheck;

    if (last == null ||
        DateTime.now().difference(last) >= const Duration(seconds: 30)) {
      _reload();
    }
  }

  Future<bool> check() {
    final repository = _repository;

    if (_disposed || repository == null) {
      return Future.value(false);
    }

    return _pending ??= _load(repository).whenComplete(() {
      _pending = null;
    });
  }

  Future<bool> _load(QuizRepository repository) async {
    bool allowed;

    try {
      allowed = await repository.isAvailable().timeout(
        const Duration(seconds: 5),
      );
    } catch (_) {
      allowed = false;
    }

    if (_disposed) return false;

    _lastCheck = DateTime.now();

    value = allowed;

    return allowed;
  }

  @override
  void dispose() {
    _disposed = true;

    _lifecycle?.dispose();

    super.dispose();
  }
}
