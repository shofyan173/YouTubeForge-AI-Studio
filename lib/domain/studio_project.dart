import 'dart:convert';

enum StudioAspectRatio { landscape16x9, portrait9x16, square1x1 }
enum StudioResolution { p480, p720, p1080, p1440, p2160 }
enum MediaKind { video, image, audio, voiceover, subtitle }

class MediaAsset {
  const MediaAsset({required this.id, required this.name, required this.path, required this.kind, this.durationMs = 0, this.note = ''});
  final String id, name, path, note;
  final MediaKind kind;
  final int durationMs;
  Map<String, Object?> toJson() => {'id': id, 'name': name, 'path': path, 'kind': kind.name, 'durationMs': durationMs, 'note': note};
  factory MediaAsset.fromJson(Map<String, dynamic> j) => MediaAsset(id: j['id'] as String, name: j['name'] as String, path: j['path'] as String, kind: MediaKind.values.firstWhere((v) => v.name == j['kind']), durationMs: (j['durationMs'] as num?)?.toInt() ?? 0, note: j['note'] as String? ?? '');
}

class TimelineClip {
  const TimelineClip({required this.id, required this.assetId, required this.track, required this.startMs, required this.durationMs, this.trimStartMs = 0, this.volume = 1, this.fadeInMs = 0, this.fadeOutMs = 0, this.sceneId});
  final String id, assetId;
  final String? sceneId;
  final int track, startMs, durationMs, trimStartMs, fadeInMs, fadeOutMs;
  final double volume;
  Map<String, Object?> toJson() => {'id': id, 'assetId': assetId, 'track': track, 'startMs': startMs, 'durationMs': durationMs, 'trimStartMs': trimStartMs, 'volume': volume, 'fadeInMs': fadeInMs, 'fadeOutMs': fadeOutMs, 'sceneId': sceneId};
  factory TimelineClip.fromJson(Map<String, dynamic> j) => TimelineClip(id: j['id'] as String, assetId: j['assetId'] as String, track: (j['track'] as num).toInt(), startMs: (j['startMs'] as num).toInt(), durationMs: (j['durationMs'] as num).toInt(), trimStartMs: (j['trimStartMs'] as num?)?.toInt() ?? 0, volume: (j['volume'] as num?)?.toDouble() ?? 1, fadeInMs: (j['fadeInMs'] as num?)?.toInt() ?? 0, fadeOutMs: (j['fadeOutMs'] as num?)?.toInt() ?? 0, sceneId: j['sceneId'] as String?);
}

class StoryScene {
  const StoryScene({required this.id, required this.title, this.description = '', this.narration = '', this.durationSeconds = 5, this.imageAssetId, this.cameraMotion = 'Diam', this.motionIntensity = 0.5, this.transition = 'Cut'});
  final String id, title, description, narration;
  final int durationSeconds;
  final String? imageAssetId;
  final String cameraMotion, transition;
  final double motionIntensity;
  Map<String, Object?> toJson() => {'id': id, 'title': title, 'description': description, 'narration': narration, 'durationSeconds': durationSeconds, 'imageAssetId': imageAssetId, 'cameraMotion': cameraMotion, 'motionIntensity': motionIntensity, 'transition': transition};
  factory StoryScene.fromJson(Map<String, dynamic> j) => StoryScene(id: j['id'] as String, title: j['title'] as String, description: j['description'] as String? ?? '', narration: j['narration'] as String? ?? '', durationSeconds: (j['durationSeconds'] as num?)?.toInt() ?? 5, imageAssetId: j['imageAssetId'] as String?, cameraMotion: j['cameraMotion'] as String? ?? 'Diam', motionIntensity: (j['motionIntensity'] as num?)?.toDouble() ?? 0.5, transition: j['transition'] as String? ?? 'Cut');
}

class SubtitleCue {
  const SubtitleCue({required this.id, required this.startMs, required this.endMs, required this.text});
  final String id, text;
  final int startMs, endMs;
  Map<String, Object?> toJson() => {'id': id, 'startMs': startMs, 'endMs': endMs, 'text': text};
  factory SubtitleCue.fromJson(Map<String, dynamic> j) => SubtitleCue(
    id: j['id'] as String,
    startMs: (j['startMs'] as num).toInt(),
    endMs: (j['endMs'] as num).toInt(),
    text: j['text'] as String,
  );
}

class CharacterProfile {
  const CharacterProfile({
    required this.id,
    required this.name,
    this.description = '',
    this.genderPresentation = 'Tidak ditentukan',
    this.visualStyle = 'Realistis',
    this.voiceDescription = '',
    this.outfit = '',
    this.referenceAssetIds = const [],
    this.approved = false,
  });

  final String id, name, description, genderPresentation, visualStyle;
  final String voiceDescription, outfit;
  final List<String> referenceAssetIds;
  final bool approved;

  Map<String, Object?> toJson() => {
    'id': id, 'name': name, 'description': description,
    'genderPresentation': genderPresentation, 'visualStyle': visualStyle,
    'voiceDescription': voiceDescription, 'outfit': outfit,
    'referenceAssetIds': referenceAssetIds, 'approved': approved,
  };

  factory CharacterProfile.fromJson(Map<String, dynamic> json) => CharacterProfile(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String? ?? '',
    genderPresentation: json['genderPresentation'] as String? ?? 'Tidak ditentukan',
    visualStyle: json['visualStyle'] as String? ?? 'Realistis',
    voiceDescription: json['voiceDescription'] as String? ?? '',
    outfit: json['outfit'] as String? ?? '',
    referenceAssetIds: (json['referenceAssetIds'] as List? ?? []).cast<String>(),
    approved: json['approved'] as bool? ?? false,
  );

  CharacterProfile copyWith({
    String? name, String? description, String? genderPresentation,
    String? visualStyle, String? voiceDescription, String? outfit,
    List<String>? referenceAssetIds, bool? approved,
  }) => CharacterProfile(
    id: id, name: name ?? this.name, description: description ?? this.description,
    genderPresentation: genderPresentation ?? this.genderPresentation,
    visualStyle: visualStyle ?? this.visualStyle,
    voiceDescription: voiceDescription ?? this.voiceDescription,
    outfit: outfit ?? this.outfit,
    referenceAssetIds: referenceAssetIds ?? this.referenceAssetIds,
    approved: approved ?? this.approved,
  );
}

class ProductAdBrief {
  const ProductAdBrief({
    required this.id,
    required this.productName,
    required this.productFacts,
    this.targetAudience = '',
    this.callToAction = '',
    this.tone = 'UGC',
    this.language = 'Indonesia',
    this.durationSeconds = 30,
    this.aspectRatio = '9:16',
    this.characterId,
    this.productImageAssetId,
  });

  final String id, productName, productFacts, targetAudience, callToAction;
  final String tone, language, aspectRatio;
  final int durationSeconds;
  final String? characterId, productImageAssetId;

  Map<String, Object?> toJson() => {
    'id': id, 'productName': productName, 'productFacts': productFacts,
    'targetAudience': targetAudience, 'callToAction': callToAction,
    'tone': tone, 'language': language, 'durationSeconds': durationSeconds,
    'aspectRatio': aspectRatio, 'characterId': characterId,
    'productImageAssetId': productImageAssetId,
  };

  factory ProductAdBrief.fromJson(Map<String, dynamic> j) => ProductAdBrief(
    id: j['id'] as String,
    productName: j['productName'] as String,
    productFacts: j['productFacts'] as String,
    targetAudience: j['targetAudience'] as String? ?? '',
    callToAction: j['callToAction'] as String? ?? '',
    tone: j['tone'] as String? ?? 'UGC',
    language: j['language'] as String? ?? 'Indonesia',
    durationSeconds: (j['durationSeconds'] as num?)?.toInt() ?? 30,
    aspectRatio: j['aspectRatio'] as String? ?? '9:16',
    characterId: j['characterId'] as String?,
    productImageAssetId: j['productImageAssetId'] as String?,
  );
}

class ThumbnailDesign {
  const ThumbnailDesign({this.title = '', this.subtitle = '', this.imageAssetId, this.layout = 'Klasik', this.textColor = '#FFFFFF', this.backgroundColor = '#171923'});
  final String title, subtitle, layout, textColor, backgroundColor;
  final String? imageAssetId;
  Map<String, Object?> toJson() => {'title': title, 'subtitle': subtitle, 'imageAssetId': imageAssetId, 'layout': layout, 'textColor': textColor, 'backgroundColor': backgroundColor};
  factory ThumbnailDesign.fromJson(Map<String, dynamic> j) => ThumbnailDesign(title: j['title'] as String? ?? '', subtitle: j['subtitle'] as String? ?? '', imageAssetId: j['imageAssetId'] as String?, layout: j['layout'] as String? ?? 'Klasik', textColor: j['textColor'] as String? ?? '#FFFFFF', backgroundColor: j['backgroundColor'] as String? ?? '#171923');
}

class ExportSettings {
  const ExportSettings({this.resolution = StudioResolution.p1080, this.aspectRatio = StudioAspectRatio.landscape16x9, this.format = 'MP4', this.quality = 'Tinggi', this.frameRate = 30});
  final StudioResolution resolution;
  final StudioAspectRatio aspectRatio;
  final String format, quality;
  final int frameRate;
  Map<String, Object?> toJson() => {'resolution': resolution.name, 'aspectRatio': aspectRatio.name, 'format': format, 'quality': quality, 'frameRate': frameRate};
  factory ExportSettings.fromJson(Map<String, dynamic> j) => ExportSettings(
    resolution: StudioResolution.values.firstWhere((v) => v.name == j['resolution'], orElse: () => StudioResolution.p1080),
    aspectRatio: StudioAspectRatio.values.firstWhere((v) => v.name == j['aspectRatio'], orElse: () => StudioAspectRatio.landscape16x9),
    format: j['format'] as String? ?? 'MP4', quality: j['quality'] as String? ?? 'Tinggi', frameRate: (j['frameRate'] as num?)?.toInt() ?? 30,
  );
}

class StudioProject {
  const StudioProject({required this.id, required this.title, required this.createdAt, required this.updatedAt, this.topic = '', this.script = '', this.language = 'id', this.aspectRatio = StudioAspectRatio.landscape16x9, this.resolution = StudioResolution.p1080, this.assets = const [], this.scenes = const [], this.timeline = const [], this.subtitles = const [], this.characters = const [], this.productAds = const [], this.thumbnail = const ThumbnailDesign(), this.exportSettings = const ExportSettings()});
  final String id, title, topic, script, language;
  final DateTime createdAt, updatedAt;
  final StudioAspectRatio aspectRatio;
  final StudioResolution resolution;
  final List<MediaAsset> assets;
  final List<StoryScene> scenes;
  final List<TimelineClip> timeline;
  final List<SubtitleCue> subtitles;
  final List<CharacterProfile> characters;
  final List<ProductAdBrief> productAds;
  final ThumbnailDesign thumbnail;
  final ExportSettings exportSettings;
  StudioProject copyWith({String? title, String? topic, String? script, String? language, StudioAspectRatio? aspectRatio, StudioResolution? resolution, List<MediaAsset>? assets, List<StoryScene>? scenes, List<TimelineClip>? timeline, List<SubtitleCue>? subtitles, List<CharacterProfile>? characters, List<ProductAdBrief>? productAds, ThumbnailDesign? thumbnail, ExportSettings? exportSettings, DateTime? updatedAt}) => StudioProject(id: id, title: title ?? this.title, createdAt: createdAt, updatedAt: updatedAt ?? DateTime.now(), topic: topic ?? this.topic, script: script ?? this.script, language: language ?? this.language, aspectRatio: aspectRatio ?? this.aspectRatio, resolution: resolution ?? this.resolution, assets: assets ?? this.assets, scenes: scenes ?? this.scenes, timeline: timeline ?? this.timeline, subtitles: subtitles ?? this.subtitles, characters: characters ?? this.characters, productAds: productAds ?? this.productAds, thumbnail: thumbnail ?? this.thumbnail, exportSettings: exportSettings ?? this.exportSettings);
  Map<String, Object?> toJson() => {'schemaVersion': 1, 'id': id, 'title': title, 'createdAt': createdAt.toIso8601String(), 'updatedAt': updatedAt.toIso8601String(), 'topic': topic, 'script': script, 'language': language, 'aspectRatio': aspectRatio.name, 'resolution': resolution.name, 'assets': assets.map((e) => e.toJson()).toList(), 'scenes': scenes.map((e) => e.toJson()).toList(), 'timeline': timeline.map((e) => e.toJson()).toList(), 'subtitles': subtitles.map((e) => e.toJson()).toList(), 'characters': characters.map((e) => e.toJson()).toList(), 'productAds': productAds.map((e) => e.toJson()).toList(), 'thumbnail': thumbnail.toJson(), 'exportSettings': exportSettings.toJson()};
  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());
  factory StudioProject.fromJson(Map<String, dynamic> j) {
    if ((j['schemaVersion'] as num?)?.toInt() != 1) throw const FormatException('Versi format proyek tidak didukung.');
    return StudioProject(id: j['id'] as String, title: j['title'] as String, createdAt: DateTime.parse(j['createdAt'] as String), updatedAt: DateTime.parse(j['updatedAt'] as String), topic: j['topic'] as String? ?? '', script: j['script'] as String? ?? '', language: j['language'] as String? ?? 'id', aspectRatio: StudioAspectRatio.values.firstWhere((v) => v.name == j['aspectRatio']), resolution: StudioResolution.values.firstWhere((v) => v.name == j['resolution']), assets: (j['assets'] as List? ?? []).map((e) => MediaAsset.fromJson(Map<String, dynamic>.from(e as Map))).toList(), scenes: (j['scenes'] as List? ?? []).map((e) => StoryScene.fromJson(Map<String, dynamic>.from(e as Map))).toList(), timeline: (j['timeline'] as List? ?? []).map((e) => TimelineClip.fromJson(Map<String, dynamic>.from(e as Map))).toList(), subtitles: (j['subtitles'] as List? ?? []).map((e) => SubtitleCue.fromJson(Map<String, dynamic>.from(e as Map))).toList(), characters: (j['characters'] as List? ?? []).map((e) => CharacterProfile.fromJson(Map<String, dynamic>.from(e as Map))).toList(), productAds: (j['productAds'] as List? ?? []).map((e) => ProductAdBrief.fromJson(Map<String, dynamic>.from(e as Map))).toList(), thumbnail: ThumbnailDesign.fromJson(Map<String, dynamic>.from(j['thumbnail'] as Map? ?? {})), exportSettings: ExportSettings.fromJson(Map<String, dynamic>.from(j['exportSettings'] as Map? ?? {})));
  }
  factory StudioProject.decode(String source) => StudioProject.fromJson(jsonDecode(source) as Map<String, dynamic>);
}
