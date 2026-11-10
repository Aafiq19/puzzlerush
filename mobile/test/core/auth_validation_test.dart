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
}
