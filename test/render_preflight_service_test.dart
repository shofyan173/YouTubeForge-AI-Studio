import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/domain/studio_project.dart';
import 'package:youtube_forge_ai_studio/services/render_preflight_service.dart';

void main() {
  final service = RenderPreflightService();
  final now = DateTime.utc(2026, 1, 1);

  StudioProject project({
    List<MediaAsset> assets = const [],
    List<TimelineClip> clips = const [],
    ExportSettings settings = const ExportSettings(),
  }) => StudioProject(
    id: 'p1', title: 'Test', createdAt: now, updatedAt: now,
    assets: assets, timeline: clips, exportSettings: settings,
  );

  test('builds landscape render dimensions and accepts valid video clip', () {
    final result = service.inspect(project(
      assets: const [MediaAsset(id: 'v1', name: 'video.mp4', path: '/video.mp4', kind: MediaKind.video, durationMs: 10000)],
      clips: const [TimelineClip(id: 'c1', assetId: 'v1', track: 0, startMs: 0, durationMs: 5000)],
    ));
    expect(result.canRender, isTrue);
    expect(result.width, 1920);
    expect(result.height, 1080);
    expect(result.durationMs, 5000);
    expect(result.videoClipCount, 1);
  });

  test('uses portrait and square dimensions', () {
    final portrait = service.inspect(project(settings: const ExportSettings(aspectRatio: StudioAspectRatio.portrait9x16)));
    final square = service.inspect(project(settings: const ExportSettings(aspectRatio: StudioAspectRatio.square1x1)));
    expect((portrait.width, portrait.height), (608, 1080));
    expect((square.width, square.height), (1080, 1080));
  });

  test('rejects MOV while the current render backend is MP4-only', () {
    final result = service.inspect(project(
      assets: const [MediaAsset(id: 'v1', name: 'video.mp4', path: '/video.mp4', kind: MediaKind.video)],
      clips: const [TimelineClip(id: 'c1', assetId: 'v1', track: 0, startMs: 0, durationMs: 1000)],
      settings: const ExportSettings(format: 'MOV'),
    ));
    expect(result.canRender, isFalse);
    expect(result.errors.any((error) => error.contains('hanya mendukung format MP4')), isTrue);
  });

  test('rejects duplicate clip IDs and duplicate asset IDs', () {
    final duplicateClips = service.inspect(project(
      assets: const [MediaAsset(id: 'v1', name: 'video.mp4', path: '/video.mp4', kind: MediaKind.video)],
      clips: const [
        TimelineClip(id: 'same', assetId: 'v1', track: 0, startMs: 0, durationMs: 1000),
        TimelineClip(id: 'same', assetId: 'v1', track: 1, startMs: 1000, durationMs: 1000),
      ],
    ));
    expect(duplicateClips.canRender, isFalse);
    expect(duplicateClips.errors.any((e) => e.contains('ID unik')), isTrue);

    final duplicateAssets = service.inspect(project(
      assets: const [
        MediaAsset(id: 'v1', name: 'first.mp4', path: '/first.mp4', kind: MediaKind.video),
        MediaAsset(id: 'v1', name: 'second.mp4', path: '/second.mp4', kind: MediaKind.video),
      ],
      clips: const [TimelineClip(id: 'c1', assetId: 'v1', track: 0, startMs: 0, durationMs: 1000)],
    ));
    expect(duplicateAssets.canRender, isFalse);
    expect(duplicateAssets.errors.any((e) => e.contains('ID aset duplikat')), isTrue);
  });

  test('rejects assets without a file path', () {
    final result = service.inspect(project(
      assets: const [MediaAsset(id: 'v1', name: 'video.mp4', path: ' ', kind: MediaKind.video)],
      clips: const [TimelineClip(id: 'c1', assetId: 'v1', track: 0, startMs: 0, durationMs: 1000)],
    ));
    expect(result.canRender, isFalse);
    expect(result.errors.any((e) => e.contains('tidak memiliki lokasi file')), isTrue);
  });

  test('reports empty timeline and missing asset references', () {
    final empty = service.inspect(project());
    expect(empty.canRender, isFalse);
    expect(empty.errors, contains('Timeline masih kosong.'));
    final missing = service.inspect(project(
      clips: const [TimelineClip(id: 'c1', assetId: 'gone', track: 0, startMs: 0, durationMs: 1000)],
    ));
    expect(missing.errors.any((e) => e.contains('aset yang tidak ditemukan')), isTrue);
  });

  test('rejects invalid track and fade settings', () {
    final result = service.inspect(project(
      assets: const [MediaAsset(id: 'v1', name: 'video.mp4', path: '/video.mp4', kind: MediaKind.video)],
      clips: const [TimelineClip(id: 'c1', assetId: 'v1', track: 7, startMs: 0, durationMs: 1000, fadeInMs: 1200)],
    ));
    expect(result.errors.any((e) => e.contains('Track')), isTrue);
    expect(result.errors.any((e) => e.contains('Fade')), isTrue);
  });

  test('reports invalid clip settings and warns for long duration', () {
    final result = service.inspect(project(
      assets: const [MediaAsset(id: 'i1', name: 'still.png', path: '/still.png', kind: MediaKind.image)],
      clips: const [TimelineClip(id: 'c1', assetId: 'i1', track: 0, startMs: 0, durationMs: 3700000, volume: 2)],
    ));
    expect(result.canRender, isFalse);
    expect(result.errors.any((e) => e.contains('Volume')), isTrue);
    expect(result.warnings.any((e) => e.contains('60 menit')), isTrue);
  });
}
