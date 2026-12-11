import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../data/project_store.dart';
import '../domain/studio_project.dart';
import '../services/ffmpeg_render_service.dart';
import '../services/render_job_plan_service.dart';
import '../services/render_preflight_service.dart';

class ExportStudioPage extends StatefulWidget {
  const ExportStudioPage({super.key});
  @override
  State<ExportStudioPage> createState() => _ExportStudioPageState();
}

class _ExportStudioPageState extends State<ExportStudioPage> {
  final _store = ProjectStore();
  final _renderer = FfmpegRenderService();
  List<StudioProject> _projects = [];
  StudioProject? _project;
  StudioResolution _resolution = StudioResolution.p1080;
  StudioAspectRatio _ratio = StudioAspectRatio.landscape16x9;
  String _format = 'MP4', _quality = 'Tinggi';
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
    } catch (e) {
      if (mounted) setState(() => _message = 'Gagal memuat proyek: $e');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  void _apply(StudioProject? p) {
    final s = p?.exportSettings ?? const ExportSettings();
    _resolution = s.resolution; _ratio = s.aspectRatio; _format = s.format; _quality = s.quality; _fps = s.frameRate;
  }

  StudioProject? _configuredProject() {
    final p = _project;
    if (p == null) return null;
    return p.copyWith(exportSettings: ExportSettings(
      resolution: _resolution, aspectRatio: _ratio, format: _format,
      quality: _quality, frameRate: _fps,
    ));
  }

  void _check() {
    final p = _configuredProject();
    if (p == null) return;
    final r = RenderPreflightService().inspect(p);
    setState(() => _message = [
      r.canRender ? 'Pemeriksaan struktur render lolos.' : 'Render belum siap:',
      'Frame: ${r.width} × ${r.height} • ${r.frameRate} FPS',
      'Durasi: ${(r.durationMs / 1000).toStringAsFixed(1)} detik',
      'Klip visual: ${r.videoClipCount} • klip audio: ${r.audioClipCount}',
      ...r.errors.map((e) => 'ERROR: $e'),
      ...r.warnings.map((w) => 'PERINGATAN: $w'),
      'Batas render awal: satu klip visual pada detik 0, tanpa audio/subtitle, format MP4.',
    ].join('\n'));
  }

  Future<void> _save() async {
    final p = _configuredProject();
    if (p == null) return;
    setState(() { _busy = true; _message = null; });
    try {
      await _store.save(p);
      if (!mounted) return;
      setState(() {
        _project = p;
        _projects = _projects.map((x) => x.id == p.id ? p : x).toList();
        _message = 'Preset ekspor tersimpan.';
      });
    } catch (e) {
      if (mounted) setState(() => _message = 'Gagal menyimpan preset: $e');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _render() async {
    final p = _configuredProject();
    if (p == null) return;
    setState(() { _busy = true; _message = 'Memeriksa proyek...'; });
    try {
      final plan = RenderJobPlanService().create(p);
      if (plan.format != 'MP4' || plan.segments.length != 1 ||
          plan.segments.single.startMs != 0 ||
          !['video', 'image'].contains(plan.segments.single.kind) ||
          plan.subtitles.isNotEmpty) {
        throw UnsupportedError('Render tahap ini hanya mendukung satu klip video/gambar pada detik 0, tanpa audio dan subtitle, format MP4.');
      }
      final base = p.title.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_');
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan video hasil render',
        fileName: '${base.isEmpty ? 'youtube_forge_video' : base}.mp4',
        type: FileType.video,
        allowedExtensions: ['mp4'],
      );
      if (path == null || path.trim().isEmpty) {
        if (mounted) setState(() => _message = 'Render dibatalkan sebelum dimulai.');
        return;
      }
      if (!mounted) return;
      setState(() => _message = 'Sedang merender. Jangan tutup aplikasi...');
      await _store.save(p);
      final output = await _renderer.renderSingleVisualClip(plan, outputPath: path);
      final mb = (await File(output).length() / (1024 * 1024)).toStringAsFixed(2);
      if (mounted) setState(() => _message = 'Render selesai. File: $output\nUkuran: $mb MB');
    } catch (e) {
      if (mounted) setState(() => _message = 'Render gagal: $e');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Export Studio')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Atur keluaran dan render video secara lokal. Batasan render awal akan diperiksa sebelum proses dimulai.'),
      const SizedBox(height: 12),
      if (_projects.isEmpty) const Text('Buat proyek terlebih dahulu di Project Manager.')
      else DropdownButtonFormField<String>(
        value: _project?.id,
        decoration: const InputDecoration(labelText: 'Proyek', border: OutlineInputBorder()),
        items: _projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.title))).toList(),
        onChanged: _busy ? null : (id) => setState(() { _project = _projects.firstWhere((p) => p.id == id); _apply(_project); _message = null; }),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<StudioResolution>(
        value: _resolution,
        decoration: const InputDecoration(labelText: 'Resolusi target', border: OutlineInputBorder()),
        items: StudioResolution.values.map((v) => DropdownMenuItem(value: v, child: Text(switch(v) {
          StudioResolution.p480 => '480p', StudioResolution.p720 => '720p',
          StudioResolution.p1080 => '1080p', StudioResolution.p1440 => '1440p',
          StudioResolution.p2160 => '2160p / 4K',
        }))).toList(),
        onChanged: _busy ? null : (v) => setState(() => _resolution = v ?? _resolution),
      ),
      const SizedBox(height: 10),
      DropdownButtonFormField<StudioAspectRatio>(
        value: _ratio,
        decoration: const InputDecoration(labelText: 'Rasio aspek', border: OutlineInputBorder()),
        items: const [
          DropdownMenuItem(value: StudioAspectRatio.landscape16x9, child: Text('16:9 Landscape')),
          DropdownMenuItem(value: StudioAspectRatio.portrait9x16, child: Text('9:16 Shorts')),
          DropdownMenuItem(value: StudioAspectRatio.square1x1, child: Text('1:1 Square')),
        ],
        onChanged: _busy ? null : (v) => setState(() => _ratio = v ?? _ratio),
      ),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(
        value: _format, decoration: const InputDecoration(labelText: 'Format', border: OutlineInputBorder()),
        items: const ['MP4', 'MOV'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: _busy ? null : (v) => setState(() => _format = v ?? _format),
      ),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(
        value: _quality, decoration: const InputDecoration(labelText: 'Kualitas', border: OutlineInputBorder()),
        items: const ['Standar', 'Tinggi', 'Maksimum'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: _busy ? null : (v) => setState(() => _quality = v ?? _quality),
      ),
      const SizedBox(height: 10),
      DropdownButtonFormField<int>(
        value: _fps, decoration: const InputDecoration(labelText: 'Frame rate', border: OutlineInputBorder()),
        items: const [24, 25, 30, 50, 60].map((v) => DropdownMenuItem(value: v, child: Text('$v FPS'))).toList(),
        onChanged: _busy ? null : (v) => setState(() => _fps = v ?? _fps),
      ),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: Text('Target: ${_resolution.name} • ${_ratio.name} • $_fps FPS. Kualitas aktual bergantung perangkat, media, codec, dan memori.'))),
      OutlinedButton.icon(onPressed: _busy || _project == null ? null : _check, icon: const Icon(Icons.fact_check_outlined), label: const Text('Periksa kesiapan render')),
      const SizedBox(height: 8),
      FilledButton.icon(onPressed: _busy || _project == null ? null : _save, icon: const Icon(Icons.save_outlined), label: const Text('Simpan preset ekspor')),
      const SizedBox(height: 8),
      FilledButton.icon(onPressed: _busy || _project == null ? null : _render, icon: const Icon(Icons.movie_creation_outlined), label: const Text('Render video MP4')),
      if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: SelectableText(_message!)),
      if (_busy) ...[const SizedBox(height: 12), const LinearProgressIndicator()],
    ]),
  );
}
