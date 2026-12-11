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
    if (archive.files.length > 20000) {
      throw const FormatException('Paket berisi terlalu banyak file.');
    }
    var uncompressedBytes = 0;
    final entries = <String, ArchiveFile>{};
    for (final file in archive.files) {
      if (_unsafePath(file.name)) {
        throw FormatException('Lokasi file tidak aman di dalam paket: ${file.name}');
      }
      if (file.isFile) {
        uncompressedBytes += file.size;
        if (uncompressedBytes > 4 * 1024 * 1024 * 1024) {
          throw const FormatException('Ukuran hasil ekstrak paket melebihi batas 4 GB.');
        }
        if (entries.containsKey(file.name)) {
          throw FormatException('Nama file duplikat di dalam paket: ${file.name}');
        }
        entries[file.name] = file;
      }
    }
    final manifestFile = entries['project.json'];
    if (manifestFile == null) throw const FormatException('project.json tidak ditemukan.');
    if (manifestFile.size > 16 * 1024 * 1024) {
      throw const FormatException('Manifest proyek terlalu besar.');
    }
    final manifest = jsonDecode(utf8.decode(_content(manifestFile))) as Map<String, dynamic>;
    if (manifest['format'] != 'YouTubeForgeProject' || manifest['formatVersion'] != 1) {
      throw const FormatException('Format paket proyek tidak didukung.');
    }
    final project = StudioProject.fromJson(Map<String, dynamic>.from(manifest['project'] as Map));
    final records = (manifest['assets'] as List? ?? const [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    final assetIds = project.assets.map((asset) => asset.id).toSet();
    if (assetIds.length != project.assets.length || records.length != project.assets.length) {
      throw const FormatException('Daftar aset paket tidak cocok dengan data proyek.');
    }
    final validatedRecords = <({String id, String archivePath, ArchiveFile entry})>[];
    final seenIds = <String>{};
    final seenPaths = <String>{};
    for (final record in records) {
      final id = record['id'] as String;
      final archivePath = record['archivePath'] as String;
      if (!assetIds.contains(id) || !seenIds.add(id)) {
        throw FormatException('ID aset duplikat atau tidak dikenal: $id');
      }
      if (!archivePath.startsWith('media/') ||
          archivePath.substring('media/'.length).isEmpty ||
          archivePath.substring('media/'.length).contains('/')) {
        throw FormatException('Lokasi media tidak valid: $archivePath');
      }
      if (!seenPaths.add(archivePath)) {
        throw FormatException('Lokasi media duplikat: $archivePath');
      }
      final entry = entries[archivePath];
      if (entry == null) {
        throw FormatException('File media paket tidak lengkap: $archivePath');
      }
      validatedRecords.add((id: id, archivePath: archivePath, entry: entry));
    }
    final root = await getApplicationSupportDirectory();
    final safeId = '${_safeFileName(project.id)}_${DateTime.now().microsecondsSinceEpoch}';
    final mediaDir = Directory('${root.path}${Platform.pathSeparator}YouTubeForge${Platform.pathSeparator}Projects${Platform.pathSeparator}$safeId${Platform.pathSeparator}media');
    await mediaDir.create(recursive: true);
    try {
      final assetMap = <String, String>{};
      for (final record in validatedRecords) {
        final fileName = record.archivePath.split('/').last.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
        final target = File('${mediaDir.path}${Platform.pathSeparator}$fileName');
        await target.writeAsBytes(_content(record.entry), flush: true);
        assetMap[record.id] = target.path;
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
    } catch (_) {
      if (await mediaDir.exists()) await mediaDir.delete(recursive: true);
      rethrow;
    }
  }

  List<int> _content(ArchiveFile file) {
    final content = file.content;
    if (content is List<int>) return content;
    if (content is Uint8List) return content;
    throw const FormatException('Konten arsip tidak valid.');
  }

  /// Rejects traversal and platform-specific absolute paths before extraction.
  /// A trailing slash is allowed for ordinary ZIP directory entries.
  static bool isSafeArchivePath(String path) {
    if (path.isEmpty ||
        path.startsWith('/') ||
        path.startsWith(String.fromCharCode(92)) ||
        path.contains(String.fromCharCode(92)) ||
        path.contains('\u0000') ||
        RegExp(r'^[a-zA-Z]:').hasMatch(path)) {
      return false;
    }
    final normalized = path.endsWith('/') ? path.substring(0, path.length - 1) : path;
    if (normalized.isEmpty) return false;
    return normalized.split('/').every((segment) =>
        segment.isNotEmpty && segment != '.' && segment != '..');
  }

  bool _unsafePath(String path) => !isSafeArchivePath(path);

  String _safeFileName(String value) {
    final safe = value.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return safe.isEmpty ? 'YouTubeForge_Project' : safe;
  }
}
