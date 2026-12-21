import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/services/aura_api_client.dart';

class SettingsScreen extends StatefulWidget {
  final ValueChanged<Locale> onLocaleChanged;
  const SettingsScreen({super.key, required this.onLocaleChanged});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _api = AuraApiClient();
  String _healthStatus = 'غير مفحوص';

  Future<void> _checkServer() async {
    try {
      final res = await _api.checkHealth();
      setState(() {
        _healthStatus = 'متصل (${res['provider_mode']}) — ${res['providers']}';
      });
    } catch (e) {
      setState(() => _healthStatus = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            title: const Text('اللغة / Language'),
            subtitle: Text(l.isAr ? 'العربية (RTL)' : 'English (LTR)'),
            trailing: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'ar', label: Text('AR')),
                ButtonSegment(value: 'en', label: Text('EN')),
              ],
              selected: {l.locale.languageCode},
              onSelectionChanged: (s) => widget.onLocaleChanged(Locale(s.first)),
            ),
          ),
          const Divider(),
          ListTile(
            title: const Text('رابط الخادم (Backend URL)'),
            subtitle: const Text(AppConfig.apiBaseUrl),
            trailing: IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _checkServer,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(_healthStatus, style: const TextStyle(fontSize: 13)),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('الخصوصية والأمان'),
            subtitle: Text(l.privacyNotice),
          ),
        ],
      ),
    );
  }
}
