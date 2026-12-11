import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/services/scene_transition_filter.dart';

void main() {
  test('Cut keeps the clip unchanged', () {
    expect(SceneTransitionFilter.build(transition: 'Cut', durationMs: 4000), isNull);
  });

  test('Fade and dissolve create alpha fade-in filters', () {
    for (final transition in ['Fade', 'Dissolve']) {
      final filter = SceneTransitionFilter.build(transition: transition, durationMs: 4000)!;
      expect(filter, contains('format=yuva420p'));
      expect(filter, contains('fade=t=in:st=0:d=0.500:alpha=1'));
    }
  });

  test('transition duration is capped to half of short clips', () {
    final filter = SceneTransitionFilter.build(transition: 'Fade', durationMs: 600)!;
    expect(filter, contains('d=0.300'));
  });

  test('unsupported transitions are not silently mapped to another effect', () {
    expect(SceneTransitionFilter.build(transition: 'Wipe kiri', durationMs: 4000), isNull);
    expect(SceneTransitionFilter.build(transition: 'Slide', durationMs: 4000), isNull);
  });
}
