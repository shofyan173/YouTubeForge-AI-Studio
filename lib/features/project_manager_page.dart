import 'package:flutter/material.dart';
import '../data/project_store.dart';
import '../domain/studio_project.dart';
import '../services/media_import_service.dart';
import '../services/project_package_service.dart';

class ProjectManagerPage extends StatefulWidget {
  const ProjectManagerPage({super.key});
  @override
  State<ProjectManagerPage> createState() => _ProjectManagerPageState();
}

class _ProjectManagerPageState extends State<ProjectManagerPage> {
  final _store = ProjectStore();
  final _mediaImport = MediaImportService();
  final _packages = ProjectPackageService();
  String? _selectedProjectId;
  final _title = TextEditingController();
  List<StudioProject> _projects = [];
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() => _busy = true);
    try {
      final items = await _store.listProjects();
      if (mounted) setState(() { _projects = items; _error = null; });
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal membaca proyek: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() async {
    final name = _title.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Nama proyek wajib diisi.');
      return;
    }
    final now = DateTime.now();
    final project = StudioProject(
      id: 'project_${now.microsecondsSinceEpoch}',
      title: name,
      createdAt: now,
      updatedAt: now,
    );
    try {
      await _store.save(project);
      _title.clear();
      await _refresh();
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal membuat proyek: $e');
    }
  }

  Future<void> _importMedia(StudioProject project) async {
    setState(() { _busy = true; _error = null; });
    try {
      final assets = await _mediaImport.pickAndImport(project.id);
      if (assets.isNotEmpty) {
        await _store.save(project.copyWith(assets: [...project.assets, ...assets]));
      }
      await _refresh();
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal mengimpor media: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export(StudioProject project) async {
    setState(() { _busy = true; _error = null; });
    try {
      final path = await _packages.exportProject(project);
      if (mounted) setState(() => _error = path == null ? 'Ekspor dibatalkan.' : 'Paket proyek berhasil disimpan: $path');
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal mengekspor proyek: $e');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _importPackage() async {
    setState(() { _busy = true; _error = null; });
    try {
      final project = await _packages.importProject();
      await _refresh();
      if (mounted && project != null) setState(() { _selectedProjectId = project.id; _error = 'Proyek "${project.title}" berhasil diimpor.'; });
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal mengimpor paket proyek: $e');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _delete(StudioProject project) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus proyek?'),
        content: Text('Proyek "${project.title}" akan dihapus dari perangkat ini.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (confirm != true) return;
    await _store.delete(project.id);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Project Manager'), actions: [
      IconButton(onPressed: _busy ? null : _refresh, icon: const Icon(Icons.refresh)),
    ]),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Proyek disimpan lokal pada perangkat. Tidak ada sinkronisasi cloud otomatis.'),
      const SizedBox(height: 16),
      TextField(controller: _title, decoration: const InputDecoration(labelText: 'Nama proyek baru', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      FilledButton.icon(onPressed: _busy ? null : _create, icon: const Icon(Icons.add), label: const Text('Buat proyek')),
      const SizedBox(height: 8),
      OutlinedButton.icon(onPressed: _busy ? null : _importPackage, icon: const Icon(Icons.archive_outlined), label: const Text('Impor paket proyek (.aycs)')),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
      const SizedBox(height: 22),
      Text('Proyek tersimpan (${_projects.length})', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      if (_busy && _projects.isEmpty) const Center(child: CircularProgressIndicator()),
      if (!_busy && _projects.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('Belum ada proyek. Buat proyek pertama Anda.'))),
      ..._projects.map((p) => Card(
        child: Column(children: [
          ListTile(
            selected: _selectedProjectId == p.id,
            leading: const Icon(Icons.video_file_outlined),
            title: Text(p.title),
            subtitle: Text('Diperbarui ${p.updatedAt.toLocal()} • ${p.assets.length} aset • ${p.scenes.length} adegan'),
            onTap: () => setState(() => _selectedProjectId = p.id),
            trailing: IconButton(tooltip: 'Hapus proyek lokal', onPressed: _busy ? null : () => _delete(p), icon: const Icon(Icons.delete_outline)),
          ),
          if (_selectedProjectId == p.id) ...[
            const Divider(height: 1),
            Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: _busy ? null : () => _importMedia(p), icon: const Icon(Icons.add_photo_alternate_outlined), label: const Text('Impor foto, video, atau audio'))),
              const SizedBox(height: 8),
              SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: _busy ? null : () => _export(p), icon: const Icon(Icons.file_upload_outlined), label: const Text('Ekspor proyek + semua media (.aycs)'))),
              ...p.assets.map((a) => ListTile(dense: true, leading: Icon(a.kind == MediaKind.video ? Icons.movie_outlined : a.kind == MediaKind.audio ? Icons.audiotrack : Icons.image_outlined), title: Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis), subtitle: Text(a.kind.name))),
            ])),
          ],
        ]),
      )),
    ]),
  );
}
