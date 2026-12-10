import 'package:flutter/material.dart';
import '../data/project_store.dart';
import '../domain/studio_project.dart';
import '../services/render_preflight_service.dart';

class ExportStudioPage extends StatefulWidget {
  const ExportStudioPage({super.key});
  @override
  State<ExportStudioPage> createState() => _ExportStudioPageState();
}
class _ExportStudioPageState extends State<ExportStudioPage> {
  final _store = ProjectStore();
  List<StudioProject> _projects = [];
  StudioProject? _project;
  StudioResolution _resolution = StudioResolution.p1080;
  StudioAspectRatio _ratio = StudioAspectRatio.landscape16x9;
  String _format = 'MP4';
  String _quality = 'Tinggi';
  int _fps = 30;
  bool _busy = false;
  String? _message;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final items = await _store.listProjects();
      if (!mounted) return;
      setState(() { _projects = items; _project = items.isEmpty ? null : items.first; _apply(_project); });
    } catch (e) { if (mounted) setState(() => _message = 'Gagal memuat proyek: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  void _apply(StudioProject? p) {
    final s = p?.exportSettings ?? const ExportSettings();
    _resolution = s.resolution; _ratio = s.aspectRatio; _format = s.format; _quality = s.quality; _fps = s.frameRate;
  }
  void _checkRenderReadiness() {
    final p = _project;
    if (p == null) return;
    final result = RenderPreflightService().inspect(p.copyWith(
      exportSettings: ExportSettings(resolution: _resolution, aspectRatio: _ratio, format: _format, quality: _quality, frameRate: _fps),
    ));
    final lines = <String>[
      result.canRender ? 'Pemeriksaan struktur render lolos.' : 'Render belum siap:',
      'Frame: ${result.width} × ${result.height} • ${result.frameRate} FPS',
      'Durasi timeline: ${(result.durationMs / 1000).toStringAsFixed(1)} detik',
      'Klip visual: ${result.videoClipCount} • klip audio: ${result.audioClipCount}',
      ...result.errors.map((e) => 'ERROR: $e'),
      ...result.warnings.map((w) => 'PERINGATAN: $w'),
      'Catatan: ini pemeriksaan kesiapan data, belum membuat video. Mesin render belum terpasang.',
    ];
    setState(() => _message = lines.join('\\n'));
  }

  Future<void> _save() async {
    final p = _project; if (p == null) return;
    setState(() { _busy = true; _message = null; });
    try {
      final updated = p.copyWith(exportSettings: ExportSettings(resolution: _resolution, aspectRatio: _ratio, format: _format, quality: _quality, frameRate: _fps));
      await _store.save(updated);
      if (!mounted) return;
      setState(() { _project = updated; _projects = _projects.map((x) => x.id == p.id ? updated : x).toList(); _message = 'Preset ekspor tersimpan. Mesin render MP4 belum terpasang; belum ada file video yang dibuat.'; });
    } catch (e) { if (mounted) setState(() => _message = 'Gagal menyimpan preset: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Export Studio')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Atur target keluaran proyek. Preset tersimpan lokal dan dapat disesuaikan sebelum mesin render diintegrasikan.'),
      const SizedBox(height: 12),
      if (_projects.isEmpty) const Text('Buat proyek terlebih dahulu di Project Manager.')
      else DropdownButtonFormField<String>(value: _project?.id, decoration: const InputDecoration(labelText: 'Proyek', border: OutlineInputBorder()), items: _projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.title))).toList(), onChanged: _busy ? null : (id) => setState(() { _project = _projects.firstWhere((p) => p.id == id); _apply(_project); })),
      const SizedBox(height: 12),
      DropdownButtonFormField<StudioResolution>(value: _resolution, decoration: const InputDecoration(labelText: 'Resolusi target', border: OutlineInputBorder()), items: StudioResolution.values.map((v) => DropdownMenuItem(value: v, child: Text(switch(v) { StudioResolution.p480 => '480p', StudioResolution.p720 => '720p', StudioResolution.p1080 => '1080p', StudioResolution.p1440 => '1440p', StudioResolution.p2160 => '2160p / 4K' }))).toList(), onChanged: (v) => setState(() => _resolution = v ?? _resolution)),
      const SizedBox(height: 10),
      DropdownButtonFormField<StudioAspectRatio>(value: _ratio, decoration: const InputDecoration(labelText: 'Rasio aspek', border: OutlineInputBorder()), items: const [DropdownMenuItem(value: StudioAspectRatio.landscape16x9, child: Text('16:9 Landscape')), DropdownMenuItem(value: StudioAspectRatio.portrait9x16, child: Text('9:16 Shorts')), DropdownMenuItem(value: StudioAspectRatio.square1x1, child: Text('1:1 Square'))], onChanged: (v) => setState(() => _ratio = v ?? _ratio)),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(value: _format, decoration: const InputDecoration(labelText: 'Format', border: OutlineInputBorder()), items: const ['MP4', 'MOV'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => _format = v ?? _format)),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(value: _quality, decoration: const InputDecoration(labelText: 'Kualitas', border: OutlineInputBorder()), items: const ['Standar', 'Tinggi', 'Maksimum'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => _quality = v ?? _quality)),
      const SizedBox(height: 10),
      DropdownButtonFormField<int>(value: _fps, decoration: const InputDecoration(labelText: 'Frame rate', border: OutlineInputBorder()), items: const [24, 25, 30, 50, 60].map((v) => DropdownMenuItem(value: v, child: Text('$v FPS'))).toList(), onChanged: (v) => setState(() => _fps = v ?? _fps)),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: Text('Perkiraan ukuran frame: ${_resolution.name} • ${_ratio.name} • $_fps FPS. Resolusi keluaran aktual akan bergantung pada sumber media, perangkat, codec, dan memori.'))),
      OutlinedButton.icon(onPressed: _busy || _project == null ? null : _checkRenderReadiness, icon: const Icon(Icons.fact_check_outlined), label: const Text('Periksa kesiapan render')),
      const SizedBox(height: 8),
      FilledButton.icon(onPressed: _busy || _project == null ? null : _save, icon: const Icon(Icons.save_outlined), label: const Text('Simpan preset ekspor')),
      if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!)),
      if (_busy) const LinearProgressIndicator(),
    ]),
  );
}
