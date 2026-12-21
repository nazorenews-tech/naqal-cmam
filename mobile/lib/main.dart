import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'core/l10n/app_localizations.dart';
import 'core/services/photo_repository.dart';
import 'core/theme/aura_theme.dart';
import 'features/home/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = PhotoRepository();
  await repo.load();
  runApp(
    ChangeNotifierProvider.value(
      value: repo,
      child: const AuraAiCameraApp(),
    ),
  );
}

class AuraAiCameraApp extends StatefulWidget {
  const AuraAiCameraApp({super.key});

  @override
  State<AuraAiCameraApp> createState() => _AuraAiCameraAppState();
}

class _AuraAiCameraAppState extends State<AuraAiCameraApp> {
  Locale _locale = const Locale('ar');

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AURA AI CAMERA',
      debugShowCheckedModeBanner: false,
      theme: AuraTheme.darkTheme(),
      locale: _locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: HomeScreen(
        onLocaleChanged: (loc) => setState(() => _locale = loc),
      ),
    );
  }
}
