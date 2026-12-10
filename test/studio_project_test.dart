import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/domain/studio_project.dart';

void main() {
  test('project round-trips through versioned JSON', () {
    final now = DateTime.utc(2026, 12, 11);
    final project = StudioProject(id: 'project_1', title: 'Video pertama', createdAt: now, updatedAt: now, topic: 'Belajar Flutter', script: 'Pembukaan\\nIsi\\nPenutup', assets: const [MediaAsset(id: 'a1', name: 'clip.mp4', path: '/media/clip.mp4', kind: MediaKind.video, durationMs: 12000)], scenes: const [StoryScene(id: 's1', title: 'Pembukaan', durationSeconds: 8)], timeline: const [TimelineClip(id: 't1', assetId: 'a1', track: 0, startMs: 0, durationMs: 8000)]);
    final restored = StudioProject.decode(project.encode());
    expect(restored.id, project.id);
    expect(restored.script, project.script);
    expect(restored.assets.single.kind, MediaKind.video);
    expect(restored.scenes.single.title, 'Pembukaan');
    expect(restored.timeline.single.durationMs, 8000);
  });
  test('rejects unknown project schema', () {
    expect(() => StudioProject.decode('{"schemaVersion":99}'), throwsFormatException);
  });
}
