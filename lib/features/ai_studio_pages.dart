import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../domain/ai_provider.dart';
import '../services/ai_provider_service.dart';
import '../services/script_generation_service.dart';

class AiProviderSettingsPage extends StatefulWidget {
  const AiProviderSettingsPage({super.key});
  @override
  State<AiProviderSettingsPage> createState() => _AiProviderSettingsPageState();
}

class _AiProviderSettingsPageState extends State<AiProviderSettingsPage> {
  final _service = AiProviderService();
  final _key = TextEditingController();
  final _model = TextEditingController(text: 'gpt-4o-mini');
  final _baseUrl = TextEditingController();
  AiProviderKind _provider = AiProviderKind.openAi;
  bool _enabled = true;
  bool _busy = false;
  String _status = 'API key disimpan secara lokal di secure storage perangkat.';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _key.dispose();
    _model.dispose();
    _baseUrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final config = await _service.readConfig(_provider);
      final savedKey = await _service.readApiKey(_provider);
      if (!mounted) return;
      setState(() {
        _model.text = config?.model ?? (_provider == AiProviderKind.openAi ? 'gpt-4o-mini' : 'gemini-2.5-flash');
        _baseUrl.text = config?.baseUrl ?? '';
        _enabled = config?.enabled ?? true;
        _key.text = savedKey ?? '';
        _status = savedKey == null ? 'Belum ada API key tersimpan.' : 'Konfigurasi ditemukan. Key ditampilkan hanya pada perangkat ini.';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_model.text.trim().isEmpty || _key.text.trim().isEmpty) {
      setState(() => _status = 'Isi model dan API key terlebih dahulu.');
      return;
    }
    setState(() => _busy = true);
    try {
      await _service.save(AiProviderConfig(
        provider: _provider,
        model: _model.text.trim(),
        enabled: _enabled,
        baseUrl: _baseUrl.text.trim().isEmpty ? null : _baseUrl.text.trim(),
      ), _key.text);
      if (mounted) setState(() => _status = 'Konfigurasi berhasil disimpan secara lokal.');
    } catch (error) {
      if (mounted) setState(() => _status = 'Gagal menyimpan: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    await _service.remove(_provider);
    if (mounted) setState(() {
      _key.clear();
      _status = 'Konfigurasi provider dihapus dari perangkat.';
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('AI Provider Manager')),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Gunakan API key milik Anda. Aplikasi tidak menyertakan key bersama dan tidak akan berpindah ke layanan berbayar secara diam-diam.'),
      const SizedBox(height: 18),
      DropdownButtonFormField<AiProviderKind>(
        value: _provider,
        decoration: const InputDecoration(labelText: 'Provider', border: OutlineInputBorder()),
        items: const [
          DropdownMenuItem(value: AiProviderKind.openAi, child: Text('OpenAI')),
          DropdownMenuItem(value: AiProviderKind.gemini, child: Text('Google Gemini')),
        ],
        onChanged: _busy ? null : (value) async {
          if (value == null) return;
          setState(() => _provider = value);
          await _load();
        },
      ),
      const SizedBox(height: 12),
      TextField(controller: _model, decoration: const InputDecoration(labelText: 'Nama model', hintText: 'Masukkan model yang tersedia', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      TextField(controller: _key, obscureText: true, decoration: const InputDecoration(labelText: 'API key pribadi', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      if (_provider == AiProviderKind.openAi)
        TextField(controller: _baseUrl, decoration: const InputDecoration(labelText: 'Base URL (opsional)', hintText: 'https://api.openai.com/v1', border: OutlineInputBorder())),
      SwitchListTile(value: _enabled, onChanged: (value) => setState(() => _enabled = value), title: const Text('Aktifkan provider')),
      Text(_status, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 12),
      FilledButton(onPressed: _busy ? null : _save, child: const Text('Simpan konfigurasi')),
      TextButton(onPressed: _busy ? null : _remove, child: const Text('Hapus konfigurasi provider')),
    ]),
  );
}

class AiScriptStudioPage extends StatefulWidget {
  const AiScriptStudioPage({super.key});
  @override
  State<AiScriptStudioPage> createState() => _AiScriptStudioPageState();
}

class _AiScriptStudioPageState extends State<AiScriptStudioPage> {
  final _topic = TextEditingController();
  final _audience = TextEditingController(text: 'Penonton umum');
  final _service = ScriptGenerationService(providers: AiProviderService());
  AiProviderKind _provider = AiProviderKind.openAi;
  String _language = 'Indonesia';
  String _style = 'Dokumenter';
  int _duration = 8;
  bool _busy = false;
  String? _result;
  String? _error;

  @override
  void dispose() {
    _topic.dispose();
    _audience.dispose();
    _service.close();
    super.dispose();
  }

  Future<void> _generate() async {
    if (_topic.text.trim().isEmpty) {
      setState(() => _error = 'Topik video wajib diisi.');
      return;
    }
    setState(() { _busy = true; _error = null; _result = null; });
    try {
      final result = await _service.generate(ScriptRequest(
        topic: _topic.text.trim(),
        language: _language,
        durationMinutes: _duration,
        audience: _audience.text.trim(),
        style: _style,
      ), _provider);
      if (mounted) setState(() => _result = result);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('AI Script Studio')),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Buat naskah dengan API AI milik Anda. Pastikan klaim faktual diperiksa sebelum dipublikasikan.'),
      const SizedBox(height: 16),
      TextField(controller: _topic, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Topik video', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      TextField(controller: _audience, decoration: const InputDecoration(labelText: 'Target penonton', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      DropdownButtonFormField<AiProviderKind>(
        value: _provider,
        decoration: const InputDecoration(labelText: 'Provider AI', border: OutlineInputBorder()),
        items: const [
          DropdownMenuItem(value: AiProviderKind.openAi, child: Text('OpenAI')),
          DropdownMenuItem(value: AiProviderKind.gemini, child: Text('Gemini')),
        ],
        onChanged: (value) => setState(() => _provider = value ?? _provider),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        value: _language,
        decoration: const InputDecoration(labelText: 'Bahasa', border: OutlineInputBorder()),
        items: const ['Indonesia', 'English', '日本語', 'العربية'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (value) => setState(() => _language = value ?? _language),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        value: _style,
        decoration: const InputDecoration(labelText: 'Gaya naskah', border: OutlineInputBorder()),
        items: const ['Dokumenter', 'Edukasi', 'Santai', 'Cinematic', 'UGC', 'Promosi'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (value) => setState(() => _style = value ?? _style),
      ),
      const SizedBox(height: 12),
      Text('Durasi target: $_duration menit'),
      Slider(value: _duration.toDouble(), min: 1, max: 60, divisions: 59, label: '$_duration menit', onChanged: (value) => setState(() => _duration = value.round())),
      FilledButton.icon(onPressed: _busy ? null : _generate, icon: const Icon(Icons.auto_awesome), label: Text(_busy ? 'Sedang membuat naskah…' : 'Buat naskah')),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
      if (_result != null) ...[
        const SizedBox(height: 18),
        const Text('Hasil naskah', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        SelectableText(_result!, style: const TextStyle(height: 1.5)),
        Align(alignment: Alignment.centerRight, child: TextButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: _result!));
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Naskah disalin ke clipboard.')));
          },
          icon: const Icon(Icons.copy), label: const Text('Salin teks'),
        )),
      ],
    ]),
  );
}
