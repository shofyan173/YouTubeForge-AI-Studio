import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/main.dart';

void main() {
  testWidgets('shows the YouTubeForge studio and module entry points', (tester) async {
    await tester.pumpWidget(const YouTubeForgeApp());

    expect(find.text('YouTubeForge'), findsOneWidget);
    expect(find.text('AI STUDIO'), findsOneWidget);
    expect(find.text('AI Script Studio'), findsOneWidget);
    expect(find.text('Character Studio'), findsOneWidget);
    expect(find.text('Product Advertisement'), findsOneWidget);
  });
}
