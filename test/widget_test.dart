import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/main.dart';

void main() {
  testWidgets('shows the autonomous video generation home screen', (tester) async {
    await tester.pumpWidget(const YouTubeForgeApp());
    expect(find.text('YouTubeForge AI'), findsOneWidget);
    expect(find.text('Judul / ide konten'), findsOneWidget);
    expect(find.text('Resolusi'), findsOneWidget);
    expect(find.text('Ukuran layar'), findsOneWidget);
    expect(find.text('Generate Video'), findsOneWidget);
    expect(find.text('14 ruang kerja produksi konten'), findsNothing);
  });
}
