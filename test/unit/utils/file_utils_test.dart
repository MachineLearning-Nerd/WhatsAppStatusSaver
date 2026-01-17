import 'package:flutter_test/flutter_test.dart';
import 'package:whatsapp_status_saver/core/utils/file_utils.dart';

void main() {
  group('FileUtils', () {
    group('isImage', () {
      test('returns true for valid image extensions', () {
        expect(FileUtils.isImage('/path/to/image.jpg'), true);
        expect(FileUtils.isImage('/path/to/image.jpeg'), true);
        expect(FileUtils.isImage('/path/to/image.png'), true);
        expect(FileUtils.isImage('/path/to/image.webp'), true);
        expect(FileUtils.isImage('/path/to/image.JPG'), true); // Case insensitive
        expect(FileUtils.isImage('/path/to/image.PNG'), true);
      });

      test('returns false for non-image extensions', () {
        expect(FileUtils.isImage('/path/to/video.mp4'), false);
        expect(FileUtils.isImage('/path/to/document.pdf'), false);
        expect(FileUtils.isImage('/path/to/file.txt'), false);
        expect(FileUtils.isImage('/path/to/noextension'), false);
      });
    });

    group('isVideo', () {
      test('returns true for valid video extensions', () {
        expect(FileUtils.isVideo('/path/to/video.mp4'), true);
        expect(FileUtils.isVideo('/path/to/video.gif'), true);
        expect(FileUtils.isVideo('/path/to/video.webm'), true);
        expect(FileUtils.isVideo('/path/to/video.MP4'), true); // Case insensitive
      });

      test('returns false for non-video extensions', () {
        expect(FileUtils.isVideo('/path/to/image.jpg'), false);
        expect(FileUtils.isVideo('/path/to/document.pdf'), false);
        expect(FileUtils.isVideo('/path/to/file.txt'), false);
      });
    });

    group('isSupportedFile', () {
      test('returns true for supported image and video files', () {
        expect(FileUtils.isSupportedFile('/path/to/image.jpg'), true);
        expect(FileUtils.isSupportedFile('/path/to/video.mp4'), true);
        expect(FileUtils.isSupportedFile('/path/to/video.gif'), true);
      });

      test('returns false for unsupported file types', () {
        expect(FileUtils.isSupportedFile('/path/to/document.pdf'), false);
        expect(FileUtils.isSupportedFile('/path/to/file.txt'), false);
        expect(FileUtils.isSupportedFile('/path/to/file.doc'), false);
      });
    });

    group('getFormattedFileSize', () {
      test('returns correct format for bytes', () {
        expect(FileUtils.getFormattedFileSize(100), '100 B');
        expect(FileUtils.getFormattedFileSize(999), '999 B');
      });

      test('returns correct format for kilobytes', () {
        expect(FileUtils.getFormattedFileSize(1024), '1.0 KB');
        expect(FileUtils.getFormattedFileSize(5120), '5.0 KB');
        expect(FileUtils.getFormattedFileSize(1024000), '1000.0 KB');
      });

      test('returns correct format for megabytes', () {
        expect(FileUtils.getFormattedFileSize(1024 * 1024), '1.0 MB');
        expect(FileUtils.getFormattedFileSize(5 * 1024 * 1024), '5.0 MB');
      });

      test('returns correct format for gigabytes', () {
        expect(FileUtils.getFormattedFileSize(1024 * 1024 * 1024), '1.0 GB');
        expect(FileUtils.getFormattedFileSize(3 * 1024 * 1024 * 1024), '3.0 GB');
      });
    });

    group('getFileName', () {
      test('extracts filename from path', () {
        expect(FileUtils.getFileName('/path/to/file.jpg'), 'file.jpg');
        expect(FileUtils.getFileName('/another/path/video.mp4'), 'video.mp4');
        expect(FileUtils.getFileName('simple.png'), 'simple.png');
      });
    });

    group('isFileSizeValid', () {
      test('returns true for files under the limit', () {
        const underLimit = 49 * 1024 * 1024; // 49 MB
        expect(FileUtils.isFileSizeValid(underLimit), true);
        expect(FileUtils.isFileSizeValid(0), true);
        expect(FileUtils.isFileSizeValid(1024), true);
      });

      test('returns false for files over the limit', () {
        const overLimit = 51 * 1024 * 1024; // 51 MB
        expect(FileUtils.isFileSizeValid(overLimit), false);
        expect(FileUtils.isFileSizeValid(100 * 1024 * 1024), false);
      });

      test('returns true for files exactly at the limit', () {
        const atLimit = 50 * 1024 * 1024; // 50 MB
        expect(FileUtils.isFileSizeValid(atLimit), true);
      });
    });

    group('getFileExtension', () {
      test('extracts file extension correctly', () {
        expect(FileUtils.getFileExtension('/path/to/file.jpg'), '.jpg');
        expect(FileUtils.getFileExtension('/path/to/file.PNG'), '.png'); // Lowercased
        expect(FileUtils.getFileExtension('/path/to/file.MP4'), '.mp4');
      });

      test('handles files without extensions', () {
        expect(FileUtils.getFileExtension('/path/to/file'), '');
        expect(FileUtils.getFileExtension('file'), '');
      });
    });

    group('generateUniqueFileName', () {
      test('adds timestamp to filename', () {
        final result = FileUtils.generateUniqueFileName('photo.jpg');
        expect(result, contains('photo_'));
        expect(result, contains('.jpg'));
        expect(result, isNot(equals('photo.jpg')));
      });

      test('preserves file extension', () {
        expect(FileUtils.generateUniqueFileName('image.png'), contains('.png'));
        expect(FileUtils.generateUniqueFileName('video.mp4'), contains('.mp4'));
      });

      test('handles filenames without extensions', () {
        final result = FileUtils.generateUniqueFileName('filename');
        expect(result, contains('filename_'));
      });
    });
  });
}
