import '../domain/studio_project.dart';

/// Encodes subtitle cues as UTF-8 SubRip text.
class SubtitleSrtEncoder {
  static String encode(List<SubtitleCue> cues) {
    String stamp(int ms) {
      final hours = ms ~/ 3600000;
      final minutes = (ms % 3600000) ~/ 60000;
      final seconds = (ms % 60000) ~/ 1000;
      final millis = ms % 1000;
      return '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')},'
          '${millis.toString().padLeft(3, '0')}';
    }

    return cues.asMap().entries.map((entry) {
      final cue = entry.value;
      final safeText = cue.text
          .replaceAll('\r\n', '\n')
          .replaceAll('\r', '\n');
      return '${entry.key + 1}\n'
          '${stamp(cue.startMs)} --> ${stamp(cue.endMs)}\n'
          '$safeText';
    }).join('\n\n');
  }
}
