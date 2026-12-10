import 'package:flutter/material.dart';
import '../data/project_store.dart';
import '../domain/studio_project.dart';
import '../services/media_import_service.dart';

class ProjectManagerPage extends StatefulWidget {
  const ProjectManagerPage({super.key});
  @override
  State<ProjectManagerPage> createState() => _ProjectManagerPageState();
}

class _ProjectManagerPageState extends State<ProjectManagerPage> {
  final _store = ProjectStore();
  final _mediaImport = MediaImportService();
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

  Future<void> _importMedia(StudioProject project) async {\n    setState(() { _busy = true; _error = null; });\n    try {\n      final assets = await _mediaImport.pickAndImport(project.id);\n      if (assets.isNotEmpty) {\n        await _store.save(project.copyWith(assets: [...project.assets, ...assets]));\n      }\n      await _refresh();\n    } catch (e) {\n      if (mounted) setState(() => _error = 'Gagal mengimpor media: $e');\n    } finally {\n      if (mounted) setState(() => _busy = false);\n    }\n  }\n\n  Future<void> _delete(StudioProject project) async {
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
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
      const SizedBox(height: 22),
      Text('Proyek tersimpan (${_projects.length})', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      if (_busy && _projects.isEmpty) const Center(child: CircularProgressIndicator()),
      if (!_busy && _projects.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('Belum ada proyek. Buat proyek pertama Anda.'))),
      ..._projects.map((p) => Card(
        child: ListTile(
          leading: const Icon(Icons.video_file_outlined),
          title: Text(p.title),
          subtitle: Text('Diperbarui ${p.updatedAt.toLocal()} • ${p.assets.length} aset • ${p.scenes.length} adegan'),
          trailing: IconButton(tooltip: 'Hapus proyek lokal', onPressed: () => _delete(p), icon: const Icon(Icons.delete_outline)),
        ),
      )),
    ]),
  );
}
