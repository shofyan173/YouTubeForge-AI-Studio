import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/domain/studio_project.dart';
import 'package:youtube_forge_ai_studio/services/render_job_plan_service.dart';

void main() {
  final now = DateTime.utc(2026, 12, 11);

  StudioProject sample({
    List<TimelineClip> clips = const [],
    List<SubtitleCue> subtitles = const [],
    List<StoryScene> scenes = const [],
  }) => StudioProject(
    id: 'project-1',
    title: 'Render plan',
    createdAt: now,
    updatedAt: now,
    assets: const [
      MediaAsset(id: 'video', name: 'scene.mp4', path: '/media/scene.mp4', kind: MediaKind.video, durationMs: 30000),
      MediaAsset(id: 'music', name: 'music.mp3', path: '/media/music.mp3', kind: MediaKind.audio, durationMs: 30000),
    ],
    timeline: clips,
    scenes: scenes,
    subtitles: subtitles,
  );

  test('creates deterministic plan with sorted video and audio segments', () {
    final project = sample(
      clips: const [
        TimelineClip(id: 'audio-1', assetId: 'music', track: 1, startMs: 500, durationMs: 20000, volume: 0.6, fadeInMs: 1000, fadeOutMs: 2000),
        TimelineClip(id: 'video-2', assetId: 'video', track: 0, startMs: 10000, durationMs: 5000, trimStartMs: 3000),
        TimelineClip(id: 'video-1', assetId: 'video', track: 0, startMs: 0, durationMs: 8000),
      ],
      subtitles: const [
        SubtitleCue(id: 'sub-1', startMs: 1000, endMs: 2500, text: 'Halo'),
      ],
    );

    final plan = RenderJobPlanService().create(project);
    expect(plan.outputWidth, 1920);
    expect(plan.outputHeight, 1080);
    expect(plan.frameRate, 30);
    // The audio starts at 500 ms and lasts 20 seconds.
    expect(plan.durationMs, 20500);
    expect(plan.segments.map((s) => s.clipId), ['video-1', 'video-2', 'audio-1']);
    expect(plan.segments.last.volume, 0.6);
    expect(plan.segments.last.fadeInMs, 1000);
    expect(plan.segments[1].sourceStartMs, 3000);
    expect(plan.subtitles.single.text, 'Halo');
    expect(plan.toJson()['schemaVersion'], 1);
  });

  test('carries Motion Studio settings from the exact linked scene', () {
    final project = sample(
      scenes: const [
        StoryScene(id: 'scene-a', title: 'Pembuka', cameraMotion: 'Zoom in', motionIntensity: 0.8, transition: 'Fade'),
        StoryScene(id: 'scene-b', title: 'Penutup', cameraMotion: 'Pan kiri', motionIntensity: 0.3, transition: 'Dissolve'),
      ],
      clips: const [
        TimelineClip(id: 'linked', assetId: 'video', track: 0, startMs: 0, durationMs: 5000, sceneId: 'scene-b'),
        TimelineClip(id: 'unlinked', assetId: 'video', track: 0, startMs: 5000, durationMs: 5000),
        TimelineClip(id: 'stale', assetId: 'video', track: 0, startMs: 10000, durationMs: 5000, sceneId: 'missing-scene'),
      ],
    );

    final plan = RenderJobPlanService().create(project);
    final linked = plan.segments.firstWhere((s) => s.clipId == 'linked');
    expect(linked.sceneId, 'scene-b');
    expect(linked.cameraMotion, 'Pan kiri');
    expect(linked.motionIntensity, 0.3);
    expect(linked.transition, 'Dissolve');

    final unlinked = plan.segments.firstWhere((s) => s.clipId == 'unlinked');
    expect(unlinked.cameraMotion, 'Diam');
    expect(unlinked.motionIntensity, 0.5);
    expect(unlinked.transition, 'Cut');

    final stale = plan.segments.firstWhere((s) => s.clipId == 'stale');
    expect(stale.sceneId, 'missing-scene');
    expect(stale.cameraMotion, 'Diam');
    expect(stale.transition, 'Cut');
  });

  test('refuses invalid project before generating a plan', () {
    expect(
      () => RenderJobPlanService().create(sample()),
      throwsA(isA<FormatException>()),
    );
  });

  test('refuses assets without a source path', () {
    final project = sample(
      clips: const [
        TimelineClip(id: 'clip', assetId: 'video', track: 0, startMs: 0, durationMs: 1000),
      ],
    ).copyWith(
      assets: const [
        MediaAsset(id: 'video', name: 'missing.mp4', path: ' ', kind: MediaKind.video),
      ],
    );
    expect(
      () => RenderJobPlanService().create(project),
      throwsA(isA<FormatException>()),
    );
  });
}
