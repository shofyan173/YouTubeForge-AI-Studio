import 'package:flutter/material.dart';
import 'features/ai_studio_pages.dart';
import 'features/studio_module_page.dart';
import 'features/project_manager_page.dart';
import 'features/storyboard_studio_page.dart';
import 'features/video_timeline_page.dart';
import 'features/subtitle_studio_page.dart';
import 'features/audio_studio_page.dart';
import 'features/character_studio_page.dart';
import 'features/product_advertisement_page.dart';
import 'features/image_studio_page.dart';
import 'features/voice_studio_page.dart';
import 'features/motion_studio_page.dart';
import 'features/thumbnail_studio_page.dart';
import 'features/export_studio_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const YouTubeForgeApp());
}

class YouTubeForgeApp extends StatelessWidget {
  const YouTubeForgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF7657F6);
    return MaterialApp(
      title: 'YouTubeForge AI Studio',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
          surface: const Color(0xFF11121A),
        ),
        scaffoldBackgroundColor: const Color(0xFF0B0C12),
        cardTheme: CardThemeData(
          color: const Color(0xFF171923),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF292B3A)),
          ),
        ),
      ),
      home: const StudioHomePage(),
    );
  }
}

class StudioHomePage extends StatelessWidget {
  const StudioHomePage({super.key});

  static const modules = <StudioModule>[
    StudioModule('AI Script Studio', 'Ide, riset, dan naskah video', Icons.edit_note),
    StudioModule('Storyboard Studio', 'Susun adegan dan alur visual', Icons.view_kanban_outlined),
    StudioModule('Image Studio', 'Buat dan kelola aset gambar', Icons.image_outlined),
    StudioModule('Voice Studio', 'Narasi, suara, dan text-to-speech', Icons.record_voice_over_outlined),
    StudioModule('Motion Studio', 'Gerakan kamera dan animasi', Icons.movie_creation_outlined),
    StudioModule('Video Editor', 'Timeline dan penyuntingan multi-track', Icons.video_library_outlined),
    StudioModule('Subtitle Studio', 'Transkripsi dan subtitle', Icons.subtitles_outlined),
    StudioModule('Audio Studio', 'Musik, efek, dan mixing audio', Icons.graphic_eq),
    StudioModule('Thumbnail Studio', 'Desain thumbnail YouTube', Icons.photo_size_select_actual_outlined),
    StudioModule('Export Studio', 'Render dan ekspor video', Icons.file_download_outlined),
    StudioModule('Project Manager', 'Proyek, autosave, dan transfer', Icons.folder_open_outlined),
    StudioModule('AI Provider Manager', 'Provider, model, dan API key', Icons.hub_outlined),
    StudioModule('Character Studio', 'Karakter virtual laki-laki/perempuan', Icons.face_retouching_natural),
    StudioModule('Product Advertisement', 'Produksi video promosi produk', Icons.campaign_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('YouTubeForge', style: TextStyle(fontWeight: FontWeight.w800)),
            Text('AI STUDIO', style: TextStyle(fontSize: 10, letterSpacing: 2.4)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Pengaturan',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AiProviderSettingsPage())),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 1100
              ? 4
              : constraints.maxWidth >= 700
                  ? 3
                  : constraints.maxWidth >= 440
                      ? 2
                      : 1;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF30245E), Color(0xFF171A2B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFF51418A)),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your complete content workspace',
                          style: TextStyle(color: Color(0xFFC7BDFD))),
                      SizedBox(height: 10),
                      Text('Dari ide menjadi video.',
                          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
                      SizedBox(height: 8),
                      Text(
                        'Rencanakan, produksi, edit, dan ekspor konten YouTube dalam satu tempat.',
                        style: TextStyle(color: Color(0xFFD0D0DC), height: 1.45),
                      ),
                      SizedBox(height: 18),
                      Row(
                        children: [
                          _StatusPill(icon: Icons.offline_bolt, label: 'Offline-first'),
                          SizedBox(width: 8),
                          _StatusPill(icon: Icons.devices, label: 'Android + Windows'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                const Text('Studio Modules',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('14 ruang kerja produksi konten',
                    style: TextStyle(color: Color(0xFF999BAA))),
                const SizedBox(height: 14),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: modules.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: 126,
                  ),
                  itemBuilder: (context, index) {
                    final module = modules[index];
                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          if (index == 2) {
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ImageStudioPage()));
                          } else if (index == 1) {
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StoryboardStudioPage()));
                          } else if (index == 0) {
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AiScriptStudioPage()));
                          } else if (index == 3) {
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VoiceStudioPage()));
                          } else if (index == 4) {
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MotionStudioPage()));
                          } else if (index == 5) {
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VideoTimelinePage()));
                          } else if (index == 6) {
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SubtitleStudioPage()));
                          } else if (index == 7) {
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AudioStudioPage()));
                          } else if (index == 8) {
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ThumbnailStudioPage()));
                          } else if (index == 9) {
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ExportStudioPage()));
                          } else if (index == 10) {
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProjectManagerPage()));
                          } else if (index == 13) {
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProductAdvertisementPage()));
                          } else if (index == 12) {
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CharacterStudioPage()));
                          } else if (index == 11) {
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AiProviderSettingsPage()));
                          } else {
                            Navigator.of(context).push(MaterialPageRoute(builder: (_) => StudioModulePage(module: module.name)));
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(module.icon, color: const Color(0xFFB7A8FF), size: 25),
                              const Spacer(),
                              Text(module.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text(module.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 11, color: Color(0xFF9A9CAB))),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 22),
                const Text('Fondasi aplikasi',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Ruang kerja untuk seluruh 14 modul kini tersedia di navigasi. Integrasi mesin produksi media, penyimpanan lintas modul, serta pengujian Android dan Windows masih berlangsung; modul belum dinyatakan siap produksi.',
                      style: TextStyle(color: Color(0xFFB8BAC8), height: 1.5),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

}

class StudioModule {
  const StudioModule(this.name, this.description, this.icon);
  final String name;
  final String description;
  final IconData icon;
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0x33202030),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0x667F70C8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: const Color(0xFFD2C9FF)),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFFE0DCFA))),
        ],
      ),
    );
  }
}
