import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/aura_theme.dart';
import '../../widgets/glass_card.dart';
import '../assistant/ai_assistant_screen.dart';
import '../camera/pro_camera_screen.dart';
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
    return Scaffold(
      appBar: AppBar(
        title: Text(l.appTitle, style: const TextStyle(letterSpacing: 1.8, fontWeight: FontWeight.bold)),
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
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              l.tagline,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AuraTheme.skyLight, fontSize: 15),
            ),
            const SizedBox(height: 20),
            GlassCard(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProCameraScreen()),
              ),
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: const BoxDecoration(
                      color: AuraTheme.skyAccent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.camera_alt_rounded, size: 36, color: Colors.black),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l.openCamera,
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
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
          Icon(icon, size: 32, color: AuraTheme.skyAccent),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
