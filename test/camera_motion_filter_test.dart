import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/services/camera_motion_filter.dart';

void main() {
  test('static or zero-intensity camera motion does not add a filter', () {
    expect(CameraMotionFilter.build(
      motion: 'Diam', intensity: 1, width: 1920, height: 1080,
      frameRate: 30, durationMs: 5000,
    ), isNull);
    expect(CameraMotionFilter.build(
      motion: 'Zoom in', intensity: 0, width: 1920, height: 1080,
      frameRate: 30, durationMs: 5000,
    ), isNull);
  });

  test('zoom presets create a bounded zoompan filter', () {
    final filter = CameraMotionFilter.build(
      motion: 'Zoom in', intensity: 0.5, width: 1920, height: 1080,
      frameRate: 30, durationMs: 5000,
    );
    expect(filter, contains('zoompan='));
    expect(filter, contains('1+0.16*0.500*min(on/150,1)'));
    expect(filter, contains('s=1920x1080:fps=30'));
  });

  test('pan and orbit presets move within the zoomed frame', () {
    final left = CameraMotionFilter.build(
      motion: 'Pan kiri', intensity: 0.7, width: 1280, height: 720,
      frameRate: 25, durationMs: 4000,
    )!;
    final orbit = CameraMotionFilter.build(
      motion: 'Orbit', intensity: 0.4, width: 1280, height: 720,
      frameRate: 25, durationMs: 4000,
    )!;
    expect(left, contains('x='));
    expect(left, contains('min(on/100,1)'));
    expect(orbit, contains('sin(2*PI*'));
    expect(orbit, contains('cos(2*PI*'));
  });

  test('invalid output geometry is rejected', () {
    expect(
      () => CameraMotionFilter.build(
        motion: 'Zoom in', intensity: 1, width: 0, height: 1080,
        frameRate: 30, durationMs: 5000,
      ),
      throwsArgumentError,
    );
  });
}
