enum AiProviderKind { openAi, gemini }

class AiProviderConfig {
  const AiProviderConfig({required this.provider, required this.model, required this.enabled, this.baseUrl});
  final AiProviderKind provider;
  final String model;
  final bool enabled;
  final String? baseUrl;

  Map<String, Object?> toJson() => {'provider': provider.name, 'model': model, 'enabled': enabled, 'baseUrl': baseUrl};

  factory AiProviderConfig.fromJson(Map<String, dynamic> json) => AiProviderConfig(
    provider: AiProviderKind.values.firstWhere((value) => value.name == json['provider']),
    model: json['model'] as String,
    enabled: json['enabled'] as bool? ?? true,
    baseUrl: json['baseUrl'] as String?,
  );
}
