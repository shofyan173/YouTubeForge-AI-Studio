import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../data/project_store.dart';
import '../domain/studio_project.dart';
import '../services/subtitle_service.dart';

class SubtitleStudioPage extends StatefulWidget {
  const SubtitleStudioPage({super.key});
  @override
  State<SubtitleStudioPage> createState() => _SubtitleStudioPageState();
}

class _SubtitleStudioPageState extends State<SubtitleStudioPage> {
  final _store = ProjectStore();
  final _subtitle = SubtitleService();
  final _start = TextEditingController(text: '0');
  final _end = TextEditingController(text: '3');
  final _text = TextEditingController();
  List<StudioProject> _projects = [];
  StudioProject? _project;
  bool _busy = false;
  String? _message;

  @override
  void initState() { super.initState(); _load(); }

  @override
  void dispose() { _start.dispose(); _end.dispose(); _text.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final items = await _store.listProjects();
      if (!mounted) return;
      setState(() {
        _projects = items;
        final id = _project?.id;
        final matches = items.where((p) => p.id == id);
        _project = matches.isNotEmpty ? matches.first : (items.isEmpty ? null : items.first);
      });
    } catch (e) {
      if (mounted) setState(() => _message = 'Gagal memuat proyek: $e');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _saveCues(List<SubtitleCue> cues, String message) async {
    final p = _project;
    if (p == null) return;
    setState(() { _busy = true; _message = null; });
    try {
      final updated = p.copyWith(subtitles: cues);
      await _store.save(updated);
      if (!mounted) return;
      setState(() {
        _project = updated;
        _projects = _projects.map((item) => item.id == updated.id ? updated : item).toList();
        _message = message;
      });
    } catch (e) {
      if (mounted) setState(() => _message = 'Gagal menyimpan subtitle: $e');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _importSrt() async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['srt']);
      if (result == null || result.files.isEmpty) return;
      final path = result.files.single.path;
      if (path == null) throw const FormatException('File tidak dapat dibaca dari penyimpanan.');
      final cues = _subtitle.parseSrt(await File(path).readAsString());
      await _saveCues(cues, '${cues.length} subtitle berhasil diimpor dan disimpan.');
    } catch (e) {
      if (mounted) setState(() => _message = 'Impor SRT gagal: $e');
    }
  }

  Future<void> _addCue() async {
    final p = _project;
    final start = double.tryParse(_start.text.trim());
    final end = double.tryParse(_end.text.trim());
    final value = _text.text.trim();
    if (p == null) { setState(() => _message = 'Buat proyek terlebih dahulu.'); return; }
    if (start == null || end == null || start < 0 || end <= start || value.isEmpty) {
      setState(() => _message = 'Isi waktu mulai, waktu akhir, dan teks dengan benar.'); return;
    }
    final cue = SubtitleCue(
      id: 'sub_${DateTime.now().microsecondsSinceEpoch}',
      startMs: (start * 1000).round(),
      endMs: (end * 1000).round(),
      text: value,
    );
    _text.clear();
    await _saveCues([...p.subtitles, cue], 'Subtitle berhasil ditambahkan.');
  }

  Future<void> _exportSrt() async {
    final p = _project;
    if (p == null || p.subtitles.isEmpty) {
      setState(() => _message = 'Belum ada subtitle untuk diekspor.'); return;
    }
    try {
      final path = await _subtitle.exportToProject(p.id, p.subtitles);
      if (mounted) setState(() => _message = 'File SRT tersimpan di: $path');
    } catch (e) {
      if (mounted) setState(() => _message = 'Ekspor SRT gagal: $e');
    }
  }

  String _time(int ms) => '${(ms / 1000).toStringAsFixed(3)} dtk';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Subtitle Studio'), actions: [
      IconButton(tooltip: 'Impor SRT', onPressed: _busy ? null : _importSrt, icon: const Icon(Icons.file_open)),
      IconButton(tooltip: 'Ekspor SRT', onPressed: _busy ? null : _exportSrt, icon: const Icon(Icons.save_alt)),
    ]),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Buat subtitle manual atau impor/ekspor format SubRip (.srt). Subtitle disimpan di dalam project.'),
      const SizedBox(height: 14),
      if (_projects.isEmpty)
        const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('Belum ada proyek. Buat proyek melalui Project Manager terlebih dahulu.')))
      else
        DropdownButtonFormField<String>(
          initialValue: _project?.id,
          decoration: const InputDecoration(labelText: 'Proyek', border: OutlineInputBorder()),
          items: _projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.title))).toList(),
          onChanged: _busy ? null : (id) {
            final matches = _projects.where((p) => p.id == id);
            setState(() => _project = matches.isEmpty ? null : matches.first);
          },
        ),
      const SizedBox(height: 16),
      Text('Tambah subtitle', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: TextField(controller: _start, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Mulai (detik)', border: OutlineInputBorder()))),
        const SizedBox(width: 10),
        Expanded(child: TextField(controller: _end, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Akhir (detik)', border: OutlineInputBorder()))),
      ]),
      const SizedBox(height: 10),
      TextField(controller: _text, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Teks subtitle', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      FilledButton.icon(onPressed: _busy || _project == null ? null : _addCue, icon: const Icon(Icons.add), label: const Text('Tambah subtitle')),
      if (_message != null) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: SelectableText(_message!)),
      const Divider(height: 28),
      Text('Daftar subtitle (${_project?.subtitles.length ?? 0})', style: Theme.of(context).textTheme.titleMedium),
      ...?_project?.subtitles.map((cue) => Card(child: ListTile(
        title: Text(cue.text),
        subtitle: Text('${_time(cue.startMs)} – ${_time(cue.endMs)}'),
        trailing: IconButton(
          tooltip: 'Hapus subtitle',
          onPressed: _busy ? null : () => _saveCues(_project!.subtitles.where((c) => c.id != cue.id).toList(), 'Subtitle dihapus.'),
          icon: const Icon(Icons.delete_outline),
        ),
      ))),
      if (_busy) const LinearProgressIndicator(),
    ]),
  );
}
