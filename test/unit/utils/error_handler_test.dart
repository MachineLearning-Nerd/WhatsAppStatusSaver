import 'package:flutter_test/flutter_test.dart';
import 'package:whatsapp_status_saver/core/utils/error_handler.dart';

void main() {
  group('AppError', () {
    group('fromException', () {
      test('identifies permission errors', () {
        const exception = 'Permission denied';
        final error = AppError.fromException(exception);

        expect(error.type, ErrorType.permission);
        expect(error.userFriendlyMessage, contains('Permission needed'));
        expect(error.recoveryAction, isNotNull);
      });

      test('identifies file not found errors', () {
        const exception = 'FileSystemException: No such file or directory';
        final error = AppError.fromException(exception);

        expect(error.type, ErrorType.fileNotFound);
        expect(error.userFriendlyMessage, contains('no longer available'));
        expect(error.recoveryAction, contains('Refresh'));
      });

      test('identifies storage errors', () {
        const exception = 'Storage full';
        final error = AppError.fromException(exception);

        expect(error.type, ErrorType.storage);
        expect(error.userFriendlyMessage, contains('Storage error'));
        expect(error.recoveryAction, contains('storage space'));
      });

      test('handles unknown errors', () {
        const exception = 'Random unknown error';
        final error = AppError.fromException(exception);

        expect(error.type, ErrorType.unknown);
        expect(error.userFriendlyMessage, contains('unexpected error'));
        expect(error.recoveryAction, isNotNull);
      });
    });

    group('factory constructors', () {
      test('permissionDenied creates correct error', () {
        final error = AppError.permissionDenied();

        expect(error.type, ErrorType.permission);
        expect(error.userFriendlyMessage, contains('Permission denied'));
        expect(error.recoveryAction, isNotNull);
      });

      test('fileNotFound creates correct error', () {
        final error = AppError.fileNotFound('/path/to/file.jpg');

        expect(error.type, ErrorType.fileNotFound);
        expect(error.technicalDetails, contains('/path/to/file.jpg'));
        expect(error.recoveryAction, contains('Refresh'));
      });

      test('invalidFileContent creates correct error', () {
        final error = AppError.invalidFileContent('/path/to/file.jpg');

        expect(error.type, ErrorType.invalidFile);
        expect(error.technicalDetails, contains('/path/to/file.jpg'));
        expect(error.recoveryAction, isNotNull);
      });

      test('storageError creates correct error', () {
        final error = AppError.storageError('Disk full');

        expect(error.type, ErrorType.storage);
        expect(error.technicalDetails, 'Disk full');
        expect(error.recoveryAction, contains('Free up'));
      });
    });

    group('fullMessage', () {
      test('includes recovery action when available', () {
        const error = AppError(
          userFriendlyMessage: 'Test error',
          type: ErrorType.unknown,
          recoveryAction: 'Try again',
        );

        expect(error.fullMessage, contains('Test error'));
        expect(error.fullMessage, contains('Try again'));
      });

      test('returns just message when no recovery action', () {
        const error = AppError(
          userFriendlyMessage: 'Test error',
          type: ErrorType.unknown,
        );

        expect(error.fullMessage, 'Test error');
      });
    });

    group('toString', () {
      test('returns correct string representation', () {
        const error = AppError(
          userFriendlyMessage: 'Test error',
          type: ErrorType.unknown,
        );

        expect(error.toString(), 'AppError(type: ErrorType.unknown, message: Test error)');
      });
    });
  });

  group('ExceptionToAppError extension', () {
    test('converts regular exception to AppError', () {
      const exception = 'Test exception';
      final appError = exception.toAppError();

      expect(appError, isA<AppError>());
      expect(appError.userFriendlyMessage, isNotNull);
    });

    test('returns existing AppError unchanged', () {
      final originalError = AppError.permissionDenied();
      final convertedError = originalError.toAppError();

      expect(identical(originalError, convertedError), true);
    });
  });
}
