import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../domain/studio_project.dart';

class ProjectStore {
  Future<Directory> _directory() async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory('${root.path}${Platform.pathSeparator}YouTubeForge${Platform.pathSeparator}Projects');
    await dir.create(recursive: true);
    return dir;
  }

  Future<List<StudioProject>> listProjects() async {
    final dir = await _directory();
    final files = dir.listSync().whereType<File>().where((f) => f.path.endsWith('.yfp'));
    final projects = <StudioProject>[];
    for (final file in files) {
      try { projects.add(StudioProject.decode(await file.readAsString())); }
      on FormatException { /* preserve damaged file for recovery */ }
      on FileSystemException { /* preserve temporarily unavailable file */ }
    }
    projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return projects;
  }

  Future<void> save(StudioProject project) async {
    final dir = await _directory();
    final target = File('${dir.path}${Platform.pathSeparator}${_safeId(project.id)}.yfp');
    final temp = File('${target.path}.tmp');
    final backup = File('${target.path}.bak');
    await temp.writeAsString(project.encode(), flush: true);
    if (await backup.exists()) await backup.delete();
    final hadTarget = await target.exists();
    if (hadTarget) await target.rename(backup.path);
    try {
      await temp.rename(target.path);
      if (await backup.exists()) await backup.delete();
    } catch (_) {
      if (hadTarget && await backup.exists() && !await target.exists()) {
        await backup.rename(target.path);
      }
      rethrow;
    }
  }

  Future<StudioProject?> load(String id) async {
    final dir = await _directory();
    final file = File('${dir.path}${Platform.pathSeparator}${_safeId(id)}.yfp');
    if (!await file.exists()) return null;
    return StudioProject.decode(await file.readAsString());
  }

  Future<void> delete(String id) async {
    final safeId = _safeId(id);
    final dir = await _directory();
    final file = File('${dir.path}${Platform.pathSeparator}$safeId.yfp');
    if (await file.exists()) await file.delete();
    final support = await getApplicationSupportDirectory();
    final media = Directory('${support.path}${Platform.pathSeparator}YouTubeForge${Platform.pathSeparator}Projects${Platform.pathSeparator}$safeId');
    if (await media.exists()) await media.delete(recursive: true);
  }

  String _safeId(String id) {
    final safe = id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    if (safe.isEmpty) throw const FormatException('ID proyek kosong.');
    return safe;
  }
}
