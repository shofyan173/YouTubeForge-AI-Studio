import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/services/ffmpeg_filter_path.dart';

void main() {
  group('FfmpegFilterPath.escape', () {
    test('normalizes Windows separators and escapes drive colon', () {
      expect(
        FfmpegFilterPath.escape(r"C:\Users\Demo\AppData\Temp\captions.srt"),
        r"C\:/Users/Demo/AppData/Temp/captions.srt",
      );
    });

    test('escapes filter syntax characters in paths', () {
      expect(
        FfmpegFilterPath.escape("/tmp/user's,[draft].srt"),
        r"/tmp/user\'s\,\[draft\].srt",
      );
    });
  });
}
