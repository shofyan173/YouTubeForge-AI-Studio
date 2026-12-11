import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/domain/studio_project.dart';
import 'package:youtube_forge_ai_studio/services/subtitle_srt_encoder.dart';

void main() {
  test('encodes cues with real SRT line breaks and normalized text lines', () {
    final cues = [
      const SubtitleCue(id: 'one', startMs: 0, endMs: 1250, text: 'Halo\r\nDunia'),
      const SubtitleCue(id: 'two', startMs: 2000, endMs: 3500, text: 'Sampai jumpa'),
    ];

    expect(
      SubtitleSrtEncoder.encode(cues),
      '1\n00:00:00,000 --> 00:00:01,250\nHalo\nDunia\n\n'
      '2\n00:00:02,000 --> 00:00:03,500\nSampai jumpa',
    );
  });
}
