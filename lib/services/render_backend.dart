import 'dart:async';

import 'package:flutter/services.dart';

import 'render_job_plan_service.dart';

/// Lifecycle states emitted by a platform render worker.
enum RenderJobState { queued, preparing, rendering, finalizing, completed, failed, cancelled }

class RenderProgress {
  const RenderProgress({
    required this.state,
    required this.progress,
    this.message = '',
    this.outputPath,
  });

  final RenderJobState state;
  final double progress;
  final String message;
  final String? outputPath;

  factory RenderProgress.fromMap(Map<Object?, Object?> map) {
    final rawState = map['state'] as String? ?? 'rendering';
    final state = RenderJobState.values.firstWhere(
      (value) => value.name == rawState,
      orElse: () => RenderJobState.rendering,
    );
    final rawProgress = (map['progress'] as num?)?.toDouble() ?? 0;
    return RenderProgress(
      state: state,
      progress: rawProgress.clamp(0.0, 1.0).toDouble(),
      message: map['message'] as String? ?? '',
      outputPath: map['outputPath'] as String?,
    );
  }
}

abstract interface class RenderBackend {
  Stream<RenderProgress> get progress;
  Future<String> start(RenderJobPlan plan, {required String outputPath});
  Future<void> cancel();
}

/// Contract adapter for native Android MediaCodec and Windows render workers.
///
/// The native handlers must be registered by each platform before this adapter
/// can render. Missing handlers are reported explicitly; this class never
/// creates a fake output file or reports a render as successful.
class PlatformRenderBackend implements RenderBackend {
  PlatformRenderBackend({
    MethodChannel methodChannel = const MethodChannel('youtube_forge/render'),
    EventChannel eventChannel = const EventChannel('youtube_forge/render_events'),
  }) : _methods = methodChannel,
       _events = eventChannel;

  final MethodChannel _methods;
  final EventChannel _events;

  @override
  Stream<RenderProgress> get progress => _events.receiveBroadcastStream().map(
    (event) => RenderProgress.fromMap(Map<Object?, Object?>.from(event as Map)),
  );

  @override
  Future<String> start(RenderJobPlan plan, {required String outputPath}) async {
    if (outputPath.trim().isEmpty) {
      throw ArgumentError.value(outputPath, 'outputPath', 'Lokasi keluaran wajib diisi.');
    }
    try {
      final result = await _methods.invokeMapMethod<String, Object?>(
        'startRender',
        <String, Object?>{
          'plan': plan.toJson(),
          'outputPath': outputPath,
        },
      );
      final path = result?['outputPath'] as String?;
      if (path == null || path.trim().isEmpty) {
        throw const PlatformException(
          code: 'INVALID_RENDER_RESPONSE',
          message: 'Mesin render tidak mengembalikan lokasi file keluaran.',
        );
      }
      return path;
    } on MissingPluginException {
      throw StateError(
        'Backend render native belum terpasang pada platform ini. '
        'Belum ada video yang dibuat.',
      );
    }
  }

  @override
  Future<void> cancel() async {
    try {
      await _methods.invokeMethod<void>('cancelRender');
    } on MissingPluginException {
      throw StateError('Backend render native belum terpasang; tidak ada pekerjaan render yang berjalan.');
    }
  }
}
