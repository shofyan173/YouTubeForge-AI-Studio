import 'package:flutter/material.dart';
import '../data/project_store.dart';
import '../domain/studio_project.dart';

class StoryboardStudioPage extends StatefulWidget {
  const StoryboardStudioPage({super.key});
  @override
  State<StoryboardStudioPage> createState() => _StoryboardStudioPageState();
}

class _StoryboardStudioPageState extends State<StoryboardStudioPage> {
  final _store = ProjectStore();
  final _title = TextEditingController();
  final _visual = TextEditingController();
  final _narration = TextEditingController();
  List<StudioProject> _projects = [];
  StudioProject? _selected;
  int _duration = 5;
  bool _busy = false;
  String? _message;

  @override
  void initState() { super.initState(); _load(); }

  @override
  void dispose() {
    _title.dispose(); _visual.dispose(); _narration.dispose(); super.dispose();
  }

  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final items = await _store.listProjects();
      if (!mounted) return;
      setState(() {
        _projects = items;
        if (_selected != null) {
          final matches = items.where((p) => p.id == _selected!.id);
          _selected = matches.isEmpty ? null : matches.first;
        }
        _selected ??= items.isEmpty ? null : items.first;
      });
    } catch (e) {
      if (mounted) setState(() => _message = 'Gagal memuat proyek: $e');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _addScene() async {
    final p = _selected;
    if (p == null) { setState(() => _message = 'Buat proyek terlebih dahulu di Project Manager.'); return; }
    if (_title.text.trim().isEmpty) { setState(() => _message = 'Judul adegan wajib diisi.'); return; }
    final scene = StoryScene(
      id: 'scene_${DateTime.now().microsecondsSinceEpoch}',
      title: _title.text.trim(),
      description: _visual.text.trim(),
      narration: _narration.text.trim(),
      durationSeconds: _duration,
    );
    final updated = p.copyWith(scenes: [...p.scenes, scene]);
    await _store.save(updated);
    _title.clear(); _visual.clear(); _narration.clear();
    await _load();
    if (mounted) setState(() => _message = 'Adegan berhasil disimpan ke proyek lokal.');
  }

  Future<void> _removeScene(StoryScene scene) async {
    final p = _selected;
    if (p == null) return;
    await _store.save(p.copyWith(scenes: p.scenes.where((s) => s.id != scene.id).toList()));
    await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Storyboard Studio'), actions: [
      IconButton(onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh)),
    ]),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Susun adegan dan narasi langsung ke dalam proyek lokal.'),
      const SizedBox(height: 14),
      if (_projects.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('Belum ada proyek. Buat proyek terlebih dahulu di Project Manager.'))),
      if (_projects.isNotEmpty) DropdownButtonFormField<String>(
        value: _selected?.id,
        decoration: const InputDecoration(labelText: 'Proyek', border: OutlineInputBorder()),
        items: _projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.title))).toList(),
        onChanged: (id) {
          final matches = _projects.where((p) => p.id == id);
          setState(() => _selected = matches.isEmpty ? null : matches.first);
        },
      ),
      const SizedBox(height: 16),
      TextField(controller: _title, decoration: const InputDecoration(labelText: 'Judul adegan', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      TextField(controller: _visual, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Deskripsi visual / shot', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      TextField(controller: _narration, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Narasi / dialog', border: OutlineInputBorder())),
      Row(children: [
        const Text('Durasi adegan'),
        Expanded(child: Slider(value: _duration.toDouble(), min: 1, max: 60, divisions: 59, label: '$_duration detik', onChanged: (v) => setState(() => _duration = v.round()))),
        Text('$_duration dtk'),
      ]),
      FilledButton.icon(onPressed: _busy ? null : _addScene, icon: const Icon(Icons.add), label: const Text('Tambah adegan')),
      if (_message != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_message!)),
      const SizedBox(height: 20),
      Text('Adegan proyek (${_selected?.scenes.length ?? 0})', style: Theme.of(context).textTheme.titleMedium),
      ...?_selected?.scenes.map((s) => Card(child: ListTile(
        title: Text(s.title),
        subtitle: Text('${s.durationSeconds} detik • ${s.description}\n${s.narration}', maxLines: 4, overflow: TextOverflow.ellipsis),
        trailing: IconButton(onPressed: () => _removeScene(s), icon: const Icon(Icons.delete_outline)),
      ))),
    ]),
  );
}
