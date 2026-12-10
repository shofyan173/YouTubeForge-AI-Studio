import 'dart:io';
import 'package:flutter/material.dart';
import '../data/project_store.dart';
import '../domain/studio_project.dart';

class ThumbnailStudioPage extends StatefulWidget {
  const ThumbnailStudioPage({super.key});
  @override
  State<ThumbnailStudioPage> createState() => _ThumbnailStudioPageState();
}
class _ThumbnailStudioPageState extends State<ThumbnailStudioPage> {
  final _store = ProjectStore();
  final _title = TextEditingController();
  final _subtitle = TextEditingController();
  List<StudioProject> _projects = [];
  StudioProject? _project;
  String _layout = 'Klasik';
  String? _imageId;
  bool _busy = false;
  String? _message;
  List<MediaAsset> get _images => (_project?.assets ?? const <MediaAsset>[]).where((a) => a.kind == MediaKind.image).toList();

  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _title.dispose(); _subtitle.dispose(); super.dispose(); }
  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final items = await _store.listProjects();
      if (!mounted) return;
      setState(() {
        _projects = items;
        _project = items.isEmpty ? null : items.first;
        _apply(_project);
      });
    } catch (e) { if (mounted) setState(() => _message = 'Gagal memuat proyek: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  void _apply(StudioProject? p) {
    _title.text = p?.thumbnail.title ?? '';
    _subtitle.text = p?.thumbnail.subtitle ?? '';
    _layout = p?.thumbnail.layout ?? 'Klasik';
    _imageId = p?.thumbnail.imageAssetId;
  }
  Future<void> _save() async {
    final p = _project;
    if (p == null) return;
    setState(() { _busy = true; _message = null; });
    try {
      final updated = p.copyWith(thumbnail: ThumbnailDesign(title: _title.text.trim(), subtitle: _subtitle.text.trim(), imageAssetId: _imageId, layout: _layout));
      await _store.save(updated);
      if (!mounted) return;
      setState(() { _project = updated; _projects = _projects.map((x) => x.id == p.id ? updated : x).toList(); _message = 'Rancangan thumbnail tersimpan ke proyek. Ini masih rancangan; ekspor gambar thumbnail belum diaktifkan.'; });
    } catch (e) { if (mounted) setState(() => _message = 'Gagal menyimpan: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) {
    final images = _images;
    final chosen = images.where((a) => a.id == _imageId);
    final asset = chosen.isEmpty ? null : chosen.first;
    return Scaffold(
      appBar: AppBar(title: const Text('Thumbnail Studio')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Susun konsep thumbnail 16:9 dengan gambar pustaka proyek dan teks judul. Rancangan disimpan bersama proyek.'),
        const SizedBox(height: 12),
        if (_projects.isEmpty) const Text('Buat proyek terlebih dahulu di Project Manager.')
        else DropdownButtonFormField<String>(value: _project?.id, decoration: const InputDecoration(labelText: 'Proyek', border: OutlineInputBorder()), items: _projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.title))).toList(), onChanged: _busy ? null : (id) => setState(() { _project = _projects.firstWhere((p) => p.id == id); _apply(_project); })),
        const SizedBox(height: 12),
        TextField(controller: _title, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Judul thumbnail', border: OutlineInputBorder())),
        const SizedBox(height: 8),
        TextField(controller: _subtitle, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Teks pendukung', border: OutlineInputBorder())),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(value: _layout, decoration: const InputDecoration(labelText: 'Tata letak', border: OutlineInputBorder()), items: const ['Klasik', 'Judul besar', 'Minimalis'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => _layout = v ?? _layout)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(value: images.any((a) => a.id == _imageId) ? _imageId : null, decoration: const InputDecoration(labelText: 'Gambar latar (opsional)', border: OutlineInputBorder()), items: images.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name, overflow: TextOverflow.ellipsis))).toList(), onChanged: (v) => setState(() => _imageId = v)),
        const SizedBox(height: 14),
        AspectRatio(aspectRatio: 16 / 9, child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Stack(fit: StackFit.expand, children: [
          if (asset != null && File(asset.path).existsSync()) Image.file(File(asset.path), fit: BoxFit.cover) else Container(color: const Color(0xFF29243D)),
          Container(color: Colors.black.withValues(alpha: 0.42)),
          Padding(padding: const EdgeInsets.all(18), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(_title.text.isEmpty ? 'JUDUL VIDEO' : _title.text.toUpperCase(), textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: _layout == 'Judul besar' ? 30 : 24, fontWeight: FontWeight.w900, color: Colors.white, shadows: const [Shadow(blurRadius: 8, color: Colors.black)])),
            if (_subtitle.text.isNotEmpty) ...[const SizedBox(height: 8), Text(_subtitle.text, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600))],
          ])),
        ]))),
        const SizedBox(height: 14),
        FilledButton.icon(onPressed: _busy || _project == null ? null : _save, icon: const Icon(Icons.save_outlined), label: const Text('Simpan rancangan')),
        if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!)),
        if (_busy) const LinearProgressIndicator(),
      ]),
    );
  }
}
