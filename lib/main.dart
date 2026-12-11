import 'package:flutter/material.dart';
import 'features/ai_studio_pages.dart';
import 'domain/ai_provider.dart';
import 'services/ai_provider_service.dart';
import 'services/script_generation_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const YouTubeForgeApp());
}

class YouTubeForgeApp extends StatelessWidget {
  const YouTubeForgeApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'YouTubeForge AI',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF8065FF), brightness: Brightness.dark),
      scaffoldBackgroundColor: const Color(0xFF0B0C12),
      cardTheme: CardThemeData(color: const Color(0xFF171923), elevation: 0),
    ),
    home: const AutonomousHomePage(),
  );
}

class AutonomousHomePage extends StatefulWidget {
  const AutonomousHomePage({super.key});
  @override
  State<AutonomousHomePage> createState() => _AutonomousHomePageState();
}

class _AutonomousHomePageState extends State<AutonomousHomePage> {
  final _title = TextEditingController();
  final _providers = AiProviderService();
  late final _scripts = ScriptGenerationService(providers: _providers);
  AiProviderKind _provider = AiProviderKind.gemini;
  String _ratio = '16:9';
  String _resolution = '1080p';
  int _minutes = 3;
  bool _busy = false;
  String? _script;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _scripts.close();
    super.dispose();
  }

  Future<void> _generate() async {
    final topic = _title.text.trim();
    if (topic.isEmpty) {
      setState(() => _error = 'Masukkan judul atau topik video terlebih dahulu.');
      return;
    }
    setState(() { _busy = true; _error = null; _script = null; });
    try {
      final result = await _scripts.generate(
        ScriptRequest(topic: topic, language: 'Indonesia', durationMinutes: _minutes,
          audience: 'Penonton umum', style: 'Cinematic dan menarik'),
        _provider,
      );
      if (mounted) setState(() => _script = result);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _choice<T>(String label, T value, T selected, List<T> values, String Function(T) text, ValueChanged<T> onChanged) =>
    DropdownButtonFormField<T>(
      value: selected,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      items: values.map((v) => DropdownMenuItem(value: v, child: Text(text(v)))).toList(),
      onChanged: _busy ? null : (v) { if (v != null) onChanged(v); },
    );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('YouTubeForge AI', style: TextStyle(fontWeight: FontWeight.w800)),
        Text('AUTONOMOUS CONTENT CREATOR', style: TextStyle(fontSize: 9, letterSpacing: 1.5)),
      ]),
      actions: [IconButton(tooltip: 'Pengaturan AI', icon: const Icon(Icons.settings_outlined),
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AiProviderSettingsPage())))],
    ),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(colors: [Color(0xFF30245E), Color(0xFF171A2B)]),
          border: Border.all(color: const Color(0xFF51418A)),
        ),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.auto_awesome, size: 30, color: Color(0xFFD2C9FF)),
          SizedBox(height: 12),
          Text('Dari judul menjadi video', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          SizedBox(height: 8),
          Text('Tentukan kebutuhan video. AI akan menyiapkan proses produksi secara otomatis.', style: TextStyle(height: 1.5, color: Color(0xFFD0D0DC))),
        ]),
      ),
      const SizedBox(height: 24),
      TextField(controller: _title, minLines: 2, maxLines: 3,
        decoration: const InputDecoration(labelText: 'Judul / ide konten', hintText: 'Contoh: Sejarah kerajaan Majapahit', border: OutlineInputBorder(), prefixIcon: Icon(Icons.title))),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: _choice<String>('Resolusi', _resolution, _resolution, const ['480p','720p','1080p','1440p','2160p'], (v)=>v, (v)=>setState(()=>_resolution=v))),
        const SizedBox(width: 12),
        Expanded(child: _choice<String>('Ukuran layar', _ratio, _ratio, const ['16:9','9:16','1:1'], (v)=>v, (v)=>setState(()=>_ratio=v))),
      ]),
      const SizedBox(height: 18),
      Text('Durasi video: $_minutes menit', style: Theme.of(context).textTheme.titleSmall),
      Slider(value: _minutes.toDouble(), min: 1, max: 60, divisions: 59, label: '$_minutes menit',
        onChanged: _busy ? null : (v)=>setState(()=>_minutes=v.round())),
      const SizedBox(height: 8),
      FilledButton.icon(
        onPressed: _busy ? null : _generate,
        icon: _busy ? const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)) : const Icon(Icons.movie_creation_outlined),
        label: Text(_busy ? 'Menyiapkan produksi…' : 'Generate Video'),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
      ),
      if (_error != null) ...[
        const SizedBox(height: 14),
        Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ],
      if (_script != null) ...[
        const SizedBox(height: 20),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Tahap naskah selesai', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 8),
          Text('Spesifikasi: $_resolution • $_ratio • $_minutes menit'),
          const SizedBox(height: 12),
          SelectableText(_script!, style: const TextStyle(height: 1.5)),
          const SizedBox(height: 10),
          const Text('Catatan: tahap naskah sudah terhubung. Pembuatan visual, video, audio, dan render otomatis belum dianggap selesai sampai provider media terhubung dan file MP4 berhasil diuji.', style: TextStyle(color: Colors.orangeAccent, height: 1.4)),
        ]))),
      ],
    ]),
  );
}
