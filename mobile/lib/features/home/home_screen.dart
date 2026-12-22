import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/services/photo_repository.dart';
import '../../core/theme/aura_theme.dart';
import '../../widgets/glass_card.dart';
import '../assistant/ai_assistant_screen.dart';
import '../camera/pro_camera_screen.dart';
import '../enhance/smart_enhance_screen.dart';
import '../gallery/gallery_screen.dart';
import '../scanner/document_scanner_screen.dart';
import '../settings/settings_screen.dart';
import '../studio/ai_studio_screen.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<Locale> onLocaleChanged;
  const HomeScreen({super.key, required this.onLocaleChanged});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final recent = context.watch<PhotoRepository>().items.take(6).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l.appTitle,
          style: const TextStyle(letterSpacing: 1.8, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SettingsScreen(onLocaleChanged: onLocaleChanged),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              l.tagline,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AuraTheme.skyLight, fontSize: 14),
            ),
            const SizedBox(height: 16),
            // Primary Camera Launch Hero
            GlassCard(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProCameraScreen()),
              ),
              padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: const BoxDecoration(
                      color: AuraTheme.skyAccent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      size: 38,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l.openCamera,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      _quickModeChip(context, 'فيديو', Icons.videocam, CameraMode.video),
                      _quickModeChip(context, 'ليلي', Icons.nights_stay, CameraMode.night),
                      _quickModeChip(context, 'HDR', Icons.hdr_on, CameraMode.hdr),
                      _quickModeChip(context, 'سينمائي', Icons.movie_filter, CameraMode.cinematic),
                      _quickModeChip(context, 'بورتريه', Icons.portrait, CameraMode.portrait),
                      _quickModeChip(context, 'برو', Icons.tune, CameraMode.pro),
                    ],
                  ),
                ],
              ),
            ),
            if (recent.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Text(
                'آخر اللقطات',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 86,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: recent.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final item = recent[i];
                    return GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SmartEnhanceScreen(photo: item),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.file(
                          File(item.latestPath),
                          width: 86,
                          height: 86,
                          fit: BoxFit.cover,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 18),
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.25,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _Tile(
                  icon: Icons.photo_library_outlined,
                  title: l.gallery,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const GalleryScreen()),
                  ),
                ),
                _Tile(
                  icon: Icons.auto_awesome_outlined,
                  title: l.aiStudio,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AiStudioScreen()),
                  ),
                ),
                _Tile(
                  icon: Icons.document_scanner_outlined,
                  title: l.docScanner,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DocumentScannerScreen()),
                  ),
                ),
                _Tile(
                  icon: Icons.support_agent_outlined,
                  title: l.aiAssistant,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AiAssistantScreen()),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickModeChip(
    BuildContext context,
    String label,
    IconData icon,
    CameraMode mode,
  ) {
    return ActionChip(
      avatar: Icon(icon, size: 15, color: AuraTheme.skyAccent),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ProCameraScreen(initialMode: mode)),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  const _Tile({required this.icon, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 30, color: AuraTheme.skyAccent),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
