import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/main.dart';

void main() {
  testWidgets('shows the YouTubeForge studio and module entry points', (tester) async {
    await tester.view.setPhysicalSize(const Size(1200, 1000));
    await tester.view.setDevicePixelRatio(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const YouTubeForgeApp());

    expect(find.text('YouTubeForge'), findsOneWidget);
    expect(find.text('AI STUDIO'), findsOneWidget);
    expect(find.text('AI Script Studio'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Character Studio'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Character Studio'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Product Advertisement'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Product Advertisement'), findsOneWidget);
  });
}
