import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/studio_project.dart';
import '../data/project_store.dart';

/// Portable .aycs project bundle. Original source media is never modified.
class ProjectPackageService {
  final ProjectStore _store = ProjectStore();

  Future<String?> exportProject(StudioProject project) async {
    final archive = Archive();
    final assetEntries = <Map<String, Object?>>[];
    for (final asset in project.assets) {
      final source = File(asset.path);
      if (!await source.exists()) {
        throw FileSystemException('Aset proyek tidak ditemukan: ${asset.name}', asset.path);
      }
      final safeName = asset.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final archivePath = 'media/${asset.id}_$safeName';
      final bytes = await source.readAsBytes();
      archive.addFile(ArchiveFile(archivePath, bytes.length, bytes));
      assetEntries.add({'id': asset.id, 'archivePath': archivePath});
    }
    final manifest = <String, Object?>{
      'format': 'YouTubeForgeProject',
      'formatVersion': 1,
      'project': project.toJson(),
      'assets': assetEntries,
    };
    final jsonBytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(manifest));
    archive.addFile(ArchiveFile('project.json', jsonBytes.length, jsonBytes));
    final encoded = ZipEncoder().encode(archive);
    if (encoded == null) throw const FormatException('Gagal membuat paket proyek.');
    final output = await FilePicker.platform.saveFile(
      dialogTitle: 'Ekspor proyek YouTubeForge',
      fileName: '${_safeFileName(project.title)}.aycs',
      type: FileType.custom,
      allowedExtensions: ['aycs'],
      bytes: Uint8List.fromList(encoded),
    );
    return output;
  }

  Future<StudioProject?> importProject() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['aycs'],
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) return null;
    final bytes = picked.files.single.bytes;
    if (bytes == null) throw const FormatException('Isi paket tidak dapat dibaca.');
    final archive = ZipDecoder().decodeBytes(bytes, verify: true);
    final entries = <String, ArchiveFile>{
      for (final file in archive.files)
        if (file.isFile && !_unsafePath(file.name)) file.name: file,
    };
    final manifestFile = entries['project.json'];
    if (manifestFile == null) throw const FormatException('project.json tidak ditemukan.');
    final manifest = jsonDecode(utf8.decode(_content(manifestFile))) as Map<String, dynamic>;
    if (manifest['format'] != 'YouTubeForgeProject' || manifest['formatVersion'] != 1) {
      throw const FormatException('Format paket proyek tidak didukung.');
    }
    final project = StudioProject.fromJson(Map<String, dynamic>.from(manifest['project'] as Map));
    final root = await getApplicationSupportDirectory();
    final safeId = '${_safeFileName(project.id)}_${DateTime.now().microsecondsSinceEpoch}';
    final mediaDir = Directory('${root.path}${Platform.pathSeparator}YouTubeForge${Platform.pathSeparator}Projects${Platform.pathSeparator}$safeId${Platform.pathSeparator}media');
    await mediaDir.create(recursive: true);
    final assetMap = <String, String>{};
    final records = (manifest['assets'] as List? ?? const []).cast<Map>();
    for (final record in records) {
      final id = record['id'] as String;
      final archivePath = record['archivePath'] as String;
      final entry = entries[archivePath];
      if (entry == null || !archivePath.startsWith('media/')) {
        throw FormatException('File media paket tidak lengkap: $archivePath');
      }
      final fileName = archivePath.split('/').last.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final target = File('${mediaDir.path}${Platform.pathSeparator}$fileName');
      await target.writeAsBytes(_content(entry), flush: true);
      assetMap[id] = target.path;
    }
    final restoredAssets = project.assets.map((asset) {
      final path = assetMap[asset.id];
      if (path == null) throw FormatException('Referensi aset hilang: ${asset.name}');
      return MediaAsset(id: asset.id, name: asset.name, path: path, kind: asset.kind, durationMs: asset.durationMs, note: asset.note);
    }).toList();
    final restored = StudioProject(
      id: safeId,
      title: project.title,
      createdAt: project.createdAt,
      updatedAt: DateTime.now(),
      topic: project.topic,
      script: project.script,
      language: project.language,
      aspectRatio: project.aspectRatio,
      resolution: project.resolution,
      assets: restoredAssets,
      scenes: project.scenes,
      timeline: project.timeline,
      subtitles: project.subtitles,
      characters: project.characters,
      productAds: project.productAds,
      thumbnail: project.thumbnail,
      exportSettings: project.exportSettings,
    );
    await _store.save(restored);
    return restored;
  }

  List<int> _content(ArchiveFile file) {
    final content = file.content;
    if (content is List<int>) return content;
    if (content is Uint8List) return content;
    throw const FormatException('Konten arsip tidak valid.');
  }

  bool _unsafePath(String path) => path.startsWith('/') || path.contains('..') || path.contains('\\');

  String _safeFileName(String value) {
    final safe = value.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return safe.isEmpty ? 'YouTubeForge_Project' : safe;
  }
}
