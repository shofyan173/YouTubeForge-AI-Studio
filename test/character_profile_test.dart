import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_forge_ai_studio/domain/studio_project.dart';

void main() {
  test('character profile persists with project and reference assets', () {
    final now = DateTime.utc(2026, 12, 11);
    final project = StudioProject(
      id: 'p-character',
      title: 'Character test',
      createdAt: now,
      updatedAt: now,
      assets: const [
        MediaAsset(id: 'photo-1', name: 'ref.jpg', path: '/ref.jpg', kind: MediaKind.image),
      ],
      characters: const [
        CharacterProfile(
          id: 'char-1',
          name: 'Alya',
          description: 'Rambut hitam, jaket biru',
          genderPresentation: 'Perempuan',
          visualStyle: 'Realistis',
          referenceAssetIds: ['photo-1'],
          approved: true,
        ),
      ],
    );
    final restored = StudioProject.decode(project.encode());
    expect(restored.characters.single.name, 'Alya');
    expect(restored.characters.single.referenceAssetIds, ['photo-1']);
    expect(restored.characters.single.approved, isTrue);
  });

  test('old projects without character library remain readable', () {
    final now = DateTime.utc(2026, 12, 11).toIso8601String();
    final decoded = StudioProject.decode('{"schemaVersion":1,"id":"old","title":"Old","createdAt":"$now","updatedAt":"$now","aspectRatio":"landscape16x9","resolution":"p1080"}');
    expect(decoded.characters, isEmpty);
  });
}
