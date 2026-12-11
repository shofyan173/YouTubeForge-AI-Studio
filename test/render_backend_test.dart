import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/services/render_backend.dart';

void main() {
  group('RenderProgress', () {
    test('parses a rendering event and clamps progress', () {
      final event = RenderProgress.fromMap({
        'state': 'rendering',
        'progress': 1.5,
        'message': 'Encoding video',
      });

      expect(event.state, RenderJobState.rendering);
      expect(event.progress, 1);
      expect(event.message, 'Encoding video');
      expect(event.outputPath, isNull);
    });

    test('unknown native states fall back safely', () {
      final event = RenderProgress.fromMap({
        'state': 'future_state',
        'progress': -0.5,
      });

      expect(event.state, RenderJobState.rendering);
      expect(event.progress, 0);
    });

    test('parses completion and output path', () {
      final event = RenderProgress.fromMap({
        'state': 'completed',
        'progress': 1,
        'outputPath': '/exports/final.mp4',
      });

      expect(event.state, RenderJobState.completed);
      expect(event.outputPath, '/exports/final.mp4');
    });
  });
}
