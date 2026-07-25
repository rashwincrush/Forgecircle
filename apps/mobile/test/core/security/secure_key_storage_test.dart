import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/security/secure_key_storage.dart';

void main() {
  group('generateRandomHexKey', () {
    test('produces a 64-character hex string for 32 bytes', () {
      final key = generateRandomHexKey(32);
      expect(key.length, 64);
      expect(key, matches(RegExp(r'^[0-9a-f]{64}$')));
    });

    test('produces a 32-character hex string for 16 bytes', () {
      final key = generateRandomHexKey(16);
      expect(key.length, 32);
      expect(key, matches(RegExp(r'^[0-9a-f]{32}$')));
    });

    test('produces different keys on successive calls', () {
      final key1 = generateRandomHexKey(32);
      final key2 = generateRandomHexKey(32);
      expect(key1, isNot(equals(key2)));
    });

    test('handles zero byte length', () {
      final key = generateRandomHexKey(0);
      expect(key, '');
    });
  });
}
