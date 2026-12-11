import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/domain/studio_project.dart';
import 'package:youtube_forge_ai_studio/services/media_import_service.dart';

void main() {
  group('MediaImportService.classifyExtension', () {
    test('classifies supported video formats', () {
      for (final extension in ['mp4', 'MOV', '.mkv', 'webm', 'avi']) {
        expect(MediaImportService.classifyExtension(extension), MediaKind.video);
      }
    });

    test('classifies supported audio formats', () {
      for (final extension in ['mp3', 'wav', 'm4a', 'aac', 'flac', 'ogg', 'opus']) {
        expect(MediaImportService.classifyExtension(extension), MediaKind.audio);
      }
    });

    test('classifies supported image formats', () {
      for (final extension in ['jpg', 'jpeg', 'PNG', 'webp', 'gif', 'bmp', 'heic', 'heif']) {
        expect(MediaImportService.classifyExtension(extension), MediaKind.image);
      }
    });

    test('does not silently classify unsupported formats as images', () {
      for (final extension in ['', 'pdf', 'docx', 'exe', 'svg', 'psd']) {
        expect(MediaImportService.classifyExtension(extension), isNull);
      }
    });
  });
}
