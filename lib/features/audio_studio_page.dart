import 'package:flutter/material.dart';

import '../data/project_store.dart';
import '../domain/studio_project.dart';

class AudioStudioPage extends StatefulWidget {
  const AudioStudioPage({super.key});

  @override
  State<AudioStudioPage> createState() => _AudioStudioPageState();
}

class _AudioStudioPageState extends State<AudioStudioPage> {
  final _store = ProjectStore();
  List<StudioProject> _projects = [];
  StudioProject? _project;
  String? _assetId;
  int _track = 1;
  int _start = 0;
  int _duration = 30;
  int _fadeIn = 0;
  int _fadeOut = 0;
  double _gain = 1;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final items = await _store.listProjects();
      if (!mounted) return;
      setState(() {
        _projects = items;
        final id = _project?.id;
        final found = items.where((p) => p.id == id);
        _project = found.isNotEmpty ? found.first : (items.isEmpty ? null : items.first);
        final audio = _audioAssets;
        if (!audio.any((a) => a.id == _assetId)) {
          _assetId = audio.isEmpty ? null : audio.first.id;
        }
      });
    } catch (e) {
      if (mounted) setState(() => _message = 'Gagal memuat proyek: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<MediaAsset> get _audioAssets => (_project?.assets ?? const <MediaAsset>[])
      .where((a) => a.kind == MediaKind.audio || a.kind == MediaKind.voiceover)
      .toList();

  Future<void> _addAudio() async {
    final p = _project;
    final id = _assetId;
    if (p == null || id == null) {
      setState(() => _message = 'Impor musik atau suara melalui Project Manager terlebih dahulu.');
      return;
    }
    if (_duration < 1 || _fadeIn + _fadeOut > _duration) {
      setState(() => _message = 'Total fade-in dan fade-out tidak boleh melebihi durasi klip.');
      return;
    }
    final clip = TimelineClip(
      id: 'audio_${DateTime.now().microsecondsSinceEpoch}',
      assetId: id,
      track: _track,
      startMs: _start * 1000,
      durationMs: _duration * 1000,
      volume: _gain,
      fadeInMs: _fadeIn * 1000,
      fadeOutMs: _fadeOut * 1000,
    );
    await _save(p.copyWith(timeline: [...p.timeline, clip]));
  }

  Future<void> _save(StudioProject updated) async {
    setState(() { _busy = true; _message = null; });
    try {
      await _store.save(updated);
      if (!mounted) return;
      setState(() {
        _project = updated;
        _projects = _projects.map((p) => p.id == updated.id ? updated : p).toList();
        _message = 'Pengaturan audio tersimpan ke proyek.';
      });
    } catch (e) {
      if (mounted) setState(() => _message = 'Gagal menyimpan audio: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _update(TimelineClip old, TimelineClip updated) async {
    final p = _project;
    if (p == null) return;
    await _save(p.copyWith(timeline: p.timeline.map((c) => c.id == old.id ? updated : c).toList()));
  }

  Future<void> _remove(TimelineClip clip) async {
    final p = _project;
    if (p == null) return;
    await _save(p.copyWith(timeline: p.timeline.where((c) => c.id != clip.id).toList()));
  }

  @override
  Widget build(BuildContext context) {
    final p = _project;
    final audioClips = (p?.timeline ?? const <TimelineClip>[])
        .where((c) => p!.assets.any((a) => a.id == c.assetId && (a.kind == MediaKind.audio || a.kind == MediaKind.voiceover)))
        .toList()
      ..sort((a, b) => a.startMs.compareTo(b.startMs));
    return Scaffold(
      appBar: AppBar(title: const Text('Audio Studio')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Kelola musik latar dan voice-over pada timeline: posisi, durasi, gain, fade-in, dan fade-out. Pengaturan disimpan lokal ke proyek.'),
          const SizedBox(height: 12),
          if (_projects.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Buat proyek terlebih dahulu di Project Manager.')))
          else
            DropdownButtonFormField<String>(
              initialValue: p?.id,
              decoration: const InputDecoration(labelText: 'Proyek', border: OutlineInputBorder()),
              items: _projects.map((x) => DropdownMenuItem(value: x.id, child: Text(x.title))).toList(),
              onChanged: _busy ? null : (id) {
                setState(() {
                  final matches = _projects.where((x) => x.id == id);
                  _project = matches.isEmpty ? null : matches.first;
                  _assetId = _audioAssets.isEmpty ? null : _audioAssets.first.id;
                });
              },
            ),
          const SizedBox(height: 12),
          if (p != null && _audioAssets.isNotEmpty) ...[
            DropdownButtonFormField<String>(
              initialValue: _assetId,
              decoration: const InputDecoration(labelText: 'Musik / voice-over', border: OutlineInputBorder()),
              items: _audioAssets.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name, overflow: TextOverflow.ellipsis))).toList(),
              onChanged: (v) => setState(() => _assetId = v),
            ),
            _intSlider('Track audio', _track, 1, 5, (v) => setState(() => _track = v)),
            _intSlider('Posisi mulai', _start, 0, 3600, (v) => setState(() => _start = v), unit: ' dtk'),
            _intSlider('Durasi klip', _duration, 1, 3600, (v) => setState(() => _duration = v), unit: ' dtk'),
            Text('Gain / volume: ${(_gain * 100).round()}%'),
            Slider(value: _gain, min: 0, max: 1, divisions: 20, onChanged: (v) => setState(() => _gain = v)),
            _intSlider('Fade-in', _fadeIn, 0, _duration, (v) => setState(() => _fadeIn = v), unit: ' dtk'),
            _intSlider('Fade-out', _fadeOut, 0, _duration, (v) => setState(() => _fadeOut = v), unit: ' dtk'),
            FilledButton.icon(onPressed: _busy ? null : _addAudio, icon: const Icon(Icons.add), label: const Text('Tambahkan audio ke timeline')),
          ] else if (p != null)
            const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('Belum ada aset audio. Impor musik atau voice-over di Project Manager.'))),
          if (_message != null) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(_message!)),
          const SizedBox(height: 16),
          Text('Klip audio pada proyek (${audioClips.length})', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          if (audioClips.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('Belum ada klip audio.')))
          else
            ...audioClips.map((clip) {
              final matches = p!.assets.where((a) => a.id == clip.assetId);
              final name = matches.isEmpty ? 'Aset hilang' : matches.first.name;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700))),
                      IconButton(onPressed: _busy ? null : () => _remove(clip), icon: const Icon(Icons.delete_outline)),
                    ]),
                    Text('Mulai ${clip.startMs ~/ 1000} dtk • Durasi ${clip.durationMs ~/ 1000} dtk • Track ${clip.track + 1}'),
                    Text('Gain ${(clip.volume * 100).round()}% • Fade-in ${clip.fadeInMs ~/ 1000} dtk • Fade-out ${clip.fadeOutMs ~/ 1000} dtk'),
                    _ExistingAudioEditor(clip: clip, enabled: !_busy, onChanged: (v) => _update(clip, v)),
                  ]),
                ),
              );
            }),
          if (_busy) const LinearProgressIndicator(),
          const SizedBox(height: 12),
          const Text('Catatan: halaman ini mengatur metadata klip audio. Proses mixing, penerapan fade pada gelombang suara, dan render audio final belum aktif sampai mesin render terintegrasi di Export Studio.'),
        ],
      ),
    );
  }

  Widget _intSlider(String label, int value, int min, int max, ValueChanged<int> onChanged, {String unit = ''}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$label: $value$unit'),
      Slider(value: value.clamp(min, max).toDouble(), min: min.toDouble(), max: max.toDouble(), divisions: (max - min).clamp(1, 100), onChanged: _busy ? null : (v) => onChanged(v.round())),
    ]);
  }
}

class _ExistingAudioEditor extends StatelessWidget {
  const _ExistingAudioEditor({required this.clip, required this.enabled, required this.onChanged});
  final TimelineClip clip;
  final bool enabled;
  final ValueChanged<TimelineClip> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Volume ${(clip.volume * 100).round()}%'),
      Slider(value: clip.volume.clamp(0.0, 1.0).toDouble(), min: 0, max: 1, divisions: 20, onChanged: enabled ? (v) => onChanged(_copy(volume: v)) : null),
      _slider('Fade-in', clip.fadeInMs, (v) => onChanged(_copy(fadeInMs: v))),
      _slider('Fade-out', clip.fadeOutMs, (v) => onChanged(_copy(fadeOutMs: v))),
    ]);
  }

  TimelineClip _copy({double? volume, int? fadeInMs, int? fadeOutMs}) => TimelineClip(
    id: clip.id, assetId: clip.assetId, track: clip.track, startMs: clip.startMs,
    durationMs: clip.durationMs, trimStartMs: clip.trimStartMs,
    volume: volume ?? clip.volume, fadeInMs: fadeInMs ?? clip.fadeInMs,
    fadeOutMs: fadeOutMs ?? clip.fadeOutMs,
  );

  Widget _slider(String label, int value, ValueChanged<int> changed) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$label: ${value ~/ 1000} dtk'),
      Slider(value: value.clamp(0, clip.durationMs).toDouble(), min: 0, max: clip.durationMs.toDouble(), divisions: (clip.durationMs ~/ 1000).clamp(1, 100), onChanged: enabled ? (v) => changed(v.round()) : null),
    ],
  );
}
