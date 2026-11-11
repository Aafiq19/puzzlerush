import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/core/auth_validation.dart';

void main() {
  test('username must be 3-32 letters, digits, or underscores', () {
    expect(validateUsername('ab'), isNotNull);
    expect(validateUsername('aafiq'), isNull);
    expect(validateUsername('ab!'), isNotNull);
  });

  test('password must be 8-72 characters', () {
    expect(validatePassword('short'), isNotNull);
    expect(validatePassword('secret123'), isNull);
  });

  test('email is optional unless a recovery form requires it', () {
    expect(validateEmail(''), isNull);
    expect(validateEmail('', required: true), 'Enter an email address.');
    expect(validateEmail('not-an-email'), isNotNull);
    expect(validateEmail('aafiq@example.com'), isNull);
  });
}
