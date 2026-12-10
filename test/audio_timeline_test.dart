import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/domain/studio_project.dart';

void main() {
  test('audio fade settings persist in project JSON', () {
    final now = DateTime.utc(2026, 12, 11);
    final project = StudioProject(
      id: 'p1',
      title: 'Audio test',
      createdAt: now,
      updatedAt: now,
      assets: const [
        MediaAsset(id: 'a1', name: 'music.mp3', path: '/music.mp3', kind: MediaKind.audio),
      ],
      timeline: const [
        TimelineClip(
          id: 'c1',
          assetId: 'a1',
          track: 1,
          startMs: 2000,
          durationMs: 30000,
          volume: 0.7,
          fadeInMs: 3000,
          fadeOutMs: 4000,
        ),
      ],
    );
    final decoded = StudioProject.decode(project.encode());
    expect(decoded.timeline.single.fadeInMs, 3000);
    expect(decoded.timeline.single.fadeOutMs, 4000);
    expect(decoded.timeline.single.volume, 0.7);
  });

  test('older timeline clips without fade fields remain readable', () {
    final decoded = TimelineClip.fromJson({
      'id': 'old',
      'assetId': 'a1',
      'track': 1,
      'startMs': 0,
      'durationMs': 5000,
      'trimStartMs': 0,
      'volume': 1,
    });
    expect(decoded.fadeInMs, 0);
    expect(decoded.fadeOutMs, 0);
  });
}
