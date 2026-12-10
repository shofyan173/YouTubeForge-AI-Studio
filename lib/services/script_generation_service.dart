import 'dart:convert';
import 'package:http/http.dart' as http;
import '../domain/ai_provider.dart';
import 'ai_provider_service.dart';

class ScriptRequest {
  const ScriptRequest({required this.topic, required this.language, required this.durationMinutes, required this.audience, required this.style, this.includeSources = true});
  final String topic, language, audience, style;
  final int durationMinutes;
  final bool includeSources;

  String toPrompt() => '''
Buat naskah video YouTube dalam bahasa $language.
Topik: $topic
Target penonton: $audience
Gaya: $style
Durasi target: $durationMinutes menit.
Susun: judul, hook pembuka, outline bertimestamp, narasi lengkap,
ide visual per bagian, CTA, dan daftar fakta yang perlu diverifikasi.
Jangan mengarang kutipan, statistik, sumber, atau klaim faktual.
${includeSources ? 'Tandai klaim yang membutuhkan sumber dan sarankan jenis sumber tepercaya.' : ''}
''';
}

class ScriptGenerationService {
  ScriptGenerationService({required AiProviderService providers, http.Client? client})
      : _providers = providers, _client = client ?? http.Client();
  final AiProviderService _providers;
  final http.Client _client;

  Future<String> generate(ScriptRequest request, AiProviderKind provider) async {
    final config = await _providers.readConfig(provider);
    final apiKey = await _providers.readApiKey(provider);
    if (config == null || !config.enabled || apiKey == null || apiKey.isEmpty) {
      throw StateError('Provider belum dikonfigurasi. Tambahkan API key milik Anda di Pengaturan AI.');
    }
    final prompt = request.toPrompt();
    return (switch (provider) {
      AiProviderKind.openAi => await _generateOpenAi(config, apiKey, prompt),
      AiProviderKind.gemini => await _generateGemini(config, apiKey, prompt),
    }).trim();
  }

  Future<String> _generateOpenAi(AiProviderConfig config, String apiKey, String prompt) async {
    final base = (config.baseUrl?.trim().isNotEmpty ?? false) ? config.baseUrl!.trim() : 'https://api.openai.com/v1';
    final uri = Uri.parse('${base.replaceAll(RegExp(r'/+$'), '')}/chat/completions');
    final response = await _client.post(uri,
      headers: {'Authorization': 'Bearer $apiKey', 'Content-Type': 'application/json'},
      body: jsonEncode({
        'model': config.model,
        'messages': [
          {'role': 'system', 'content': 'You are a careful professional YouTube scriptwriter. Never fabricate factual claims or sources.'},
          {'role': 'user', 'content': prompt},
        ],
        'temperature': 0.7,
      }),
    );
    final data = _decodeResponse(response);
    final choices = data['choices'] as List?;
    if (choices == null || choices.isEmpty) throw const FormatException('Respons OpenAI tidak berisi hasil teks.');
    final message = (choices.first as Map)['message'] as Map?;
    final content = message?['content'];
    if (content is! String || content.trim().isEmpty) throw const FormatException('OpenAI mengembalikan teks kosong.');
    return content;
  }

  Future<String> _generateGemini(AiProviderConfig config, String apiKey, String prompt) async {
    final model = config.model.startsWith('models/') ? config.model.substring(7) : config.model;
    final uri = Uri.https('generativelanguage.googleapis.com', '/v1beta/models/$model:generateContent', {'key': apiKey});
    final response = await _client.post(uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [{'parts': [{'text': prompt}]}],
        'generationConfig': {'temperature': 0.7},
      }),
    );
    final data = _decodeResponse(response);
    final candidates = data['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) throw const FormatException('Respons Gemini tidak berisi hasil teks.');
    final content = (candidates.first as Map)['content'] as Map?;
    final parts = content?['parts'] as List?;
    final text = parts?.whereType<Map>().map((part) => part['text']).whereType<String>().join('\n');
    if (text == null || text.trim().isEmpty) throw const FormatException('Gemini mengembalikan teks kosong.');
    return text;
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    final dynamic decoded;
    try { decoded = jsonDecode(utf8.decode(response.bodyBytes)); }
    on FormatException { throw FormatException('Server mengirim respons yang tidak valid (HTTP ${response.statusCode}).'); }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = decoded is Map ? decoded['error'] : null;
      final message = error is Map ? error['message'] : null;
      throw Exception(message is String ? message : 'Permintaan AI gagal (HTTP ${response.statusCode}). Periksa model, kuota, dan API key.');
    }
    if (decoded is! Map<String, dynamic>) throw const FormatException('Format respons AI tidak dikenali.');
    return decoded;
  }

  void close() => _client.close();
}
