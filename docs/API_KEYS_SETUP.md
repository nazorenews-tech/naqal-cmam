# دليل إعداد مفاتيح API — AURA AI CAMERA

لا تضع أي مفتاح API داخل تطبيق Flutter أو داخل GitHub.

## المتغيرات المدعومة في `backend/.env`

1. **Google Gemini API**
   - `GEMINI_API_KEY`: مفتاحك من Google AI Studio.
   - `GEMINI_MODEL`: الافتراضي `gemini-2.5-flash`.
   - يُستخدم في: مساعد التصوير الذكي، تحليل المشهد، OCR واستخراج النصوص، وفهم أوامر التعديل بالعربية والإنجليزية.

2. **OpenAI API**
   - `OPENAI_API_KEY`: مفتاحك من OpenAI Platform.
   - `OPENAI_VISION_MODEL`: الافتراضي `gpt-4o-mini`.
   - `OPENAI_IMAGE_MODEL`: الافتراضي `gpt-image-1`.
   - يُستخدم في: تعديل الصور التوليدي، إزالة العناصر، تغيير الخلفية، والتحرير الحقيقي بناءً على الأوامر النصية.

3. **وضع المعالجة (`AI_PROVIDER_MODE`)**
   - `auto`: يستخدم المزودات السحابية المضبوطة تلقائياً، ويفصل بوضوح الميزات غير المضبوطة.
   - `local`: يفعّل التحسين الحسابي المحلي فقط (`LocalEnhancer`) دون إرسال صور لأي خادم خارجي.

## إعداد أسرار التوقيع في GitHub Secrets

لبناء **Release APK / AAB** موقّع داخل GitHub Actions:
- `ANDROID_KEYSTORE_BASE64`: ناتج `base64 -w 0 upload-keystore.jks`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

ولتحديد رابط الـ Backend:
- Variable: `AURA_API_BASE_URL` = `https://api.yourdomain.com`
