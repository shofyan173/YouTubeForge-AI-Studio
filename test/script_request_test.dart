import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/services/script_generation_service.dart';

void main() {
  test('script prompt contains request settings and anti-fabrication rules', () {
    const request = ScriptRequest(topic: 'Sejarah teknologi kamera', language: 'Indonesia', durationMinutes: 8, audience: 'umum', style: 'dokumenter');
    final prompt = request.toPrompt();
    expect(prompt, contains('Sejarah teknologi kamera'));
    expect(prompt, contains('8 menit'));
    expect(prompt, contains('Jangan mengarang'));
    expect(prompt, contains('sumber tepercaya'));
  });
}
