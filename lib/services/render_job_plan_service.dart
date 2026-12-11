import '../domain/studio_project.dart';
import 'render_preflight_service.dart';

/// A deterministic, platform-neutral description of a render operation.
/// Native Android/Windows backends can consume this without changing projects.
class RenderJobPlan {
  const RenderJobPlan({
    required this.projectId,
    required this.outputWidth,
    required this.outputHeight,
    required this.frameRate,
    required this.format,
    required this.quality,
    required this.videoCodec,
    required this.audioCodec,
    required this.durationMs,
    required this.segments,
    required this.subtitles,
  });

  final String projectId, format, quality, videoCodec, audioCodec;
  final int outputWidth, outputHeight, frameRate, durationMs;
  final List<RenderSegment> segments;
  final List<SubtitleCue> subtitles;

  Map<String, Object?> toJson() => {
    'schemaVersion': 1,
    'projectId': projectId,
    'output': {
      'width': outputWidth,
      'height': outputHeight,
      'frameRate': frameRate,
      'format': format,
      'quality': quality,
      'videoCodec': videoCodec,
      'audioCodec': audioCodec,
      'durationMs': durationMs,
    },
    'segments': segments.map((segment) => segment.toJson()).toList(),
    'subtitles': subtitles.map((cue) => cue.toJson()).toList(),
  };
}

class RenderSegment {
  const RenderSegment({
    required this.clipId,
    required this.assetId,
    required this.sourcePath,
    required this.kind,
    required this.track,
    required this.startMs,
    required this.sourceStartMs,
    required this.durationMs,
    required this.volume,
    required this.fadeInMs,
    required this.fadeOutMs,
    this.sceneId,
    this.cameraMotion = 'Diam',
    this.motionIntensity = 0.5,
    this.transition = 'Cut',
  });

  final String clipId, assetId, sourcePath, kind;
  final int track, startMs, sourceStartMs, durationMs, fadeInMs, fadeOutMs;
  final double volume, motionIntensity;
  final String? sceneId;
  final String cameraMotion, transition;

  Map<String, Object?> toJson() => {
    'clipId': clipId,
    'assetId': assetId,
    'sourcePath': sourcePath,
    'kind': kind,
    'track': track,
    'startMs': startMs,
    'sourceStartMs': sourceStartMs,
    'durationMs': durationMs,
    'volume': volume,
    'fadeInMs': fadeInMs,
    'fadeOutMs': fadeOutMs,
    'sceneId': sceneId,
    'cameraMotion': cameraMotion,
    'motionIntensity': motionIntensity,
    'transition': transition,
  };
}

class RenderJobPlanService {
  RenderJobPlanService({RenderPreflightService? preflight})
      : _preflight = preflight ?? RenderPreflightService();

  final RenderPreflightService _preflight;

  RenderJobPlan create(StudioProject project) {
    final check = _preflight.inspect(project);
    if (!check.canRender) {
      throw FormatException(
        'Proyek belum siap untuk dibuatkan rencana render: ${check.errors.join(' ')}',
      );
    }

    final assets = {for (final asset in project.assets) asset.id: asset};
    final scenes = {for (final scene in project.scenes) scene.id: scene};
    final clips = [...project.timeline]
      ..sort((a, b) {
        final trackOrder = a.track.compareTo(b.track);
        if (trackOrder != 0) return trackOrder;
        final startOrder = a.startMs.compareTo(b.startMs);
        return startOrder != 0 ? startOrder : a.id.compareTo(b.id);
      });

    final segments = clips.map((clip) {
      final asset = assets[clip.assetId]!;
      if (asset.path.trim().isEmpty) {
        throw FormatException('Lokasi sumber aset ${asset.name} kosong.');
      }
      return RenderSegment(
        clipId: clip.id,
        assetId: asset.id,
        sourcePath: asset.path,
        kind: asset.kind.name,
        track: clip.track,
        startMs: clip.startMs,
        sourceStartMs: clip.trimStartMs,
        durationMs: clip.durationMs,
        volume: clip.volume,
        fadeInMs: clip.fadeInMs,
        fadeOutMs: clip.fadeOutMs,
        sceneId: clip.sceneId,
        cameraMotion: scenes[clip.sceneId]?.cameraMotion ?? 'Diam',
        motionIntensity: scenes[clip.sceneId]?.motionIntensity ?? 0.5,
        transition: scenes[clip.sceneId]?.transition ?? 'Cut',
      );
    }).toList(growable: false);

    return RenderJobPlan(
      projectId: project.id,
      outputWidth: check.width,
      outputHeight: check.height,
      frameRate: check.frameRate,
      format: project.exportSettings.format,
      quality: project.exportSettings.quality,
      videoCodec: 'H.264',
      audioCodec: 'AAC',
      durationMs: check.durationMs,
      segments: segments,
      subtitles: List.unmodifiable(project.subtitles),
    );
  }
}
