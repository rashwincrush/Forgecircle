import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/compliance/gdpr_compliance_service.dart';

void main() {
  group('GdprException', () {
    test('contains the message', () {
      const exception = GdprException('Test error');
      expect(exception.message, 'Test error');
    });

    test('toString contains the message', () {
      const exception = GdprException('Test error');
      expect(exception.toString(), contains('Test error'));
      expect(exception.toString(), contains('GdprException'));
    });
  });
}
