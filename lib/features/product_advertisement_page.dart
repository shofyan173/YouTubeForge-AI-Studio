import 'package:flutter/material.dart';
import '../data/project_store.dart';
import '../domain/ai_provider.dart';
import '../domain/studio_project.dart';
import '../services/ai_provider_service.dart';
import '../services/script_generation_service.dart';

class ProductAdvertisementPage extends StatefulWidget { const ProductAdvertisementPage({super.key}); @override State<ProductAdvertisementPage> createState() => _ProductAdvertisementPageState(); }
class _ProductAdvertisementPageState extends State<ProductAdvertisementPage> {
  final _store = ProjectStore();
  final _ai = ScriptGenerationService(providers: AiProviderService());
  final _name = TextEditingController();
  final _facts = TextEditingController();
  final _audience = TextEditingController(text: 'Calon pembeli');
  final _cta = TextEditingController(text: 'Pelajari lebih lanjut');
  List<StudioProject> _projects = [];
  StudioProject? _project;
  String? _characterId, _imageId;
  String _tone = 'UGC';
  String _language = 'Indonesia';
  String _ratio = '9:16';
  int _duration = 30;
  AiProviderKind _provider = AiProviderKind.gemini;
  bool _busy = false;
  String? _status, _script;
  @override void initState() { super.initState(); _load(); }
  @override void dispose() { _ai.close(); _name.dispose(); _facts.dispose(); _audience.dispose(); _cta.dispose(); super.dispose(); }
  Future<void> _load() async { setState(() => _busy = true); try { final items = await _store.listProjects(); if (!mounted) return; setState(() { _projects = items; _project = items.isEmpty ? null : items.first; _selectDefaults(); }); } catch (e) { if (mounted) setState(() => _status = e.toString()); } finally { if (mounted) setState(() => _busy = false); } }
  void _selectDefaults() { final p = _project; final chars = p?.characters.where((c) => c.approved).toList() ?? []; final imgs = p?.assets.where((a) => a.kind == MediaKind.image).toList() ?? []; _characterId = chars.isEmpty ? null : chars.first.id; _imageId = imgs.isEmpty ? null : imgs.first.id; }
  Future<void> _save({String? generated}) async {
    final p = _project; final name = _name.text.trim();
    if (p == null || name.isEmpty || _facts.text.trim().isEmpty) { setState(() => _status = 'Pilih proyek, isi nama produk, dan masukkan fakta produk yang terverifikasi.'); return; }
    final brief = ProductAdBrief(id: 'ad_' + DateTime.now().microsecondsSinceEpoch.toString(), productName: name, productFacts: _facts.text.trim(), targetAudience: _audience.text.trim(), callToAction: _cta.text.trim(), tone: _tone, language: _language, durationSeconds: _duration, aspectRatio: _ratio, characterId: _characterId, productImageAssetId: _imageId);
    setState(() => _busy = true);
    try { final updated = p.copyWith(productAds: [...p.productAds, brief], script: generated ?? p.script); await _store.save(updated); final items = await _store.listProjects(); if (!mounted) return; setState(() { _projects = items; _project = items.firstWhere((x) => x.id == updated.id); _script = generated ?? _script; _status = 'Brief iklan tersimpan. Klaim produk dibatasi pada fakta yang Anda masukkan.'; }); }
    catch (e) { if (mounted) setState(() => _status = 'Gagal menyimpan: ' + e.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  Future<void> _generate() async {
    if (_name.text.trim().isEmpty || _facts.text.trim().isEmpty) { setState(() => _status = 'Isi nama dan fakta produk sebelum membuat naskah.'); return; }
    setState(() { _busy = true; _status = null; });
    try { final result = await _ai.generate(ScriptRequest(topic: 'Buat naskah iklan untuk produk ' + _name.text.trim() + '. Gunakan hanya fakta berikut dan jangan menambahkan klaim baru: ' + _facts.text.trim() + '. CTA: ' + _cta.text.trim(), language: _language, durationMinutes: (_duration / 60).ceil().clamp(1, 10).toInt(), audience: _audience.text.trim(), style: _tone), _provider); if (!mounted) return; setState(() { _script = result; _status = 'Naskah dibuat. Periksa kembali seluruh klaim sebelum publikasi.'; }); await _save(generated: result); }
    catch (e) { if (mounted) setState(() => _status = 'Gagal membuat naskah: ' + e.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override Widget build(BuildContext context) {
    final p = _project;
    final characters = p?.characters.where((c) => c.approved).toList() ?? [];
    final images = p?.assets.where((a) => a.kind == MediaKind.image).toList() ?? [];
    return Scaffold(appBar: AppBar(title: const Text('Product Advertisement Studio')), body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Buat brief dan naskah iklan berbasis fakta produk. Gunakan karakter yang sudah disetujui di Character Studio. Pembuatan video final memerlukan engine gambar, suara, motion, dan render.'),
      const SizedBox(height: 12),
      if (_projects.isEmpty) const Text('Buat proyek di Project Manager terlebih dahulu.') else DropdownButtonFormField<String>(initialValue: p?.id, decoration: const InputDecoration(labelText: 'Proyek', border: OutlineInputBorder()), items: _projects.map((x) => DropdownMenuItem(value: x.id, child: Text(x.title))).toList(), onChanged: _busy ? null : (id) { setState(() { final f = _projects.where((x) => x.id == id); _project = f.isEmpty ? null : f.first; _selectDefaults(); }); }),
      const SizedBox(height: 10),
      TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nama produk', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      TextField(controller: _facts, minLines: 3, maxLines: 6, decoration: const InputDecoration(labelText: 'Fakta produk terverifikasi (fitur, bahan, ukuran, harga, dll.)', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      TextField(controller: _audience, decoration: const InputDecoration(labelText: 'Target penonton', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      TextField(controller: _cta, decoration: const InputDecoration(labelText: 'Call to action', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(value: _characterId, decoration: const InputDecoration(labelText: 'Karakter yang disetujui', border: OutlineInputBorder()), items: characters.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(), onChanged: characters.isEmpty ? null : (v) => setState(() => _characterId = v)),
      if (characters.isEmpty) const Text('Belum ada karakter disetujui. Buat dan setujui profil di Character Studio.'),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(value: _imageId, decoration: const InputDecoration(labelText: 'Foto produk (opsional)', border: OutlineInputBorder()), items: images.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name, overflow: TextOverflow.ellipsis))).toList(), onChanged: images.isEmpty ? null : (v) => setState(() => _imageId = v)),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(value: _tone, decoration: const InputDecoration(labelText: 'Gaya iklan', border: OutlineInputBorder()), items: const ['Profesional', 'Santai', 'Cinematic', 'UGC', 'Promosi'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => _tone = v ?? _tone)),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(value: _language, decoration: const InputDecoration(labelText: 'Bahasa', border: OutlineInputBorder()), items: const ['Indonesia', 'English', '日本語', 'العربية'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => _language = v ?? _language)),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(value: _ratio, decoration: const InputDecoration(labelText: 'Rasio video', border: OutlineInputBorder()), items: const ['9:16', '16:9', '1:1'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => _ratio = v ?? _ratio)),
      Text('Durasi target: ' + _duration.toString() + ' detik'),
      Slider(value: _duration.toDouble(), min: 15, max: 600, divisions: 39, onChanged: (v) => setState(() => _duration = (v / 15).round() * 15)),
      DropdownButtonFormField<AiProviderKind>(value: _provider, decoration: const InputDecoration(labelText: 'Provider AI (API key pribadi)', border: OutlineInputBorder()), items: const [DropdownMenuItem(value: AiProviderKind.openAi, child: Text('OpenAI')), DropdownMenuItem(value: AiProviderKind.gemini, child: Text('Gemini'))], onChanged: (v) => setState(() => _provider = v ?? _provider)),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: _busy ? null : _generate, icon: const Icon(Icons.auto_awesome), label: const Text('Buat naskah iklan dengan AI')),
      OutlinedButton.icon(onPressed: _busy ? null : () => _save(), icon: const Icon(Icons.save_outlined), label: const Text('Simpan brief saja')),
      if (_status != null) Padding(padding: const EdgeInsets.all(8), child: Text(_status!)),
      if (_script != null) ...[const Divider(height: 28), const Text('Naskah iklan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), SelectableText(_script!)],
      const Divider(height: 28),
      Text('Brief tersimpan: ' + (p?.productAds.length ?? 0).toString()),
      if (_busy) const LinearProgressIndicator(),
      const SizedBox(height: 12),
      const Text('Naskah AI dapat keliru. Verifikasi spesifikasi, harga, manfaat, sertifikasi, dan klaim hukum sebelum digunakan. Foto produk/karakter harus memiliki izin. Hasil MP4 belum dirender dari halaman ini.'),
    ]));
  }
}