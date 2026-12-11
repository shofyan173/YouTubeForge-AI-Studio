import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/services/project_package_service.dart';

void main() {
  group('Project package archive path validation', () {
    test('accepts media paths and ZIP directory entries', () {
      expect(ProjectPackageService.isSafeArchivePath('project.json'), isTrue);
      expect(ProjectPackageService.isSafeArchivePath('media/photo_01.jpg'), isTrue);
      expect(ProjectPackageService.isSafeArchivePath('media/'), isTrue);
    });

    test('rejects absolute and drive-qualified paths', () {
      expect(ProjectPackageService.isSafeArchivePath('/tmp/evil'), isFalse);
      expect(ProjectPackageService.isSafeArchivePath(r'C:\\temp\\evil'), isFalse);
      expect(ProjectPackageService.isSafeArchivePath(r'\\server\\share\\evil'), isFalse);
    });

    test('rejects traversal, empty segments and null bytes', () {
      expect(ProjectPackageService.isSafeArchivePath('../outside'), isFalse);
      expect(ProjectPackageService.isSafeArchivePath('media/../outside'), isFalse);
      expect(ProjectPackageService.isSafeArchivePath('media//photo.jpg'), isFalse);
      expect(ProjectPackageService.isSafeArchivePath('media/./photo.jpg'), isFalse);
      expect(ProjectPackageService.isSafeArchivePath('media/photo\u0000.jpg'), isFalse);
      expect(ProjectPackageService.isSafeArchivePath(''), isFalse);
    });
  });
}
