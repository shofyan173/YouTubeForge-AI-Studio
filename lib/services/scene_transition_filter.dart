/// Creates conservative FFmpeg alpha transitions for incoming visual clips.
class SceneTransitionFilter {
  static String? build({
    required String transition,
    required int durationMs,
    int transitionDurationMs = 500,
  }) {
    if (transition == 'Cut' || durationMs <= 0) return null;
    if (!['Fade', 'Dissolve'].contains(transition)) return null;
    final fadeMs = transitionDurationMs.clamp(1, durationMs ~/ 2);
    if (fadeMs <= 0) return null;
    final seconds = (fadeMs / 1000).toStringAsFixed(3);
    return 'format=yuva420p,fade=t=in:st=0:d=$seconds:alpha=1,format=yuv420p';
  }
}
