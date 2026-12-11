import '../domain/studio_project.dart';

class RenderPreflightResult {
  const RenderPreflightResult({
    required this.width,
    required this.height,
    required this.frameRate,
    required this.durationMs,
    required this.videoClipCount,
    required this.audioClipCount,
    required this.errors,
    required this.warnings,
  });

  final int width, height, frameRate, durationMs;
  final int videoClipCount, audioClipCount;
  final List<String> errors, warnings;
  bool get canRender => errors.isEmpty;
}

class RenderPreflightService {
  RenderPreflightResult inspect(StudioProject project) {
    final settings = project.exportSettings;
    final baseHeight = switch (settings.resolution) {
      StudioResolution.p480 => 480,
      StudioResolution.p720 => 720,
      StudioResolution.p1080 => 1080,
      StudioResolution.p1440 => 1440,
      StudioResolution.p2160 => 2160,
    };
    final dimensions = switch (settings.aspectRatio) {
      StudioAspectRatio.landscape16x9 => (_even(baseHeight * 16 / 9), baseHeight),
      StudioAspectRatio.portrait9x16 => (_even(baseHeight * 9 / 16), baseHeight),
      StudioAspectRatio.square1x1 => (baseHeight, baseHeight),
    };
    final errors = <String>[];
    final warnings = <String>[];
    if (project.timeline.isEmpty) errors.add('Timeline masih kosong.');
    if (settings.frameRate < 1 || settings.frameRate > 120) {
      errors.add('Frame rate harus berada pada rentang 1–120 FPS.');
    }
    if (settings.format != 'MP4') {
      errors.add('Renderer saat ini hanya mendukung format MP4. Format ${settings.format} belum didukung.');
    }

    final assetsById = <String, MediaAsset>{};
    for (final asset in project.assets) {
      if (asset.id.trim().isEmpty) {
        errors.add('Setiap aset harus memiliki ID yang tidak kosong.');
      } else if (assetsById.containsKey(asset.id)) {
        errors.add('ID aset duplikat: ${asset.id}.');
      } else {
        assetsById[asset.id] = asset;
      }
      if (asset.path.trim().isEmpty) {
        errors.add('Aset ${asset.name} tidak memiliki lokasi file.');
      }
    }
    final clipIds = <String>{};
    var videoCount = 0;
    var audioCount = 0;
    var durationMs = 0;
    for (final clip in project.timeline) {
      if (clip.id.trim().isEmpty || !clipIds.add(clip.id)) {
        errors.add('Setiap klip harus memiliki ID unik dan tidak kosong (ID: ${clip.id}).');
      }
      final asset = assetsById[clip.assetId];
      if (asset == null) {
        errors.add('Klip ${clip.id} merujuk aset yang tidak ditemukan.');
        continue;
      }
      if (clip.track < 0 || clip.track > 5) {
        errors.add('Track klip ${clip.id} harus berada pada rentang 0–5 (track 1–6 di antarmuka).');
      }
      if (clip.startMs < 0 || clip.durationMs <= 0 || clip.trimStartMs < 0) {
        errors.add('Klip ${clip.id} memiliki posisi, trim, atau durasi tidak valid.');
      }
      if (clip.fadeInMs < 0 || clip.fadeOutMs < 0 ||
          clip.fadeInMs > clip.durationMs || clip.fadeOutMs > clip.durationMs) {
        errors.add('Fade klip ${clip.id} tidak boleh negatif atau melebihi durasi klip.');
      }
      if (!clip.volume.isFinite || clip.volume < 0 || clip.volume > 1) {
        errors.add('Volume klip ${clip.id} harus berada pada rentang 0–100%.');
      }
      if (asset.kind == MediaKind.video || asset.kind == MediaKind.image) {
        videoCount++;
      } else if (asset.kind == MediaKind.audio || asset.kind == MediaKind.voiceover) {
        audioCount++;
      } else {
        errors.add('Jenis aset ${asset.name} belum dapat diproses di timeline.');
      }
      final end = clip.startMs + clip.durationMs;
      if (end > durationMs) durationMs = end;
      if (asset.durationMs > 0 &&
          clip.trimStartMs + clip.durationMs > asset.durationMs &&
          asset.kind != MediaKind.image) {
        warnings.add('Klip ${asset.name} melewati durasi sumber; perlu dipangkas atau ditangani mesin render.');
      }
    }
    if (videoCount == 0) errors.add('Tambahkan setidaknya satu klip video atau gambar.');
    if (audioCount == 0) warnings.add('Belum ada audio/voice-over pada timeline.');
    if (durationMs > 60 * 60 * 1000) {
      warnings.add('Durasi melebihi 60 menit; kebutuhan ruang dan waktu render akan lebih besar.');
    }
    if (settings.resolution == StudioResolution.p2160) {
      warnings.add('Ekspor 4K memerlukan perangkat, memori, dan codec yang mendukung.');
    }
    return RenderPreflightResult(
      width: dimensions.$1,
      height: dimensions.$2,
      frameRate: settings.frameRate,
      durationMs: durationMs,
      videoClipCount: videoCount,
      audioClipCount: audioCount,
      errors: errors,
      warnings: warnings,
    );
  }

  int _even(double value) {
    final rounded = value.round();
    return rounded.isEven ? rounded : rounded + 1;
  }
}
