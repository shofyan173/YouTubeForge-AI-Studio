/// Escapes a filesystem path for use as an FFmpeg filter option value.
class FfmpegFilterPath {
  static String escape(String path) => path
      .replaceAll('\\', '/')
      .replaceAll(':', r'\:')
      .replaceAll("'", r"\'")
      .replaceAll(',', r'\,')
      .replaceAll('[', r'\[')
      .replaceAll(']', r'\]');
}
