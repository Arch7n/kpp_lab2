import 'package:flutter_test/flutter_test.dart';
import 'package:mail_tracker_app/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('accepts a valid email', () {
      expect(Validators.email('user@example.com'), isNull);
    });

    test('rejects an invalid email', () {
      expect(Validators.email('not-an-email'), isNotNull);
    });
  });

  group('Validators.password', () {
    test('accepts a strong password', () {
      expect(Validators.password('secret123'), isNull);
    });

    test('rejects a short password', () {
      expect(Validators.password('abc1'), isNotNull);
    });
  });
}
