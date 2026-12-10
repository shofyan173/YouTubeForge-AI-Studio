import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../data/project_store.dart';
import '../domain/studio_project.dart';

class ImageStudioPage extends StatefulWidget {
  const ImageStudioPage({super.key});

  @override
  State<ImageStudioPage> createState() => _ImageStudioPageState();
}

class _ImageStudioPageState extends State<ImageStudioPage> {
  final _store = ProjectStore();
  List<StudioProject> _projects = [];
  StudioProject? _project;
  String? _selectedAssetId;
  bool _busy = false;
  String? _status;

  List<MediaAsset> get _images =>
      _project?.assets.where((asset) => asset.kind == MediaKind.image).toList() ??
      const [];

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  Future<void> _loadProjects() async {
    setState(() => _busy = true);
    try {
      final projects = await _store.listProjects();
      if (!mounted) return;
      setState(() {
        _projects = projects;
        _project = projects.isEmpty ? null : projects.first;
        _selectedAssetId = _images.isEmpty ? null : _images.first.id;
        _status = projects.isEmpty
            ? 'Buat proyek terlebih dahulu di Project Manager.'
            : null;
      });
    } catch (error) {
      if (mounted) setState(() => _status = 'Gagal memuat proyek: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importImages() async {
    final project = _project;
    if (project == null) return;
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      final selection = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: true,
        withData: false,
      );
      if (selection == null || selection.files.isEmpty) return;
      final root = await getApplicationSupportDirectory();
      final safeId = project.id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final folder = Directory(
        '${root.path}${Platform.pathSeparator}YouTubeForge'
        '${Platform.pathSeparator}Projects${Platform.pathSeparator}'
        '$safeId${Platform.pathSeparator}media',
      );
      await folder.create(recursive: true);
      final added = <MediaAsset>[];
      for (final picked in selection.files) {
        final sourcePath = picked.path;
        if (sourcePath == null || sourcePath.isEmpty) continue;
        final source = File(sourcePath);
        if (!await source.exists()) continue;
        final id = 'image_${DateTime.now().microsecondsSinceEpoch}_${added.length}';
        final safeName = picked.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
        final target = File(
          '${folder.path}${Platform.pathSeparator}${id}_$safeName',
        );
        await source.copy(target.path);
        added.add(MediaAsset(
          id: id,
          name: picked.name,
          path: target.path,
          kind: MediaKind.image,
          note: 'Diimpor melalui Image Studio; file asli tidak diubah.',
        ));
      }
      if (added.isEmpty) {
        setState(() => _status = 'Tidak ada gambar yang berhasil diimpor.');
        return;
      }
      final updated = project.copyWith(assets: [...project.assets, ...added]);
      await _store.save(updated);
      final refreshed = await _store.listProjects();
      if (!mounted) return;
      setState(() {
        _projects = refreshed;
        _project = refreshed.firstWhere((item) => item.id == updated.id);
        _selectedAssetId = added.first.id;
        _status = '${added.length} gambar berhasil ditambahkan ke pustaka proyek.';
      });
    } catch (error) {
      if (mounted) setState(() => _status = 'Impor gambar gagal: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _attachToScene() async {
    final project = _project;
    final assetId = _selectedAssetId;
    if (project == null || assetId == null || _images.isEmpty) return;
    if (project.scenes.isEmpty) {
      setState(() => _status =
          'Tambahkan adegan terlebih dahulu di Storyboard Studio.');
      return;
    }
    final sceneId = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Pilih adegan tujuan'),
        children: project.scenes
            .map((scene) => SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, scene.id),
                  child: Text(scene.title),
                ))
            .toList(),
      ),
    );
    if (sceneId == null) return;
    final scenes = project.scenes
        .map((scene) => scene.id == sceneId
            ? StoryScene(
                id: scene.id,
                title: scene.title,
                description: scene.description,
                narration: scene.narration,
                durationSeconds: scene.durationSeconds,
                imageAssetId: assetId,
                cameraMotion: scene.cameraMotion,
                motionIntensity: scene.motionIntensity,
                transition: scene.transition,
              )
            : scene)
        .toList();
    try {
      final updated = project.copyWith(scenes: scenes);
      await _store.save(updated);
      final refreshed = await _store.listProjects();
      if (!mounted) return;
      setState(() {
        _projects = refreshed;
        _project = refreshed.firstWhere((item) => item.id == updated.id);
        _status = 'Gambar berhasil dipasangkan ke adegan storyboard.';
      });
    } catch (error) {
      if (mounted) setState(() => _status = 'Gagal menyimpan storyboard: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _images.where((asset) => asset.id == _selectedAssetId);
    final asset = selected.isEmpty ? null : selected.first;
    final file = asset == null ? null : File(asset.path);
    final exists = file != null && file.existsSync();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Image Studio'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _busy ? null : _loadProjects,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Pustaka gambar lokal untuk aset video, storyboard, karakter, dan iklan. '
            'Gambar disalin ke penyimpanan aplikasi; file sumber tidak diubah.',
          ),
          const SizedBox(height: 14),
          if (_projects.isNotEmpty)
            DropdownButtonFormField<String>(
              initialValue: _project?.id,
              decoration: const InputDecoration(
                labelText: 'Proyek aktif',
                border: OutlineInputBorder(),
              ),
              items: _projects
                  .map((project) => DropdownMenuItem(
                        value: project.id,
                        child: Text(project.title),
                      ))
                  .toList(),
              onChanged: _busy
                  ? null
                  : (id) {
                      setState(() {
                        _project = _projects.firstWhere((p) => p.id == id);
                        _selectedAssetId =
                            _images.isEmpty ? null : _images.first.id;
                        _status = null;
                      });
                    },
            ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _busy || _project == null ? null : _importImages,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: const Text('Impor gambar dari perangkat'),
          ),
          const SizedBox(height: 14),
          Text('Pustaka gambar (${_images.length})',
              style: Theme.of(context).textTheme.titleMedium),
          if (_images.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text('Belum ada gambar. Impor JPG, PNG, atau gambar lain yang didukung perangkat.'),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _images.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemBuilder: (context, index) {
                final image = _images[index];
                final isSelected = image.id == _selectedAssetId;
                return InkWell(
                  onTap: () => setState(() => _selectedAssetId = image.id),
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).dividerColor,
                        width: isSelected ? 3 : 1,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.file(
                      File(image.path),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                );
              },
            ),
          if (asset != null) ...[
            const SizedBox(height: 14),
            Text(asset.name, style: Theme.of(context).textTheme.titleSmall),
            if (exists)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(file, fit: BoxFit.contain, height: 240),
              )
            else
              const Text('File gambar tidak ditemukan pada penyimpanan lokal.'),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy ? null : _attachToScene,
              icon: const Icon(Icons.add_to_photos_outlined),
              label: const Text('Gunakan pada adegan Storyboard'),
            ),
          ],
          if (_status != null) ...[
            const SizedBox(height: 12),
            Text(_status!),
          ],
          if (_busy) const LinearProgressIndicator(),
        ],
      ),
    );
  }
}
