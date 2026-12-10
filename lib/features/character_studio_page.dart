import 'package:flutter/material.dart';
import '../data/project_store.dart';
import '../domain/studio_project.dart';

class CharacterStudioPage extends StatefulWidget {
  const CharacterStudioPage({super.key});
  @override State<CharacterStudioPage> createState() => _CharacterStudioPageState();
}

class _CharacterStudioPageState extends State<CharacterStudioPage> {
  final _store = ProjectStore();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _voice = TextEditingController();
  final _outfit = TextEditingController();
  List<StudioProject> _projects = [];
  StudioProject? _project;
  final Set<String> _references = {};
  String _gender = 'Tidak ditentukan';
  String _style = 'Realistis';
  bool _busy = false;
  String? _message;
  CharacterProfile? _editing;
  @override void initState() { super.initState(); _load(); }
  @override void dispose() { _name.dispose(); _description.dispose(); _voice.dispose(); _outfit.dispose(); super.dispose(); }
  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final items = await _store.listProjects();
      if (!mounted) return;
      setState(() { _projects = items; final found = items.where((p) => p.id == _project?.id); _project = found.isNotEmpty ? found.first : (items.isEmpty ? null : items.first); });
    } catch (e) { if (mounted) setState(() => _message = 'Gagal memuat proyek: ' + e.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  Future<void> _save({CharacterProfile? existing}) async {
    final p = _project; final name = _name.text.trim();
    if (p == null || name.isEmpty) { setState(() => _message = 'Pilih proyek dan isi nama karakter.'); return; }
    final profile = CharacterProfile(id: existing?.id ?? 'character_' + DateTime.now().microsecondsSinceEpoch.toString(), name: name, description: _description.text.trim(), genderPresentation: _gender, visualStyle: _style, voiceDescription: _voice.text.trim(), outfit: _outfit.text.trim(), referenceAssetIds: _references.toList());
    final list = [...p.characters.where((x) => x.id != profile.id), profile];
    await _saveProject(p.copyWith(characters: list));
    _editing = null;
  }
  Future<void> _saveProject(StudioProject p) async {
    setState(() { _busy = true; _message = null; });
    try { await _store.save(p); final items = await _store.listProjects(); if (!mounted) return; setState(() { _projects = items; _project = items.firstWhere((x) => x.id == p.id); _message = 'Karakter tersimpan.'; }); }
    catch (e) { if (mounted) setState(() => _message = 'Gagal menyimpan: ' + e.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  void _edit(CharacterProfile c) { setState(() { _editing = c; _name.text = c.name; _description.text = c.description; _voice.text = c.voiceDescription; _outfit.text = c.outfit; _gender = c.genderPresentation; _style = c.visualStyle; _references..clear()..addAll(c.referenceAssetIds); }); }
  Future<void> _approve(CharacterProfile c, bool value) async { final p = _project; if (p == null) return; await _saveProject(p.copyWith(characters: p.characters.map((x) => x.id == c.id ? x.copyWith(approved: value) : x).toList())); }
  Future<void> _delete(CharacterProfile c) async { final p = _project; if (p == null) return; await _saveProject(p.copyWith(characters: p.characters.where((x) => x.id != c.id).toList())); }
  @override Widget build(BuildContext context) {
    final p = _project;
    final images = (p?.assets ?? const <MediaAsset>[]).where((a) => a.kind == MediaKind.image).toList();
    return Scaffold(appBar: AppBar(title: const Text('Character Studio')), body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Buat profil karakter yang dapat digunakan kembali di proyek. Impor foto referensi melalui Project Manager. Pastikan Anda memiliki izin penggunaan foto dan identitas.'),
      const SizedBox(height: 12),
      if (_projects.isEmpty) const Text('Buat proyek terlebih dahulu.') else DropdownButtonFormField<String>(initialValue: p?.id, decoration: const InputDecoration(labelText: 'Proyek', border: OutlineInputBorder()), items: _projects.map((x) => DropdownMenuItem(value: x.id, child: Text(x.title))).toList(), onChanged: _busy ? null : (id) { setState(() { final f = _projects.where((x) => x.id == id); _project = f.isEmpty ? null : f.first; _references.clear(); }); }),
      const SizedBox(height: 12),
      TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nama karakter', border: OutlineInputBorder())),
      const SizedBox(height: 8),
      TextField(controller: _description, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Ciri visual dan kepribadian', border: OutlineInputBorder())),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(value: _gender, decoration: const InputDecoration(labelText: 'Presentasi gender', border: OutlineInputBorder()), items: const ['Tidak ditentukan', 'Laki-laki', 'Perempuan', 'Androgini'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => _gender = v ?? _gender)),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(value: _style, decoration: const InputDecoration(labelText: 'Gaya visual', border: OutlineInputBorder()), items: const ['Realistis', '3D stylized', 'Anime', 'Ilustrasi', 'Dokumenter'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => _style = v ?? _style)),
      const SizedBox(height: 8),
      TextField(controller: _outfit, decoration: const InputDecoration(labelText: 'Pakaian / atribut khas', border: OutlineInputBorder())),
      const SizedBox(height: 8),
      TextField(controller: _voice, decoration: const InputDecoration(labelText: 'Karakter suara (opsional)', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      Text('Foto referensi dipilih: ' + _references.length.toString()),
      if (images.isEmpty) const Text('Belum ada foto referensi. Impor melalui Project Manager.') else ...images.map((a) => CheckboxListTile(contentPadding: EdgeInsets.zero, value: _references.contains(a.id), title: Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis), onChanged: (v) => setState(() { if (v == true) { _references.add(a.id); } else { _references.remove(a.id); } }))),
      FilledButton.icon(onPressed: _busy ? null : () => _save(existing: _editing), icon: const Icon(Icons.person_add_alt_1), label: const Text('Simpan karakter')),
      if (_message != null) Padding(padding: const EdgeInsets.all(8), child: Text(_message!)),
      const Divider(height: 28),
      Text('Character Library (' + (p?.characters.length ?? 0).toString() + ')', style: Theme.of(context).textTheme.titleLarge),
      if (p?.characters.isEmpty ?? true) const Text('Belum ada karakter tersimpan.') else ...p!.characters.map((c) => Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold))), IconButton(onPressed: _busy ? null : () => _edit(c), icon: const Icon(Icons.edit)), IconButton(onPressed: _busy ? null : () => _delete(c), icon: const Icon(Icons.delete_outline))]),
        Text(c.genderPresentation + ' • ' + c.visualStyle + ' • ' + c.referenceAssetIds.length.toString() + ' referensi'),
        if (c.description.isNotEmpty) Text(c.description),
        SwitchListTile(contentPadding: EdgeInsets.zero, value: c.approved, title: const Text('Disetujui untuk digunakan'), onChanged: _busy ? null : (v) => _approve(c, v)),
      ])))),
      if (_busy) const LinearProgressIndicator(),
      const SizedBox(height: 12),
      const Text('Profil dan referensi tersimpan lokal. Generasi gambar, pelatihan LoRA, dan konsistensi wajah lintas sudut belum aktif sampai engine gambar terintegrasi.'),
    ]));
  }
}