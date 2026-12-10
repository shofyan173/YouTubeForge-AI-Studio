import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/main.dart';

void main() {
  testWidgets('shows the YouTubeForge studio and module entry points', (tester) async {
    await tester.pumpWidget(const YouTubeForgeApp());

    expect(find.text('YouTubeForge'), findsOneWidget);
    expect(find.text('AI STUDIO'), findsOneWidget);
    expect(find.text('AI Script Studio'), findsOneWidget);

    final scrollable = find.descendant(
      of: find.byType(SingleChildScrollView),
      matching: find.byType(Scrollable),
    );

    await tester.scrollUntilVisible(
      find.text('Character Studio'),
      300,
      scrollable: scrollable.first,
    );
    expect(find.text('Character Studio'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Product Advertisement'),
      300,
      scrollable: scrollable.first,
    );
    expect(find.text('Product Advertisement'), findsOneWidget);
  });
}
