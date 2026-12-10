import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/domain/studio_project.dart';

void main() {
  test('thumbnail and export settings survive project serialization', () {
    final now = DateTime.utc(2026, 12, 11);
    final project = StudioProject(
      id: 'render-preset', title: 'Preset', createdAt: now, updatedAt: now,
      thumbnail: const ThumbnailDesign(title: 'Judul', subtitle: 'Subjudul', imageAssetId: 'img1', layout: 'Judul besar'),
      exportSettings: const ExportSettings(resolution: StudioResolution.p2160, aspectRatio: StudioAspectRatio.portrait9x16, format: 'MP4', quality: 'Maksimum', frameRate: 60),
    );
    final restored = StudioProject.decode(project.encode());
    expect(restored.thumbnail.title, 'Judul');
    expect(restored.thumbnail.imageAssetId, 'img1');
    expect(restored.exportSettings.resolution, StudioResolution.p2160);
    expect(restored.exportSettings.aspectRatio, StudioAspectRatio.portrait9x16);
    expect(restored.exportSettings.frameRate, 60);
  });

  test('projects created before thumbnail and export settings remain readable', () {
    final now = DateTime.utc(2026, 12, 11).toIso8601String();
    final decoded = StudioProject.decode('{"schemaVersion":1,"id":"old","title":"Old","createdAt":"$now","updatedAt":"$now","aspectRatio":"landscape16x9","resolution":"p1080"}');
    expect(decoded.thumbnail.title, isEmpty);
    expect(decoded.exportSettings.resolution, StudioResolution.p1080);
  });
}
