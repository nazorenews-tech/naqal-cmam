# دليل جاهزية النشر على المتاجر (Store Release Guide)

## Google Play Store (Android)

1. إنشاء مفتاح توقيع Release (`upload-keystore.jks`) وحفظه خارج المستودع.
2. إضافة الأسرار الأربعة إلى GitHub Secrets (راجع `API_KEYS_SETUP.md`).
3. إضافة Git Tag مثل `v1.0.0` ثم `git push origin v1.0.0`.
4. سيبني GitHub Actions ملف `app-release.aab` تلقائياً ويرفقه في Artifacts والـ Release.
5. متطلبات Google Play المتبقية قبل النشر:
   - أيقونة التطبيق (`512x512`) و Feature Graphic (`1024x500`).
   - لقطات شاشة (Screenshots) من جهاز حقيقي.
   - سياسة خصوصية مستضافة على رابط عام (توضح متى تُرفع الصور إلى خوادم AI).
   - نموذج أمان البيانات (Data Safety) لتوضيح استخدام الكاميرا والصور والشبكة.

## Apple App Store (iOS)

> لا يمكن إنتاج ملف `.ipa` نهائي موقّع من بيئة Linux. يجب استخدام بيئة `macOS` مع `Xcode` أو GitHub Actions runner `macos-latest` مع شهادات Apple Developer.

1. فتح `mobile/ios/Runner.xcworkspace` في Xcode على macOS.
2. ضبط **Bundle Identifier** (مثال: `com.aura.aicamera`).
3. تفعيل التوقيع التلقائي بحساب Apple Developer.
4. التأكد من أذونات `Info.plist` (مُعدّة مسبقاً):
   - `NSCameraUsageDescription`
   - `NSPhotoLibraryUsageDescription`
   - `NSPhotoLibraryAddUsageDescription`
5. تنفيذ `Product -> Archive` ثم الرفع إلى **TestFlight** للاختبار قبل المراجعة النهائية.
