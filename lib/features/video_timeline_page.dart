import 'package:flutter/material.dart';

import '../data/project_store.dart';
import '../domain/studio_project.dart';

class VideoTimelinePage extends StatefulWidget {
  const VideoTimelinePage({super.key});

  @override
  State<VideoTimelinePage> createState() => _VideoTimelinePageState();
}

class _VideoTimelinePageState extends State<VideoTimelinePage> {
  final _store = ProjectStore();
  List<StudioProject> _projects = [];
  StudioProject? _project;
  String? _assetId;
  String? _sceneId;
  int _track = 0;
  int _startSeconds = 0;
  int _durationSeconds = 5;
  int _trimSeconds = 0;
  double _volume = 1;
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
      final projects = await _store.listProjects();
      if (!mounted) return;
      setState(() {
        _projects = projects;
        final selectedId = _project?.id;
        final matches = projects.where((p) => p.id == selectedId);
        _project = matches.isNotEmpty ? matches.first : (projects.isEmpty ? null : projects.first);
        final assets = _project?.assets ?? const <MediaAsset>[];
        if (!assets.any((a) => a.id == _assetId)) {
          _assetId = assets.isEmpty ? null : assets.first.id;
        }
      });
    } catch (e) {
      if (mounted) setState(() => _message = 'Gagal memuat timeline: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addClip() async {
    final project = _project;
    final assetId = _assetId;
    if (project == null || assetId == null) {
      setState(() => _message = 'Pilih proyek dan aset media terlebih dahulu.');
      return;
    }
    if (_durationSeconds < 1 || _startSeconds < 0 || _trimSeconds < 0) {
      setState(() => _message = 'Durasi, posisi, dan trim harus valid.');
      return;
    }
    final clip = TimelineClip(
      id: 'clip_${DateTime.now().microsecondsSinceEpoch}',
      assetId: assetId,
      track: _track,
      startMs: _startSeconds * 1000,
      durationMs: _durationSeconds * 1000,
      trimStartMs: _trimSeconds * 1000,
      volume: _volume,
      sceneId: _sceneId,
    );
    await _save(project.copyWith(timeline: [...project.timeline, clip]));
  }

  Future<void> _updateClip(TimelineClip old, TimelineClip updated) async {
    final project = _project;
    if (project == null) return;
    final clips = project.timeline.map((c) => c.id == old.id ? updated : c).toList();
    await _save(project.copyWith(timeline: clips));
  }

  Future<void> _removeClip(TimelineClip clip) async {
    final project = _project;
    if (project == null) return;
    await _save(project.copyWith(timeline: project.timeline.where((c) => c.id != clip.id).toList()));
  }

  Future<void> _save(StudioProject updated) async {
    setState(() { _busy = true; _message = null; });
    try {
      await _store.save(updated);
      if (!mounted) return;
      setState(() {
        _project = updated;
        _projects = _projects.map((p) => p.id == updated.id ? updated : p).toList();
        _message = 'Perubahan timeline tersimpan secara lokal.';
      });
    } catch (e) {
      if (mounted) setState(() => _message = 'Gagal menyimpan timeline: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final project = _project;
    final assets = project?.assets ?? const <MediaAsset>[];
    final clips = [...?project?.timeline]..sort((a, b) {
      final trackOrder = a.track.compareTo(b.track);
      return trackOrder != 0 ? trackOrder : a.startMs.compareTo(b.startMs);
    });
    return Scaffold(
      appBar: AppBar(
        title: const Text('Video Editor • Timeline'),
        actions: [IconButton(onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Susun klip multi-track, atur posisi, trim awal, durasi, dan volume. Perubahan disimpan ke proyek lokal.'),
          const SizedBox(height: 14),
          if (_projects.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Belum ada proyek. Buat proyek dan impor media melalui Project Manager.')))
          else
            DropdownButtonFormField<String>(
              initialValue: project?.id,
              decoration: const InputDecoration(labelText: 'Proyek', border: OutlineInputBorder()),
              items: _projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.title))).toList(),
              onChanged: _busy ? null : (id) {
                setState(() {
                  final matches = _projects.where((p) => p.id == id);
                  _project = matches.isEmpty ? null : matches.first;
                  _assetId = _project?.assets.isNotEmpty == true ? _project!.assets.first.id : null;
                  _sceneId = null;
                });
              },
            ),
          const SizedBox(height: 12),
          if (project != null && assets.isNotEmpty) ...[
            DropdownButtonFormField<String>(
              initialValue: _assetId,
              decoration: const InputDecoration(labelText: 'Aset media', border: OutlineInputBorder()),
              items: assets.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.name} • ${a.kind.name}', overflow: TextOverflow.ellipsis))).toList(),
              onChanged: (v) => setState(() => _assetId = v),
            ),
            const SizedBox(height: 12),
            _numberSlider('Track', _track, 0, 5, (v) => setState(() => _track = v)),
            _numberSlider('Posisi mulai', _startSeconds, 0, 600, (v) => setState(() => _startSeconds = v), suffix: ' dtk'),
            _numberSlider('Trim awal sumber', _trimSeconds, 0, 300, (v) => setState(() => _trimSeconds = v), suffix: ' dtk'),
            _numberSlider('Durasi klip', _durationSeconds, 1, 600, (v) => setState(() => _durationSeconds = v), suffix: ' dtk'),
            Text('Volume klip: ${(_volume * 100).round()}%'),
            Slider(value: _volume, min: 0, max: 1, divisions: 20, onChanged: (v) => setState(() => _volume = v)),
            if (project.scenes.isNotEmpty) DropdownButtonFormField<String?>(
              initialValue: _sceneId,
              decoration: const InputDecoration(labelText: 'Hubungkan adegan Motion Studio (opsional)', border: OutlineInputBorder()),
              items: [const DropdownMenuItem<String?>(value: null, child: Text('Tanpa adegan')), ...project.scenes.map((s) => DropdownMenuItem<String?>(value: s.id, child: Text(s.title, overflow: TextOverflow.ellipsis)))],
              onChanged: _busy ? null : (v) => setState(() => _sceneId = v),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(onPressed: _busy ? null : _addClip, icon: const Icon(Icons.add), label: const Text('Tambahkan ke timeline')),
          ] else if (project != null)
            const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('Proyek ini belum memiliki media. Impor media di Project Manager.'))),
          if (_message != null) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(_message!)),
          const SizedBox(height: 16),
          Text('Timeline • ${clips.length} klip', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          if (clips.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Belum ada klip pada timeline.')))
          else
            ...clips.map((clip) {
              final matches = assets.where((a) => a.id == clip.assetId);
              final asset = matches.isEmpty ? null : matches.first;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(asset?.name ?? 'Aset tidak ditemukan', style: const TextStyle(fontWeight: FontWeight.w700))),
                      IconButton(tooltip: 'Hapus klip', onPressed: _busy ? null : () => _removeClip(clip), icon: const Icon(Icons.delete_outline)),
                    ]),
                    Text('Track ${clip.track + 1} • Mulai ${(clip.startMs / 1000).toStringAsFixed(1)} dtk • Durasi ${(clip.durationMs / 1000).toStringAsFixed(1)} dtk'),
                    const SizedBox(height: 8),
                    _ClipEditor(clip: clip, scenes: project?.scenes ?? const [], enabled: !_busy, onChanged: (v) => _updateClip(clip, v)),
                  ]),
                ),
              );
            }),
          if (_busy) const LinearProgressIndicator(),
        ],
      ),
    );
  }

  Widget _numberSlider(String label, int value, int min, int max, ValueChanged<int> onChanged, {String suffix = ''}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$label: $value$suffix'),
      Slider(value: value.toDouble(), min: min.toDouble(), max: max.toDouble(), divisions: max - min, onChanged: (v) => onChanged(v.round())),
    ]);
  }
}

class _ClipEditor extends StatelessWidget {
  const _ClipEditor({required this.clip, required this.scenes, required this.enabled, required this.onChanged});
  final TimelineClip clip;
  final List<StoryScene> scenes;
  final bool enabled;
  final ValueChanged<TimelineClip> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      if (scenes.isNotEmpty) DropdownButtonFormField<String?>(
        initialValue: scenes.any((s) => s.id == clip.sceneId) ? clip.sceneId : null,
        decoration: const InputDecoration(labelText: 'Adegan terkait', isDense: true),
        items: [const DropdownMenuItem<String?>(value: null, child: Text('Tanpa adegan')), ...scenes.map((s) => DropdownMenuItem<String?>(value: s.id, child: Text(s.title)))],
        onChanged: enabled ? (v) => onChanged(_copy(sceneId: v, clearScene: v == null)) : null,
      ),
      DropdownButtonFormField<int>(
        initialValue: clip.track,
        decoration: const InputDecoration(labelText: 'Track', isDense: true),
        items: List.generate(6, (i) => DropdownMenuItem(value: i, child: Text('Track ${i + 1}'))),
        onChanged: enabled ? (v) { if (v != null) onChanged(_copy(track: v)); } : null,
      ),
      _slider('Posisi mulai', clip.startMs ~/ 1000, 0, 600, (v) => onChanged(_copy(startMs: v * 1000))),
      _slider('Trim awal', clip.trimStartMs ~/ 1000, 0, 300, (v) => onChanged(_copy(trimStartMs: v * 1000))),
      _slider('Durasi', (clip.durationMs ~/ 1000).clamp(1, 600), 1, 600, (v) => onChanged(_copy(durationMs: v * 1000))),
      Text('Volume ${(clip.volume * 100).round()}%'),
      Slider(value: clip.volume.clamp(0.0, 1.0).toDouble(), min: 0, max: 1, divisions: 20, onChanged: enabled ? (v) => onChanged(_copy(volume: v)) : null),
    ]);
  }

  TimelineClip _copy({int? track, int? startMs, int? trimStartMs, int? durationMs, double? volume, String? sceneId, bool clearScene = false}) => TimelineClip(
    id: clip.id, assetId: clip.assetId, track: track ?? clip.track,
    startMs: startMs ?? clip.startMs, trimStartMs: trimStartMs ?? clip.trimStartMs,
    durationMs: durationMs ?? clip.durationMs, volume: volume ?? clip.volume,
    fadeInMs: clip.fadeInMs, fadeOutMs: clip.fadeOutMs,
    sceneId: clearScene ? null : (sceneId ?? clip.sceneId),
  );

  Widget _slider(String label, int value, int min, int max, ValueChanged<int> onChanged) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$label: $value dtk'),
      Slider(value: value.clamp(min, max).toDouble(), min: min.toDouble(), max: max.toDouble(), divisions: max - min, onChanged: enabled ? (v) => onChanged(v.round()) : null),
    ],
  );
}
