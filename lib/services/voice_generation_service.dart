import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../domain/ai_provider.dart';
import 'ai_provider_service.dart';

class VoiceGenerationResult {
  const VoiceGenerationResult({required this.path, required this.fileName});
  final String path;
  final String fileName;
}

/// OpenAI text-to-speech adapter. A user-supplied API key is required.
class VoiceGenerationService {
  VoiceGenerationService({required AiProviderService providers, http.Client? client})
      : _providers = providers,
        _client = client ?? http.Client();

  final AiProviderService _providers;
  final http.Client _client;

  Future<VoiceGenerationResult> generate({
    required String projectId,
    required String text,
    required String voice,
    required String instructions,
  }) async {
    if (text.trim().isEmpty) throw ArgumentError('Teks narasi masih kosong.');
    final config = await _providers.readConfig(AiProviderKind.openAi);
    final apiKey = await _providers.readApiKey(AiProviderKind.openAi);
    if (config == null || !config.enabled || apiKey == null || apiKey.isEmpty) {
      throw StateError('OpenAI belum dikonfigurasi. Simpan API key milik Anda di Pengaturan AI.');
    }

    final base = (config.baseUrl?.trim().isNotEmpty ?? false)
        ? config.baseUrl!.trim()
        : 'https://api.openai.com/v1';
    final uri = Uri.parse('${base.replaceAll(RegExp(r'/+$'), '')}/audio/speech');
    final response = await _client.post(
      uri,
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': 'gpt-4o-mini-tts',
        'voice': voice,
        'input': text.trim(),
        'instructions': instructions,
        'response_format': 'mp3',
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'Pembuatan suara gagal (HTTP ${response.statusCode}). Periksa API key, kuota, dan akses model TTS.';
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        final error = decoded is Map ? decoded['error'] : null;
        if (error is Map && error['message'] is String) {
          message = error['message'] as String;
        }
      } on FormatException {
        // Keep the actionable generic message for non-JSON errors.
      }
      throw Exception(message);
    }
    if (response.bodyBytes.isEmpty) {
      throw const FormatException('Provider mengembalikan audio kosong.');
    }

    final safeId = projectId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final root = await getApplicationSupportDirectory();
    final directory = Directory(
      '${root.path}${Platform.pathSeparator}YouTubeForge'
      '${Platform.pathSeparator}Projects${Platform.pathSeparator}'
      '$safeId${Platform.pathSeparator}audio',
    );
    await directory.create(recursive: true);
    final stamp = DateTime.now().toUtc().toIso8601String().replaceAll(RegExp(r'[^0-9]'), '');
    final fileName = 'voiceover_$stamp.mp3';
    final file = File('${directory.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(response.bodyBytes, flush: true);
    return VoiceGenerationResult(path: file.path, fileName: fileName);
  }

  void close() => _client.close();
}
