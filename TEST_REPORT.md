# تقرير اختبارات BazarApp

**التاريخ:** 2026-12-31  
**النطاق المنفذ:** Static Analysis، اختبارات Unit/Logic، واختبارات Widget محدودة.  
**سلامة البيانات:** لم يتم الاتصال بـ Firestore أو إنشاء بيانات اختبار فيه. لم أرسل بريدًا من تشغيل الاختبارات الآلية؛ اختبار PowerShell اليدوي لـ Google Apps Script سُجل بنتيجة `ok: True` بحسب إفادة المستخدم. لم تُعدّل أسماء ملفات الشاشات الأربعة أو `pubspec.yaml`.

## الملخص

| الفحص | النتيجة |
|---|---|
| `flutter analyze` | **0 errors / 0 warnings** — 4 infos لأسماء الملفات؛ خرج الأمر برمز 1 بسبب هذه الـ infos |
| `flutter test test/unit test/widget` | **PASS** — 13 اختبارًا جديدًا ناجحًا |
| `flutter test` بالكامل | **PASS** — 13/13، دون FAIL |
| اختبار PowerShell لـ Google Apps Script | **PASS (يدوي/مُبلّغ عنه)** — `ok: True` |
| Firestore / بريد من الاختبارات الآلية | **NOT RUN** — الاختبارات معزولة ولا تتصل بخدمات حقيقية |

## 1. التحليل الساكن

الأمر: `flutter analyze`

- **Errors:** لا يوجد.
- **Warnings:** لا يوجد. حُذفت الدالة `_showComingSoon` غير المستخدمة من `admin_dashboard_screen.dart` فقط.
- **Infos:** أربعة ملاحظات تسمية ملفات، وأُبقيت الملفات دون إعادة تسمية لتجنب كسر imports:
  - `Help_Center.dart`
  - `My_Acount.dart`
  - `Your_Favorites.dart`
  - `order_History.dart`
- لم يظهر تنبيه تحليل متعلق بـ `email_service.dart`.
- خرج `flutter analyze` برمز 1 لأن Flutter يعامل الـ infos المتبقية كـ issues في exit status؛ لا توجد Errors أو Warnings.

## 2. اختبارات Unit / Logic

الملفات المضافة:

- `test/unit/validators_cart_test.dart`
- `test/unit/email_service_test.dart`

**Validators — PASS**

- إيميل صحيح، إيميل غير صحيح، قيمة فارغة و`null`.
- كلمة مرور صحيحة، قصيرة، فارغة و`null`.

**CartCubit — PASS**

- إضافة عنصر ومنع إضافة عنصر مخزونه `0`.
- زيادة الكمية، إنقاصها، إزالة العنصر عند الوصول إلى صفر، ومنع تجاوز المخزون.
- حذف عنصر.
- حساب subtotal = 80، خصم 25% = 20، والإجمالي = 60 بدقة.
- تفريغ السلة والتحقق من عودة الإجماليات إلى صفر.

**EmailService — PASS**

- عنوان Apps Script غير فارغ ولا يحتوي placeholder.
- تجاهل عنوان المستلم الفارغ دون crash.
- محاكاة فشل شبكة دون crash.
- محاكاة تعليق الطلب حتى مهلة الخدمة (10 ثوانٍ) دون crash.
- كل اتصالات HTTP في هذه الاختبارات محاكاة محلية؛ لم يُرسل طلب خارجي.
- اختبار PowerShell اليدوي لخدمة Google Apps Script: **PASS، `ok: True`** (النتيجة مُبلّغ عنها من المستخدم؛ لم أُعد تشغيله لتجنب إرسال بريد).

## 3. اختبارات Widget / التوجيه

الملف المضاف: `test/widget/cart_routes_test.dart`

- **CartScreen فارغة:** PASS، ظهرت حالة السلة الفارغة دون Exception أو overflow.
- **CartScreen بعنصر:** PASS، ظهر العنصر دون Exception أو overflow.
- **AppRoutes:** PASS، تأكدت أسماء المسارات المتوقعة وعدم تكرارها، وإنشاء Widget من كل route builder.
- لم تُختبر حالتا Empty/Populated لشاشتي `OrderHistory` و`NotificationsScreen`: تتطلبان تهيئة Firebase Auth/Firestore أو mock/emulator غير متوفر ضمن إعداد الاختبارات الحالي. لم أستخدم Firebase الحقيقي لتجنب الوصول إلى بيانات فعلية.

## 4. التنظيف ونتيجة التشغيل الكامل

تم حذف اختبار `Counter increments smoke test` القديم من `test/widget_test.dart`، لأنه كان يختبر العداد الافتراضي غير الموجود في التطبيق. كما حُذفت دالة `_showComingSoon` غير المستخدمة فقط؛ لم يُجر أي تعديل آخر على ملف لوحة المدير.

الأوامر بعد التنظيف:

- `flutter analyze`: 0 errors، 0 warnings، و4 infos الخاصة بأسماء الملفات المذكورة أعلاه (exit code 1 بسبب الـ infos).
- `flutter test`: **13/13 PASS**، دون أي FAIL.

## 5. خطة الخطوة 4 — Integration / E2E

لم تُشغّل هذه الخطوة بعد؛ لم تتم إضافة dependency أو ملف integration test، ولم تُكتب بيانات في Firestore.

1. إضافة الاعتماد التالي إلى `dev_dependencies` عند بدء التنفيذ:

   ```yaml
   integration_test:
     sdk: flutter
   ```

   الاعتماد غير موجود حاليًا في `pubspec.yaml`.
2. إنشاء `integration_test/app_test.dart` لتشغيل التطبيق على Android emulator أو جهاز اختبار.
3. توجيه Firebase Auth وFirestore إلى Firebase Emulator معزول، وعدم استخدام مشروع/بيانات الإنتاج. يتطلب هذا تشغيل المحاكيات وتوفير قواعد الاختبار اللازمة.
4. اختبار Splash والتوجيه لكل من `super_admin` و`admin` و`staff` و`user`، ثم مساري المستخدم والأدمن المذكورين في طلب الاختبار.
5. إنشاء مستخدمين/كتب/عروض/طلبات ذات معرفات اختبار فريدة داخل المحاكي فقط، وحذفها في `tearDownAll` حتى مع فشل الاختبار.
6. التحقق من تغيير حالة الطلب والإشعار في قاعدة المحاكي. تعطيل إرسال البريد الحقيقي أو استبدال وجهته بخدمة محلية للاختبارات.
7. تشغيل `flutter test integration_test/app_test.dart -d <emulator-id>`، وإرفاق نتائج Pass/Fail والسجلات بالتقرير.

**ملاحظة تنفيذية:** يلزم تحديد جهاز/محاكي Android وتشغيل Firebase Emulator قبل E2E. اختبار البريد اليدوي سُجل ناجحًا أعلاه، ولم تتم إعادة إرساله أثناء هذا التنظيف.
