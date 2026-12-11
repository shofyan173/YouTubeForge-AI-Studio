import 'dart:convert';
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

  test('timeline scene link round-trips and legacy clips default to no scene', () {
    final now = DateTime.utc(2026, 12, 11);
    final linked = StudioProject(
      id: 'project_2',
      title: 'Scene link',
      createdAt: now,
      updatedAt: now,
      assets: const [MediaAsset(id: 'a1', name: 'clip.mp4', path: '/media/clip.mp4', kind: MediaKind.video)],
      scenes: const [StoryScene(id: 'scene-1', title: 'Adegan satu')],
      timeline: const [TimelineClip(id: 'clip-1', assetId: 'a1', track: 0, startMs: 0, durationMs: 4000, sceneId: 'scene-1')],
    );
    final restored = StudioProject.decode(linked.encode());
    expect(restored.timeline.single.sceneId, 'scene-1');

    final legacyJson = jsonDecode(linked.encode()) as Map<String, dynamic>;
    final legacyClip = legacyJson['timeline'][0] as Map<String, dynamic>;
    legacyClip.remove('sceneId');
    final legacyRestored = StudioProject.decode(jsonEncode(legacyJson));
    expect(legacyRestored.timeline.single.sceneId, isNull);
  });
  test('rejects unknown project schema', () {
    expect(() => StudioProject.decode('{"schemaVersion":99}'), throwsFormatException);
  });
}
