import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../domain/studio_project.dart';

class SubtitleService {
  List<SubtitleCue> parseSrt(String source) {
    final normalized = source.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();
    if (normalized.isEmpty) return [];
    final blocks = normalized.split(RegExp(r'\n\s*\n'));
    final cues = <SubtitleCue>[];
    for (final block in blocks) {
      final lines = block.split('\n');
      final timeIndex = lines.indexWhere((line) => line.contains('-->'));
      if (timeIndex < 0 || timeIndex + 1 >= lines.length) {
        throw FormatException('Blok subtitle tidak memiliki baris waktu atau teks.');
      }
      final times = lines[timeIndex].split('-->');
      if (times.length != 2) throw const FormatException('Format rentang waktu SRT tidak valid.');
      final start = _parseTime(times[0].trim());
      final end = _parseTime(times[1].trim().split(RegExp(r'\s+')).first);
      if (end <= start) throw const FormatException('Waktu akhir subtitle harus setelah waktu mulai.');
      final text = lines.skip(timeIndex + 1).join('\n').trim();
      if (text.isEmpty) throw const FormatException('Teks subtitle tidak boleh kosong.');
      cues.add(SubtitleCue(id: 'sub_${cues.length}_${start}', startMs: start, endMs: end, text: text));
    }
    cues.sort((a, b) => a.startMs.compareTo(b.startMs));
    return cues;
  }

  String toSrt(List<SubtitleCue> cues) {
    final sorted = [...cues]..sort((a, b) => a.startMs.compareTo(b.startMs));
    return sorted.asMap().entries.map((entry) {
      final cue = entry.value;
      if (cue.startMs < 0 || cue.endMs <= cue.startMs || cue.text.trim().isEmpty) {
        throw const FormatException('Subtitle memiliki waktu atau teks yang tidak valid.');
      }
      return '${entry.key + 1}\n${_formatTime(cue.startMs)} --> ${_formatTime(cue.endMs)}\n${cue.text.trim()}';
    }).join('\n\n') + (sorted.isEmpty ? '' : '\n');
  }

  Future<String> exportToProject(String projectId, List<SubtitleCue> cues) async {
    final root = await getApplicationDocumentsDirectory();
    final safeId = projectId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final dir = Directory('${root.path}${Platform.pathSeparator}YouTubeForge${Platform.pathSeparator}Exports${Platform.pathSeparator}$safeId');
    await dir.create(recursive: true);
    final file = File('${dir.path}${Platform.pathSeparator}subtitles.srt');
    await file.writeAsString(toSrt(cues), flush: true);
    return file.path;
  }

  int _parseTime(String value) {
    final match = RegExp(r'^(?:(\d+):)?(\d{2}):(\d{2})[,.](\d{3})$').firstMatch(value);
    if (match == null) throw FormatException('Timestamp SRT tidak valid: $value');
    final hours = int.parse(match.group(1) ?? '0');
    final minutes = int.parse(match.group(2)!);
    final seconds = int.parse(match.group(3)!);
    final millis = int.parse(match.group(4)!);
    if (minutes > 59 || seconds > 59) throw FormatException('Timestamp di luar rentang: $value');
    return ((hours * 3600 + minutes * 60 + seconds) * 1000) + millis;
  }

  String _formatTime(int ms) {
    final hours = ms ~/ 3600000;
    final minutes = (ms ~/ 60000) % 60;
    final seconds = (ms ~/ 1000) % 60;
    final millis = ms % 1000;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(hours)}:${two(minutes)}:${two(seconds)},${millis.toString().padLeft(3, '0')}';
  }
}
