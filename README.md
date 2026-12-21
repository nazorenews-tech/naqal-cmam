# AURA AI CAMERA

**"Capture Reality. Enhance Beyond."**

تطبيق كاميرا وتصوير بالذكاء الاصطناعي متعدد المنصات (Flutter + Python FastAPI) يجمع بين التصوير الاحترافي والتحرير الذكي بالمحادثة، مع معمارية تجارية نظيفة تحافظ على الصورة الأصلية وتفصل مفاتيح API تماماً عن تطبيق الهاتف.

---

## المعمارية والمكونات

- **`mobile/`**: تطبيق Flutter (Android / iOS) بواجهة **Dark Premium**، دعم كامل للعربية (`RTL`) والإنجليزية (`LTR`)، اكتشاف قدرات الكاميرا الحقيقية عبر `camera`، مقارنة `Before / After`، محرر ذكي بالمحادثة، استوديو AI، ماسح مستندات، ومكتبة صور تحفظ النسخة الأصلية دائماً.
- **`backend/`**: خادم **Python FastAPI** آمن يعمل كبوابة AI (`AI Provider Abstraction`) لتجنب الارتباط بمزود واحد، مع دعم **Gemini API** و**OpenAI API** وطبقة معالجة محلية واضحة (`local_enhancer.py`) عند غياب مفاتيح السحابة (دون اختلاق نتائج AI وهمية).
- **`.github/workflows/`**: مسارات CI/CD لبناء:
  - **Android Debug APK** و **Release APK / AAB** تلقائياً عبر GitHub Actions (مع حفظ الملفات في Artifacts وإصدار Release عند عمل Tag).
  - **Backend CI** لاختبار الخادم ومزودات الذكاء الاصطناعي.
  - **iOS Build Check** على بيئة `macOS` (التوقيع النهائي وملف IPA يتطلبان macOS + حساب Apple Developer).

---

## قاعدة الأمان والشفافية

1. **لا توجد مفاتيح API داخل التطبيق أو المستودع.** جميع المفاتيح توضع في `backend/.env` أو GitHub Secrets فقط.
2. **لا توجد نتائج ذكاء اصطناعي وهمية.** إذا لم يتم ضبط مفتاح API لميزة تعتمد على السحابة، يرجع الخادم خطأً صريحاً (`503 PROVIDER_NOT_CONFIGURED`) وتعرض الواجهة رسالة واضحة للمستخدم.
3. **حفظ الصورة الأصلية دائماً.** أي تحسين أو تعديل يُحفظ كنسخة منفصلة مع إمكانية الاستعادة والمقارنة.

---

## التشغيل السريع

### 1. تشغيل الـ Backend

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp ../.env.example .env
# أضف مفاتيح API المطلوبة داخل .env
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

اختبر الحالة:
`GET http://localhost:8000/api/v1/health`

### 2. تشغيل تطبيق Flutter

```bash
cd mobile
flutter pub get
flutter run --dart-define=AURA_API_BASE_URL=http://10.0.2.2:8000
```

> على جهاز حقيقي، استخدم رابط HTTPS لخادمك (مثل `https://api.yourdomain.com`).

---

## التوثيق الإضافي

- [المعمارية وتفاصيل الطبقات](docs/ARCHITECTURE.md)
- [إعداد مفاتيح API للذكاء الاصطناعي](docs/API_KEYS_SETUP.md)
- [جاهزية النشر على Google Play و Apple App Store](docs/STORE_RELEASE_GUIDE.md)
- [خطة الاختبارات والجودة QA](docs/TESTING_AND_QA.md)

---

## الترخيص

مُعدّ بترخيص [MIT](LICENSE) — يمكنك تغييره إلى ترخيص تجاري مغلق قبل الإطلاق التجاري.
