import 'package:flutter/material.dart';

/// Shared workspace UI for the production modules. Each workspace captures
/// explicit production settings and a working brief; media engines are wired
/// through platform adapters in subsequent implementation steps.
class StudioModulePage extends StatefulWidget {
  const StudioModulePage({super.key, required this.module});
  final String module;

  @override
  State<StudioModulePage> createState() => _StudioModulePageState();
}

class _StudioModulePageState extends State<StudioModulePage> {
  final _brief = TextEditingController();
  final _notes = TextEditingController();
  String _format = '16:9';
  String _quality = '1080p';
  String _status = 'Siap diisi. Simpan brief kerja sebelum memulai proses.';
  bool _localOnly = true;

  static const _formats = ['16:9', '9:16', '1:1'];
  static const _qualities = ['480p', '720p', '1080p', '1440p', '2160p'];

  @override
  void dispose() {
    _brief.dispose();
    _notes.dispose();
    super.dispose();
  }

  String get _purpose {
    switch (widget.module) {
      case 'Storyboard Studio': return 'Rancang urutan adegan, visual, durasi, dan narasi.';
      case 'Image Studio': return 'Siapkan brief aset gambar, gaya visual, dan konsistensi aset.';
      case 'Voice Studio': return 'Atur naskah narasi, karakter suara, bahasa, dan gaya pembacaan.';
      case 'Motion Studio': return 'Rencanakan gerakan kamera, animasi, dan transisi adegan.';
      case 'Video Editor': return 'Susun kebutuhan timeline, track, pemotongan, dan komposisi.';
      case 'Subtitle Studio': return 'Siapkan teks subtitle, bahasa, gaya, dan kebutuhan sinkronisasi.';
      case 'Audio Studio': return 'Rencanakan narasi, musik, efek suara, dan level mixing.';
      case 'Thumbnail Studio': return 'Rancang pesan utama, komposisi, dan teks thumbnail.';
      case 'Export Studio': return 'Tentukan format keluaran dan spesifikasi ekspor.';
      case 'Character Studio': return 'Buat profil karakter dari referensi yang Anda miliki izin untuk gunakan.';
      case 'Product Advertisement': return 'Rancang iklan berdasarkan fakta produk yang diberikan.';
      default: return 'Ruang kerja produksi konten.';
    }
  }

  List<String> get _fields {
    switch (widget.module) {
      case 'Storyboard Studio': return ['Daftar adegan / urutan visual', 'Narasi per adegan dan durasi'];
      case 'Image Studio': return ['Deskripsi gambar yang dibutuhkan', 'Gaya, warna, komposisi, dan larangan'];
      case 'Voice Studio': return ['Teks narasi', 'Bahasa, gender suara, aksen, dan gaya'];
      case 'Motion Studio': return ['Gerakan kamera / objek', 'Durasi, intensitas, dan transisi'];
      case 'Video Editor': return ['Urutan klip dan track', 'Instruksi cut, trim, transisi, dan overlay'];
      case 'Subtitle Studio': return ['Teks subtitle / transkrip', 'Aturan timing dan tampilan'];
      case 'Audio Studio': return ['Daftar musik dan efek suara', 'Level volume, fade, dan mixing'];
      case 'Thumbnail Studio': return ['Judul / hook thumbnail', 'Objek utama, warna, dan tata letak'];
      case 'Export Studio': return ['Nama file keluaran', 'Catatan codec, frame rate, bitrate, dan audio'];
      case 'Character Studio': return ['Nama dan profil karakter', 'Ciri visual, pakaian, suara, dan referensi'];
      case 'Product Advertisement': return ['Nama dan fakta produk', 'Keunggulan terverifikasi, CTA, dan batas klaim'];
      default: return ['Brief produksi', 'Catatan'];
    }
  }

  @override
  Widget build(BuildContext context) {
    final fields = _fields;
    return Scaffold(
      appBar: AppBar(title: Text(widget.module)),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(_purpose, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 18),
          TextField(
            controller: _brief,
            minLines: 3,
            maxLines: 7,
            decoration: InputDecoration(labelText: fields[0], alignLabelWithHint: true, border: const OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            minLines: 3,
            maxLines: 7,
            decoration: InputDecoration(labelText: fields[1], alignLabelWithHint: true, border: const OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _format,
            decoration: const InputDecoration(labelText: 'Rasio aspek', border: OutlineInputBorder()),
            items: _formats.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) => setState(() => _format = v ?? _format),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _quality,
            decoration: const InputDecoration(labelText: 'Target resolusi', border: OutlineInputBorder()),
            items: _qualities.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) => setState(() => _quality = v ?? _quality),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _localOnly,
            onChanged: (v) => setState(() => _localOnly = v),
            title: const Text('Utamakan proses lokal / offline'),
            subtitle: const Text('Layanan cloud tidak akan dipanggil otomatis.'),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () {
              if (_brief.text.trim().isEmpty) {
                setState(() => _status = 'Isi brief terlebih dahulu.');
                return;
              }
              setState(() => _status = 'Brief kerja siap: ${_brief.text.trim().length} karakter • $_format • $_quality • ${_localOnly ? "lokal" : "cloud sesuai konfigurasi"} .');
            },
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Validasi brief kerja'),
          ),
          const SizedBox(height: 12),
          Card(child: Padding(padding: const EdgeInsets.all(14), child: Text(_status))),
          const SizedBox(height: 12),
          const Text(
            'Catatan implementasi: halaman ini sudah menyediakan input dan validasi brief modul. Pemrosesan media nyata (generasi gambar/suara/video, timeline, sinkronisasi subtitle, dan rendering) membutuhkan engine platform/provider yang akan diintegrasikan dan diuji sebelum modul dinyatakan selesai.',
            style: TextStyle(color: Colors.white60, height: 1.45),
          ),
        ],
      ),
    );
  }
}
