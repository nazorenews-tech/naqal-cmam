import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;
  AppLocalizations(this.locale);

  bool get isAr => locale.languageCode == 'ar';

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('ar'));
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  String get appTitle => 'AURA AI CAMERA';
  String get tagline =>
      isAr ? 'التقط الواقع. وارتقِ به لما هو أبعد.' : 'Capture Reality. Enhance Beyond.';
  String get openCamera => isAr ? 'فتح الكاميرا الاحترافية' : 'Open Pro Camera';
  String get smartEnhance => isAr ? 'تحسين ذكي' : 'SMART ENHANCE';
  String get compareOriginal => isAr ? 'مقارنة الأصل' : 'COMPARE ORIGINAL';
  String get aiEditor => isAr ? 'المحرر الذكي' : 'AI Photo Editor';
  String get aiEditorPrompt => isAr
      ? 'شنو التعديلات اللي تريد أسويها على صورتك؟'
      : 'What edits would you like me to make to your photo?';
  String get aiStudio => isAr ? 'استوديو الذكاء الاصطناعي' : 'AI Studio';
  String get docScanner => isAr ? 'ماسح المستندات' : 'Document Scanner';
  String get gallery => isAr ? 'معرض الصور' : 'Photo Library';
  String get aiAssistant => isAr ? 'مساعد التصوير' : 'AI Assistant';
  String get settings => isAr ? 'الإعدادات والخصوصية' : 'Settings & Privacy';
  String get restoreOriginal => isAr ? 'استعادة النسخة الأصلية' : 'Restore Original';
  String get privacyNotice => isAr
      ? 'يتم الاحتفاظ بالنسخة الأصلية دائماً على جهازك. لا تُرفع أي صورة للخادم إلا عند اختيارك لميزة تعتمد على الذكاء الاصطناعي السحابي.'
      : 'Original photos always stay on your device. Images are only uploaded when you choose a cloud AI feature.';
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['ar', 'en'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async => AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
