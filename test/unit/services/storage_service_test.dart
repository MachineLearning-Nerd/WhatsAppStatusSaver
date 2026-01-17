import 'package:flutter_test/flutter_test.dart';
import 'package:whatsapp_status_saver/data/services/storage_service.dart';

void main() {
  group('StorageResult', () {
    test('success result has correct properties', () {
      const result = StorageResult.success();

      expect(result.success, true);
      expect(result.errorMessage, null);
      expect(result.toString(), 'StorageResult(success)');
    });

    test('failure result has correct properties', () {
      const result = StorageResult.failure('Test error');

      expect(result.success, false);
      expect(result.errorMessage, 'Test error');
      expect(result.toString(), 'StorageResult.failure: Test error');
    });

    test('failure with null message is handled', () {
      const result = StorageResult.failure(null);

      expect(result.success, false);
      expect(result.errorMessage, null);
    });
  });
}
