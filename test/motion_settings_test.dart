import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/domain/studio_project.dart';

void main() {
  test('motion settings persist on storyboard scenes', () {
    final now = DateTime.utc(2026, 12, 11);
    final project = StudioProject(
      id: 'motion-project',
      title: 'Motion test',
      createdAt: now,
      updatedAt: now,
      scenes: const [
        StoryScene(
          id: 'scene-1',
          title: 'Opening',
          cameraMotion: 'Dolly in',
          motionIntensity: 0.8,
          transition: 'Dissolve',
        ),
      ],
    );

    final restored = StudioProject.decode(project.encode());
    final scene = restored.scenes.single;
    expect(scene.cameraMotion, 'Dolly in');
    expect(scene.motionIntensity, 0.8);
    expect(scene.transition, 'Dissolve');
  });

  test('older scenes receive safe default motion settings', () {
    final scene = StoryScene.fromJson({
      'id': 'old-scene',
      'title': 'Legacy scene',
    });
    expect(scene.cameraMotion, 'Diam');
    expect(scene.motionIntensity, 0.5);
    expect(scene.transition, 'Cut');
  });
}
