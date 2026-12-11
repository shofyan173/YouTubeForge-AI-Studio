import 'dart:async';
import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_full/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_full/return_code.dart';

import 'render_job_plan_service.dart';

/// Executes FFmpeg locally. It intentionally rejects timeline layouts that
/// this first renderer cannot faithfully compose instead of silently
/// producing a misleading video.
class FfmpegRenderService {
  int? _sessionId;

  Future<String> renderSingleVisualClip(
    RenderJobPlan plan, {
    required String outputPath,
  }) async {
    if (plan.segments.length != 1) {
      throw UnsupportedError(
        'Render awal hanya menerima satu klip visual. '
        'Komposisi multi-klip/audio akan diaktifkan setelah filter timeline diuji.',
      );
    }
    final segment = plan.segments.single;
    if (segment.kind != 'video' && segment.kind != 'image') {
      throw FormatException('Klip utama harus berupa video atau gambar.');
    }
    final source = File(segment.sourcePath);
    if (!await source.exists()) {
      throw FileSystemException('File sumber tidak ditemukan', segment.sourcePath);
    }
    if (outputPath.trim().isEmpty ||
        File(outputPath).absolute.path == source.absolute.path) {
      throw ArgumentError('Lokasi keluaran kosong atau menimpa file sumber.');
    }
    await Directory(File(outputPath).parent.path).create(recursive: true);

    final seconds = (segment.durationMs / 1000).toStringAsFixed(3);
    final start = (segment.sourceStartMs / 1000).toStringAsFixed(3);
    final args = <String>[
      '-y',
      if (segment.kind == 'image') ...['-loop', '1', '-framerate', '${plan.frameRate}'],
      '-ss', start,
      '-i', segment.sourcePath,
      '-t', seconds,
      '-vf',
      'scale=${plan.outputWidth}:${plan.outputHeight}:force_original_aspect_ratio=decrease,'
          'pad=${plan.outputWidth}:${plan.outputHeight}:(ow-iw)/2:(oh-ih)/2,'
          'setsar=1,fps=${plan.frameRate}',
      '-c:v', 'libopenh264',
      '-b:v', _videoBitrate(plan.outputWidth, plan.outputHeight),
      '-pix_fmt', 'yuv420p',
      '-an',
      '-movflags', '+faststart',
      outputPath,
    ];
    final session = await FFmpegKit.executeWithArguments(args);
    _sessionId = session.getSessionId();
    final code = await session.getReturnCode();
    if (ReturnCode.isCancel(code)) {
      throw StateError('Render dibatalkan.');
    }
    if (!ReturnCode.isSuccess(code)) {
      final logs = await session.getOutput();
      throw StateError('FFmpeg gagal membuat video. ${logs ?? ''}');
    }
    final output = File(outputPath);
    if (!await output.exists() || await output.length() == 0) {
      throw StateError('FFmpeg selesai tetapi file keluaran kosong/tidak ditemukan.');
    }
    return outputPath;
  }

  Future<void> cancel() async {
    final id = _sessionId;
    if (id != null) {
      await FFmpegKit.cancel(id);
      _sessionId = null;
    }
  }

  String _videoBitrate(int width, int height) {
    final pixels = width * height;
    if (pixels >= 3840 * 2160) return '35M';
    if (pixels >= 2560 * 1440) return '16M';
    if (pixels >= 1920 * 1080) return '8M';
    if (pixels >= 1280 * 720) return '5M';
    return '2M';
  }
}
