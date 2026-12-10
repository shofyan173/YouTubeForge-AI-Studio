import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../domain/studio_project.dart';

class MediaImportService {
  Future<List<MediaAsset>> pickAndImport(String projectId) async {
    final selection = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.media,
      withData: false,
    );
    if (selection == null || selection.files.isEmpty) return const [];

    final root = await getApplicationSupportDirectory();
    final safeId = projectId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final destination = Directory(
      '${root.path}${Platform.pathSeparator}YouTubeForge'
      '${Platform.pathSeparator}Projects${Platform.pathSeparator}'
      '$safeId${Platform.pathSeparator}media',
    );
    await destination.create(recursive: true);

    final imported = <MediaAsset>[];
    for (final picked in selection.files) {
      final sourcePath = picked.path;
      if (sourcePath == null || sourcePath.isEmpty) {
        throw FileSystemException('Lokasi file tidak tersedia: ${picked.name}');
      }
      final source = File(sourcePath);
      if (!await source.exists()) {
        throw FileSystemException('File sumber tidak ditemukan.', sourcePath);
      }
      final extension = _extension(picked.name);
      final id = 'asset_${DateTime.now().microsecondsSinceEpoch}_${imported.length}';
      final safeName = picked.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final target = File(
        '${destination.path}${Platform.pathSeparator}${id}_$safeName',
      );
      await source.copy(target.path);
      imported.add(MediaAsset(
        id: id,
        name: picked.name,
        path: target.path,
        kind: _kind(extension),
        note: 'Diimpor dari perangkat; file asli tidak diubah.',
      ));
    }
    return imported;
  }

  String _extension(String name) {
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  }

  MediaKind _kind(String extension) {
    const video = {'mp4', 'mov', 'm4v', 'mkv', 'webm', 'avi'};
    const audio = {'mp3', 'wav', 'm4a', 'aac', 'flac', 'ogg', 'opus'};
    if (video.contains(extension)) return MediaKind.video;
    if (audio.contains(extension)) return MediaKind.audio;
    return MediaKind.image;
  }
}
