import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/studio_project.dart';

class MediaImportService {
  static const _videoExtensions = {'mp4', 'mov', 'm4v', 'mkv', 'webm', 'avi'};
  static const _audioExtensions = {'mp3', 'wav', 'm4a', 'aac', 'flac', 'ogg', 'opus'};
  static const _imageExtensions = {'jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp', 'heic', 'heif'};

  /// Classifies only explicitly supported formats; unknown files are never
  /// silently mislabeled as images.
  static MediaKind? classifyExtension(String extension) {
    final normalized = extension.toLowerCase().replaceFirst('.', '');
    if (_videoExtensions.contains(normalized)) return MediaKind.video;
    if (_audioExtensions.contains(normalized)) return MediaKind.audio;
    if (_imageExtensions.contains(normalized)) return MediaKind.image;
    return null;
  }

  Future<List<MediaAsset>> pickAndImport(String projectId) async {
    final selection = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.media,
      withData: false,
    );
    if (selection == null || selection.files.isEmpty) return const [];

    // Validate the whole selection before copying any files.
    final prepared = <({PlatformFile picked, String sourcePath, MediaKind kind})>[];
    for (final picked in selection.files) {
      final sourcePath = picked.path;
      if (sourcePath == null || sourcePath.isEmpty) {
        throw FileSystemException('Lokasi file tidak tersedia: ${picked.name}');
      }
      final extension = _extension(picked.name);
      final kind = classifyExtension(extension);
      if (kind == null) {
        throw FormatException('Format media tidak didukung: ${picked.name}');
      }
      if (!await File(sourcePath).exists()) {
        throw FileSystemException('File sumber tidak ditemukan.', sourcePath);
      }
      prepared.add((picked: picked, sourcePath: sourcePath, kind: kind));
    }

    final root = await getApplicationSupportDirectory();
    final safeId = projectId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final destination = Directory(
      '${root.path}${Platform.pathSeparator}YouTubeForge'
      '${Platform.pathSeparator}Projects${Platform.pathSeparator}'
      '$safeId${Platform.pathSeparator}media',
    );
    await destination.create(recursive: true);

    final imported = <MediaAsset>[];
    final createdFiles = <File>[];
    try {
      for (final item in prepared) {
        final id = 'asset_${DateTime.now().microsecondsSinceEpoch}_${imported.length}';
        final safeName = item.picked.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
        final target = File(
          '${destination.path}${Platform.pathSeparator}${id}_$safeName',
        );
        await File(item.sourcePath).copy(target.path);
        createdFiles.add(target);
        imported.add(MediaAsset(
          id: id,
          name: item.picked.name,
          path: target.path,
          kind: item.kind,
          note: 'Diimpor dari perangkat; file asli tidak diubah.',
        ));
      }
      return imported;
    } catch (_) {
      for (final file in createdFiles) {
        if (await file.exists()) await file.delete();
      }
      rethrow;
    }
  }

  String _extension(String name) {
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  }
}
