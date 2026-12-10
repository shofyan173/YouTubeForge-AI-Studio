import 'package:flutter/material.dart';

import '../data/project_store.dart';
import '../domain/studio_project.dart';

/// Stores narration text and voice direction. Audio synthesis is not claimed.
class VoiceStudioPage extends StatefulWidget {
  const VoiceStudioPage({super.key});
  @override
  State<VoiceStudioPage> createState() => _VoiceStudioPageState();
}

class _VoiceStudioPageState extends State<VoiceStudioPage> {
  final _store = ProjectStore();
  final _narration = TextEditingController();
  final _voiceDirection = TextEditingController();
  List<StudioProject> _projects = [];
  StudioProject? _project;
  String? _sceneId;
  String _language = 'Indonesia';
  String _voice = 'Netral';
  String _style = 'Natural';
  bool _busy = false;
  String? _message;

  static const _languages = ['Indonesia', 'English', '日本語', 'العربية'];
  static const _voices = ['Netral', 'Perempuan', 'Laki-laki'];
  static const _styles = ['Natural', 'Profesional', 'Hangat', 'Enerjik', 'Cinematic', 'Santai'];

  @override
  void initState() { super.initState(); _load(); }

  @override
  void dispose() {
    _narration.dispose();
    _voiceDirection.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final items = await _store.listProjects();
      if (!mounted) return;
      setState(() {
        _projects = items;
        final matches = items.where((item) => item.id == _project?.id);
        _project = matches.isNotEmpty ? matches.first : (items.isEmpty ? null : items.first);
        _sceneId = _validSceneId(_project, _sceneId);
        _narration.text = _selectedNarration(_project, _sceneId);
      });
    } catch (error) {
      if (mounted) setState(() => _message = 'Gagal memuat proyek: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _validSceneId(StudioProject? project, String? id) {
    if (project == null || project.scenes.isEmpty) return null;
    return project.scenes.any((scene) => scene.id == id) ? id : project.scenes.first.id;
  }

  String _selectedNarration(StudioProject? project, String? sceneId) {
    if (project == null) return '';
    if (sceneId == null) return project.script;
    for (final scene in project.scenes) {
      if (scene.id == sceneId) return scene.narration;
    }
    return '';
  }

  void _selectProject(String? id) {
    final matches = _projects.where((item) => item.id == id);
    final selected = matches.isEmpty ? null : matches.first;
    setState(() {
      _project = selected;
      _sceneId = _validSceneId(selected, null);
      _narration.text = _selectedNarration(selected, _sceneId);
      _message = null;
    });
  }

  void _selectScene(String? id) {
    setState(() {
      _sceneId = id;
      _narration.text = _selectedNarration(_project, id);
      _message = null;
    });
  }

  Future<void> _saveNarration() async {
    final project = _project;
    if (project == null) {
      setState(() => _message = 'Buat proyek terlebih dahulu di Project Manager.');
      return;
    }
    setState(() { _busy = true; _message = null; });
    try {
      final updatedScenes = project.scenes.map((scene) {
        if (scene.id != _sceneId) return scene;
        return StoryScene(
          id: scene.id,
          title: scene.title,
          description: scene.description,
          narration: _narration.text.trim(),
          durationSeconds: scene.durationSeconds,
          imageAssetId: scene.imageAssetId,
        );
      }).toList();
      final updated = project.copyWith(
        script: _sceneId == null ? _narration.text.trim() : project.script,
        scenes: updatedScenes,
      );
      await _store.save(updated);
      if (!mounted) return;
      setState(() {
        _project = updated;
        _projects = _projects.map((item) => item.id == updated.id ? updated : item).toList();
        _message = _sceneId == null
            ? 'Naskah narasi utama tersimpan ke proyek.'
            : 'Narasi adegan tersimpan ke storyboard.';
      });
    } catch (error) {
      if (mounted) setState(() => _message = 'Gagal menyimpan narasi: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String get _direction =>
      'Bahasa: $_language. Suara: $_voice. Gaya: $_style. ' + _voiceDirection.text.trim();

  @override
  Widget build(BuildContext context) {
    final project = _project;
    return Scaffold(
      appBar: AppBar(title: const Text('Voice Studio')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Tulis dan simpan naskah voice-over pada proyek atau adegan storyboard. Pengaturan ini adalah arahan suara, belum menghasilkan file audio.'),
          const SizedBox(height: 14),
          if (_projects.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('Belum ada proyek. Buat proyek di Project Manager terlebih dahulu.')))
          else
            DropdownButtonFormField<String>(
              initialValue: project?.id,
              decoration: const InputDecoration(labelText: 'Proyek', border: OutlineInputBorder()),
              items: _projects.map((item) => DropdownMenuItem(value: item.id, child: Text(item.title))).toList(),
              onChanged: _busy ? null : _selectProject,
            ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _sceneId,
            decoration: const InputDecoration(labelText: 'Simpan sebagai', border: OutlineInputBorder()),
            items: [
              const DropdownMenuItem<String>(value: null, child: Text('Naskah utama proyek')),
              ...?project?.scenes.map((scene) => DropdownMenuItem(value: scene.id, child: Text(scene.title))),
            ],
            onChanged: _busy || project == null ? null : _selectScene,
          ),
          const SizedBox(height: 12),
          TextField(controller: _narration, minLines: 6, maxLines: 14, decoration: const InputDecoration(labelText: 'Teks narasi / voice-over', alignLabelWithHint: true, border: OutlineInputBorder())),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _language,
            decoration: const InputDecoration(labelText: 'Bahasa', border: OutlineInputBorder()),
            items: _languages.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
            onChanged: (value) => setState(() => _language = value ?? _language),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _voice,
            decoration: const InputDecoration(labelText: 'Karakter suara', border: OutlineInputBorder()),
            items: _voices.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
            onChanged: (value) => setState(() => _voice = value ?? _voice),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _style,
            decoration: const InputDecoration(labelText: 'Gaya pembacaan', border: OutlineInputBorder()),
            items: _styles.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
            onChanged: (value) => setState(() => _style = value ?? _style),
          ),
          const SizedBox(height: 12),
          TextField(controller: _voiceDirection, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Arahan tambahan (opsional)', hintText: 'Contoh: tempo sedang, artikulasi jelas, intonasi ramah.', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          SelectableText('Arahan suara: $_direction'),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _busy || project == null ? null : _saveNarration,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Simpan narasi ke proyek'),
          ),
          if (_message != null) Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: SelectableText(_message!)),
          if (_busy) const LinearProgressIndicator(),
          const SizedBox(height: 12),
          const Card(child: Padding(
            padding: EdgeInsets.all(14),
            child: Text('Status mesin suara: belum terpasang. Belum ada MP3/WAV yang dibuat. Integrasi TTS akan ditambahkan setelah adapter Android dan Windows serta aturan biaya provider diuji.'),
          )),
        ],
      ),
    );
  }
}
