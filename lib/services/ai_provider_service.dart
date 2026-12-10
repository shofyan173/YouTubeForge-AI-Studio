import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../domain/ai_provider.dart';

class AiProviderService {
  AiProviderService({FlutterSecureStorage? storage}) : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;
  String _keyName(AiProviderKind provider) => 'youtube_forge_api_key_${provider.name}';
  String _configName(AiProviderKind provider) => 'youtube_forge_provider_${provider.name}';

  Future<void> save(AiProviderConfig config, String apiKey) async {
    if (apiKey.trim().isEmpty) throw ArgumentError('API key tidak boleh kosong.');
    await _storage.write(key: _keyName(config.provider), value: apiKey.trim());
    await _storage.write(key: _configName(config.provider), value: jsonEncode(config.toJson()));
  }

  Future<AiProviderConfig?> readConfig(AiProviderKind provider) async {
    final raw = await _storage.read(key: _configName(provider));
    if (raw == null) return null;
    return AiProviderConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<String?> readApiKey(AiProviderKind provider) => _storage.read(key: _keyName(provider));
  Future<void> remove(AiProviderKind provider) async {
    await _storage.delete(key: _keyName(provider));
    await _storage.delete(key: _configName(provider));
  }

  Future<bool> isConfigured(AiProviderKind provider) async =>
      (await readApiKey(provider))?.isNotEmpty == true && (await readConfig(provider))?.enabled == true;
}
