import 'package:flutter/material.dart';

import '../data/project_store.dart';
import '../domain/studio_project.dart';

class MotionStudioPage extends StatefulWidget {
  const MotionStudioPage({super.key});
  @override
  State<MotionStudioPage> createState() => _MotionStudioPageState();
}

class _MotionStudioPageState extends State<MotionStudioPage> {
  final _store = ProjectStore();
  List<StudioProject> _projects = [];
  StudioProject? _project;
  String? _sceneId;
  String _motion = 'Diam';
  String _transition = 'Cut';
  double _intensity = 0.5;
  bool _busy = false;
  String? _message;

  static const _motions = ['Diam', 'Zoom in', 'Zoom out', 'Pan kiri', 'Pan kanan', 'Tilt atas', 'Tilt bawah', 'Dolly in', 'Dolly out', 'Orbit', 'Tracking', 'Handheld halus'];
  static const _transitions = ['Cut', 'Fade'];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final items = await _store.listProjects();
      if (!mounted) return;
      setState(() {
        _projects = items;
        if (_project != null) {
          final matches = items.where((p) => p.id == _project!.id);
          _project = matches.isEmpty ? null : matches.first;
        }
        _project ??= items.isEmpty ? null : items.first;
        final scenes = _project?.scenes ?? [];
        if (!scenes.any((s) => s.id == _sceneId)) {
          _sceneId = scenes.isEmpty ? null : scenes.first.id;
        }
        _loadSceneSettings();
      });
    } catch (e) {
      if (mounted) setState(() => _message = 'Gagal memuat proyek: $e');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  void _loadSceneSettings() {
    final matches = (_project?.scenes ?? []).where((s) => s.id == _sceneId);
    if (matches.isEmpty) return;
    final scene = matches.first;
    _motion = _motions.contains(scene.cameraMotion) ? scene.cameraMotion : 'Diam';
    _transition = _transitions.contains(scene.transition) ? scene.transition : 'Cut';
    _intensity = scene.motionIntensity.clamp(0.0, 1.0).toDouble();
  }

  Future<void> _save() async {
    final project = _project;
    final sceneId = _sceneId;
    if (project == null || sceneId == null) {
      setState(() => _message = 'Pilih proyek yang memiliki adegan terlebih dahulu.');
      return;
    }
    final updatedScenes = project.scenes.map((scene) {
      if (scene.id != sceneId) return scene;
      return StoryScene(
        id: scene.id, title: scene.title, description: scene.description,
        narration: scene.narration, durationSeconds: scene.durationSeconds,
        imageAssetId: scene.imageAssetId, cameraMotion: _motion,
        motionIntensity: _intensity, transition: _transition,
      );
    }).toList();
    setState(() => _busy = true);
    try {
      await _store.save(project.copyWith(scenes: updatedScenes));
      await _load();
      if (mounted) setState(() => _message = 'Gerakan dan transisi tersimpan pada adegan proyek.');
    } catch (e) {
      if (mounted) setState(() => _message = 'Gagal menyimpan pengaturan gerak: $e');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final scenes = _project?.scenes ?? [];
    return Scaffold(
      appBar: AppBar(title: const Text('Motion Studio'), actions: [
        IconButton(tooltip: 'Muat ulang', onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh)),
      ]),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        const Text('Atur gerakan kamera, intensitas, dan transisi untuk setiap adegan. Pengaturan disimpan secara lokal ke proyek.'),
        const SizedBox(height: 16),
        if (_projects.isEmpty)
          const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('Belum ada proyek. Buat proyek dan adegan melalui Project Manager dan Storyboard Studio.')))
        else
          DropdownButtonFormField<String>(
            value: _project?.id,
            decoration: const InputDecoration(labelText: 'Proyek', border: OutlineInputBorder()),
            items: _projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.title))).toList(),
            onChanged: _busy ? null : (id) {
              final matches = _projects.where((p) => p.id == id);
              setState(() {
                _project = matches.isEmpty ? null : matches.first;
                _sceneId = _project?.scenes.isNotEmpty == true ? _project!.scenes.first.id : null;
                _loadSceneSettings();
                _message = null;
              });
            },
          ),
        const SizedBox(height: 12),
        if (_project != null && scenes.isEmpty)
          const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('Proyek ini belum memiliki adegan. Tambahkan adegan di Storyboard Studio.'))),
        if (scenes.isNotEmpty) ...[
          DropdownButtonFormField<String>(
            value: _sceneId,
            decoration: const InputDecoration(labelText: 'Adegan', border: OutlineInputBorder()),
            items: scenes.map((s) => DropdownMenuItem(value: s.id, child: Text(s.title))).toList(),
            onChanged: (id) => setState(() { _sceneId = id; _loadSceneSettings(); _message = null; }),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _motion,
            decoration: const InputDecoration(labelText: 'Gerakan kamera', border: OutlineInputBorder()),
            items: _motions.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) => setState(() => _motion = v ?? _motion),
          ),
          const SizedBox(height: 12),
          Text('Intensitas gerakan: ${(_intensity * 100).round()}%'),
          Slider(value: _intensity, min: 0, max: 1, divisions: 20, label: '${(_intensity * 100).round()}%', onChanged: (v) => setState(() => _intensity = v)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _transition,
            decoration: const InputDecoration(labelText: 'Transisi masuk adegan', helperText: 'Cut: tanpa efek. Fade: adegan masuk secara bertahap.', border: OutlineInputBorder()),
            items: _transitions.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) => setState(() => _transition = v ?? _transition),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(onPressed: _busy ? null : _save, icon: const Icon(Icons.save_outlined), label: const Text('Simpan pengaturan gerak')),
        ],
        if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!)),
        const SizedBox(height: 16),
        const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('Catatan: gerakan kamera dan transisi Cut/Fade diterapkan saat rendering FFmpeg. Preview animasi langsung di halaman ini belum tersedia. Efek Wipe, Slide, Zoom transition, dan Dissolve belum ditawarkan karena belum memiliki implementasi visual yang berbeda dan teruji.', style: TextStyle(color: Colors.white60, height: 1.45)))),
      ]),
    );
  }
}
