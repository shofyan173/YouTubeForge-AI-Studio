import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/domain/studio_project.dart';
import 'package:youtube_forge_ai_studio/services/subtitle_service.dart';

void main() {
  const service = SubtitleService();

  test('parses SRT cues into milliseconds', () {
    final cues = service.parseSrt('''1
00:00:01,250 --> 00:00:03,500
Halo dunia

2
00:01:02,000 --> 00:01:04,000
Baris kedua''');
    expect(cues, hasLength(2));
    expect(cues.first.startMs, 1250);
    expect(cues.first.endMs, 3500);
    expect(cues.last.startMs, 62000);
  });

  test('round trips subtitle cues through SRT', () {
    const cues = [
      SubtitleCue(id: 'a', startMs: 1000, endMs: 2500, text: 'Teks pertama'),
      SubtitleCue(id: 'b', startMs: 4000, endMs: 5500, text: 'Teks kedua'),
    ];
    final encoded = service.toSrt(cues);
    final decoded = service.parseSrt(encoded);
    expect(decoded.map((e) => e.text).toList(), ['Teks pertama', 'Teks kedua']);
    expect(decoded.map((e) => e.startMs).toList(), [1000, 4000]);
  });

  test('rejects invalid timestamps and empty cue text', () {
    expect(
      () => service.parseSrt('1\n00:00:04,000 --> 00:00:02,000\nSalah'),
      throwsFormatException,
    );
    expect(
      () => service.parseSrt('1\n00:00:01,000 --> 00:00:02,000\n'),
      throwsFormatException,
    );
  });
}
