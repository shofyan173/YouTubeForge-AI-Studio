import 'dart:io';
import 'package:ffmpeg_kit_flutter_new_full/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_full/return_code.dart';
import 'render_job_plan_service.dart';
import 'camera_motion_filter.dart';
import 'scene_transition_filter.dart';
import 'subtitle_srt_encoder.dart';

/// Local multi-clip renderer with independent source trims and audio mixing.
class FfmpegRenderService {
  int? _sessionId;
  bool _isRendering = false;

  Future<String> renderTimeline(RenderJobPlan plan, {required String outputPath}) async {
    if (plan.format != 'MP4') throw UnsupportedError('Renderer saat ini hanya menghasilkan MP4.');
    final visuals = plan.segments.where((s) => s.kind == 'video' || s.kind == 'image').toList();
    final audios = plan.segments.where((s) => s.kind == 'audio' || s.kind == 'voiceover').toList();
    if (visuals.isEmpty || plan.durationMs <= 0) throw FormatException('Timeline visual atau durasi tidak valid.');

    final sourcePaths = <String>{};
    for (final s in plan.segments) {
      final file = File(s.sourcePath);
      if (!await file.exists()) throw FileSystemException('File sumber tidak ditemukan', s.sourcePath);
      if (s.startMs < 0 || s.sourceStartMs < 0 || s.durationMs <= 0) throw FormatException('Posisi, trim, atau durasi klip ${s.clipId} tidak valid.');
      sourcePaths.add(file.absolute.path);
    }
    if (outputPath.trim().isEmpty || sourcePaths.contains(File(outputPath).absolute.path)) {
      throw ArgumentError('Lokasi keluaran kosong atau menimpa file sumber.');
    }
    await Directory(File(outputPath).parent.path).create(recursive: true);

    final args = <String>['-y'];
    final indices = <String, int>{};
    for (var i = 0; i < plan.segments.length; i++) {
      final s = plan.segments[i];
      if (!['video', 'image', 'audio', 'voiceover'].contains(s.kind)) {
        throw UnsupportedError('Jenis klip ${s.kind} belum didukung.');
      }
      indices[s.clipId] = i;
      if (s.kind == 'image') {
        args.addAll(['-loop', '1', '-framerate', '${plan.frameRate}', '-i', s.sourcePath]);
      } else {
        args.addAll(['-ss', (s.sourceStartMs / 1000).toStringAsFixed(3),
          '-t', (s.durationMs / 1000).toStringAsFixed(3), '-i', s.sourcePath]);
      }
    }

    Directory? subtitleTempDir;
    final filters = <String>[];
    final w = plan.outputWidth, h = plan.outputHeight;
    filters.add('color=c=black:s=${w}x${h}:r=${plan.frameRate}:d=${(plan.durationMs / 1000).toStringAsFixed(3)}[base0]');
    var base = 'base0';
    for (var i = 0; i < visuals.length; i++) {
      final s = visuals[i];
      final input = indices[s.clipId]!;
      final start = (s.startMs / 1000).toStringAsFixed(3);
      final end = ((s.startMs + s.durationMs) / 1000).toStringAsFixed(3);
      final label = 'visual$i', next = 'base${i + 1}';
      final visualChain = <String>[
        'trim=duration=${(s.durationMs / 1000).toStringAsFixed(3)}',
        'setpts=PTS-STARTPTS',
        'scale=$w:$h:force_original_aspect_ratio=decrease',
        'pad=$w:$h:(ow-iw)/2:(oh-ih)/2',
        'setsar=1',
        'fps=${plan.frameRate}',
        'format=yuv420p',
      ];
      final cameraMotion = CameraMotionFilter.build(
        motion: s.cameraMotion,
        intensity: s.motionIntensity,
        width: w,
        height: h,
        frameRate: plan.frameRate,
        durationMs: s.durationMs,
      );
      if (cameraMotion != null) visualChain.add(cameraMotion);
      final transition = SceneTransitionFilter.build(
        transition: s.transition,
        durationMs: s.durationMs,
      );
      if (transition != null) visualChain.add(transition);
      filters.add('[$input:v:0]${visualChain.join(',')}[$label]');
      filters.add('[$base][$label]overlay=0:0:eof_action=pass:shortest=0:'
        "enable='between(t,$start,$end)'[$next]");
      base = next;
    }

    if (plan.subtitles.isNotEmpty) {
      final cues = [...plan.subtitles]
        ..sort((a, b) => a.startMs.compareTo(b.startMs));
      for (final cue in cues) {
        if (cue.startMs < 0 || cue.endMs <= cue.startMs || cue.text.trim().isEmpty) {
          throw FormatException('Data subtitle ${cue.id} tidak valid.');
        }
      }
      subtitleTempDir = await Directory.systemTemp.createTemp('youtubeforge_subtitles_');
      final subtitleFile = File('${subtitleTempDir.path}${Platform.pathSeparator}captions.srt');
      await subtitleFile.writeAsString(SubtitleSrtEncoder.encode(cues), flush: true);
      final filterPath = subtitleFile.absolute.path
          .replaceAll('\\', '/')
          .replaceAll(':', r'\\:')
          .replaceAll("'", r"\\'")
          .replaceAll(',', r'\\,')
          .replaceAll('[', r'\\[')
          .replaceAll(']', r'\\]');
      filters.add('[$base]subtitles=filename=$filterPath:charenc=UTF-8[subtitled]');
      base = 'subtitled';
    }

    final audioLabels = <String>[];
    for (var i = 0; i < audios.length; i++) {
      final s = audios[i], input = indices[audios[i].clipId]!;
      final label = 'audio$i';
      final parts = <String>[
        'atrim=duration=${(s.durationMs / 1000).toStringAsFixed(3)}',
        'asetpts=PTS-STARTPTS',
        'volume=${s.volume.toStringAsFixed(4)}',
      ];
      if (s.fadeInMs > 0) parts.add('afade=t=in:st=0:d=${(s.fadeInMs / 1000).toStringAsFixed(3)}');
      if (s.fadeOutMs > 0) {
        final fadeStart = (s.durationMs - s.fadeOutMs) / 1000;
        parts.add('afade=t=out:st=${fadeStart.toStringAsFixed(3)}:d=${(s.fadeOutMs / 1000).toStringAsFixed(3)}');
      }
      parts.add('adelay=${s.startMs}|${s.startMs}');
      filters.add('[$input:a:0]${parts.join(',')}[$label]');
      audioLabels.add('[$label]');
    }

    if (audioLabels.length > 1) {
      filters.add('${audioLabels.join()}amix=inputs=${audioLabels.length}:duration=longest:normalize=0[aout]');
    }
    args.addAll(['-filter_complex', filters.join(';'), '-map', '[$base]']);
    if (audioLabels.length == 1) {
      args.addAll(['-map', audioLabels.single]);
      args.addAll(['-c:a', 'aac', '-b:a', '192k']);
    } else if (audioLabels.length > 1) {
      args.addAll(['-map', '[aout]', '-c:a', 'aac', '-b:a', '192k']);
    } else {
      args.add('-an');
    }
    args.addAll([
      '-t', (plan.durationMs / 1000).toStringAsFixed(3),
      '-c:v', 'libopenh264', '-b:v', _videoBitrate(w, h, plan.quality),
      '-pix_fmt', 'yuv420p', '-r', '${plan.frameRate}',
      '-movflags', '+faststart', outputPath,
    ]);

    if (_isRendering) throw StateError('Render lain masih berjalan.');
    _isRendering = true;
    try {
      final session = await FFmpegKit.executeWithArguments(args);
      _sessionId = session.getSessionId();
      final code = await session.getReturnCode();
      _sessionId = null;
      if (ReturnCode.isCancel(code)) throw StateError('Render dibatalkan.');
      if (!ReturnCode.isSuccess(code)) {
        final logs = await session.getOutput();
        throw StateError('FFmpeg gagal membuat video. ${logs ?? ''}');
      }
      final output = File(outputPath);
      if (!await output.exists() || await output.length() == 0) {
        throw StateError('FFmpeg selesai tetapi file keluaran kosong/tidak ditemukan.');
      }
      return outputPath;
    } finally {
      _sessionId = null;
      _isRendering = false;
      if (subtitleTempDir != null && await subtitleTempDir.exists()) {
        await subtitleTempDir.delete(recursive: true);
      }
    }
  }

  Future<String> renderSingleVisualClip(RenderJobPlan plan, {required String outputPath}) =>
      renderTimeline(plan, outputPath: outputPath);

  Future<void> cancel() async {
    // The FFmpeg session ID is only available after executeWithArguments returns.
    // Allow cancellation during that await by tracking the active execution itself.
    if (!_isRendering) return;
    await FFmpegKit.cancel();
    _sessionId = null;
  }


  String _videoBitrate(int width, int height, String quality) {
    final pixels = width * height;
    final base = pixels >= 3840 * 2160 ? 35.0
        : pixels >= 2560 * 1440 ? 16.0
        : pixels >= 1920 * 1080 ? 8.0
        : pixels >= 1280 * 720 ? 5.0 : 2.0;
    final multiplier = switch (quality) {
      'Standar' => 0.70,
      'Maksimum' => 1.50,
      _ => 1.0,
    };
    return '${(base * multiplier).round()}M';
  }
}
