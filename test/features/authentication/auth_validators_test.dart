import 'package:flutter_test/flutter_test.dart';

import 'package:khulasa/features/authentication/presentation/validation/auth_validators.dart';

void main() {
  group('Email validation', () {
    test('Rejects null email', () {
      expect(AuthValidators.email(null), 'يرجى إدخال البريد الإلكتروني');
    });

    test('Rejects empty email', () {
      expect(AuthValidators.email(''), 'يرجى إدخال البريد الإلكتروني');
    });

    test('Rejects whitespace only', () {
      expect(AuthValidators.email('   '), 'يرجى إدخال البريد الإلكتروني');
    });

    test('Rejects invalid email format', () {
      expect(
        AuthValidators.email('studentgmail.com'),
        'يرجى إدخال بريد إلكتروني صحيح',
      );
    });

    test('Rejects email without domain extension', () {
      expect(
        AuthValidators.email('student@gmail'),
        'يرجى إدخال بريد إلكتروني صحيح',
      );
    });

    test('Accepts valid email', () {
      expect(AuthValidators.email('student@gmail.com'), isNull);
    });

    test('Accepts university email', () {
      expect(AuthValidators.email('student@stu.edu.sa'), isNull);
    });

    test('Accepts email with surrounding whitespace', () {
      expect(AuthValidators.email(' student@gmail.com '), isNull);
    });
  });
}
