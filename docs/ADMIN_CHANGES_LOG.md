# سجل تغييرات لوحة المدير (Admin Panel Changes Log)

هذا الملف يوثّق كل الملفات الجديدة والتعديلات التي تمت على الملفات الموجودة أثناء تنفيذ لوحة المدير لتطبيق **BazarApp**، مع تضمين الكود قبل/بعد وطريقة التراجع السريع (**Rollback**) لكل تعديل.

## سجل إصلاحات الواجهة والتنقل والبريد على الويب

- عُدّل `EmailService` لإرسال JSON باستخدام `Content-Type: text/plain;charset=utf-8` لتفادي CORS preflight في Flutter Web مع Google Apps Script، مع اختبارات HTTP محلية للرأس وجسم JSON في رسائل الدعم والطلبات.
- نُقلت مفاتيح تغيير اللغة والثيم إلى AppBars في Home وCategory وCart وProfile، وأزيلت خياراتها من محتوى Profile. أضيف شريط بحث أسفل AppBar في Home وCategory، ويفتح البحث تلقائيًا مع دعم عنوان الكتاب والمؤلف والتصنيف.
- استُبدلت الألوان الثابتة المرتبطة بالأسطح والنصوص والحقول في Search وCategory وبطاقة التصنيف وCart وCheckout وOrder History وHelp Center بألوان Theme المناسبة. أضيفت BackButtons بلون `colorScheme.onSurface` للصفحات الفرعية المطلوبة.
- أُضيف `MainNavigationCubit` و`MainNavigationBar` مشتركان؛ يظلان ظاهرين على صفحات التصفح الفرعية الأساسية مع تحديد التبويب النشط وإرجاع المستخدم إلى Main عند اختيار تبويب، ولا يظهر شريط ثانٍ داخل تبويبات Main.
- **الاختبارات:** `flutter test` — 36/36 PASS؛ اختبارات تغير اللغة/الثيم، HTTP محلي لرأسي Apps Script، وقياسات UI بعرضي 360 و1280 في Light/Dark.
- **التحليل:** `flutter analyze` — 0 Errors و0 Warnings؛ 4 Infos فقط لأسماء `Help_Center.dart` و`My_Acount.dart` و`Your_Favorites.dart` و`order_History.dart`. لم تتم إعادة تسميتها. يعيد الأمر رمز خروج 1 لهذه الـInfos.
- `git diff --check` نظيف. لم تُستخدم Firestore أو خدمة بريد حقيقية خلال التحقق، ولم تُنشأ بيانات اختبار خارجية.
- روابط WhatsApp/Telegram لا تُفتح ببيانات غير صالحة: الرقم الوارد كان القيمة المقنّعة `xxxxxxxxxx`، واسم مستخدم Telegram غير متوفر؛ تظل رسالة إعداد جهة التواصل ظاهرة لحين توفير قيم فعلية.

## سجل المرحلة 1 — الأجزاء 1A و1B و1C

- **التاريخ:** 2027-01-01
- **الجزء 1A — البحث والتصنيفات:** ربط زر البحث في `home_screan.dart` بشاشة بحث تدعم العنوان والمؤلف والتصنيف. إنشاء `admin_categories_screen.dart` لإضافة/تعديل/حذف فئات Firestore مع منع الاسم المكرر بعد `trim()` ومقارنة غير حساسة لحالة الأحرف. إضافة مدخل لوحة الإدارة والمسار في `admin_dashboard_screen.dart` و`app_routes.dart`.
- **الجزء 1B — نموذج الكتب:** استبدال حقلي المؤلف والتصنيف بقوائم Firestore في `admin_books_screen.dart` مع fallback للكتب القديمة. إضافة `isTopOfWeek` و`isBestVendor` بقيمة افتراضية `false`، و`discountPrice` الاختياري مع التحقق من قيمته وحذف القيمة عند تفريغها في التعديل.
- **الجزء 1C — المؤلفون والمعرض والعروض:** إنشاء `author_details_screen.dart` لعرض صورة المؤلف واسمه ونبذته وكتبه مع فتح تفاصيل الكتاب؛ ربط بطاقات المؤلفين واسم المؤلف في تفاصيل الكتاب بالصفحة. توسيع `category_screan.dart` لاستقبال مرشح القسم/التصنيف وإتاحة التبديل بين كل الكتب وTop of Week وBest Vendors والكتب المخفّضة، مع اختيار التصنيف. ربط See All في أقسام التصنيفات وTop of Week وBest Vendors والعروض بالمعرض، وجعل قسمي Top of Week وBest Vendors يعرضان الكتب المحددة بالـ flags. تحويل البانر إلى PageView للكتب ذات الخصم الفعلي مع تدوير كل 5 ثوانٍ، dots والسحب اليدوي، وزر «كل العروض». زر Order Now يتحقق من المخزون، يضيف للسلة بسعر الخصم الفعلي، ثم يفتح السلة. إلغاء المؤقت والتحكم بالصفحات عند التخلص من HomeScreen.
- **التحقق بعد الجزء 1C:** `flutter test` — 13/13 PASS. `flutter analyze` — لا توجد Errors أو Warnings؛ بقيت 4 Infos سابقة خاصة بأسماء الملفات، والأمر يعيد رمز خروج 1 بسببها.
- **النطاق:** لم تُضف بيانات اختبار إلى Firestore، ولم تُرسل طلبات شراء أو بريد أثناء التحقق الآلي.

## سجل المرحلة 2 — إعدادات الدفع والشحن ومراجعة الدفع (2A و2B)

- **التاريخ:** 2027-01-01
- **الجزء 2A — إعدادات الدفع والشحن:** إنشاء `admin_payment_settings_screen.dart` لحفظ إعدادات Vodafone Cash وInstaPay وCOD ورسوم الشحن العامة ورسوم المحافظات في المستند `settings/payment_shipping`. تقييد الوصول إلى `admin` و`super_admin`، وإضافة كارت لوحة الإدارة والمسار.
- **الجزء 2B — Checkout:** تحميل إعدادات المستند مع قيم افتراضية آمنة عند عدم وجوده، وإضافة اختيار المحافظة وطريقة الدفع من الطرق المفعّلة، وحساب رسوم الشحن/الشحن المجاني وإضافتها للإجمالي. القيم الرقمية غير الصالحة أو السالبة لا تمنح شحنًا مجانيًا ولا تنتج رسومًا سالبة. دعم نسخ بيانات الدفع ورفع صورة الإيصال إلى Cloudinary من bytes، واشتراط رابط الإيصال للدفع الإلكتروني. حفظ `paymentMethod` و`paymentStatus` و`paymentProofUrl` وبيانات الشحن ضمن الطلب. إشعار البريد غير متزامن ويتضمن الدفع والشحن ورابط الإيصال.
- **الجزء 2B — إدارة الطلبات والبريد:** عرض طريقة الدفع وحالته ومعاينة الإيصال وفتحه بالحجم الكامل. إضافة اعتماد/رفض الدفع مع سبب رفض اختياري، تحديث `updatedAt`، وإرسال إشعار داخل التطبيق للعميل. وسّعت `EmailService.sendOrderEmail` بحقوق إضافية اختيارية مع الحفاظ على توافق الاستدعاءات الحالية.
- **التحقق:** `flutter test` — 13/13 PASS. `flutter analyze` — لا توجد Errors أو Warnings؛ بقيت 4 Infos لتسمية الملفات، والأمر يعيد رمز خروج 1 بسببها.
- **سلامة البيانات:** لم تُنشأ طلبات أو مستندات إعدادات اختبار في Firestore، ولم تُرفع صورة إيصال أو تُرسل رسائل بريد أثناء الاختبارات.

## سجل المرحلة 3 — مركز المساعدة والتوافق مع أحجام الشاشات (3A و3B)

- **التاريخ:** 2027-01-01
- **الجزء 3A — مركز المساعدة والصلاحيات:** إضافة نموذج «Contact Us» مع تعبئة بريد المستخدم المسجل وإرسال الرسالة بنوع `support_message` إلى `bazarapp.orders@gmail.com` مع أخطاء شبكة/مهلة واضحة. إضافة خيارات WhatsApp وTelegram عبر `url_launcher` مع معالجة فشل الفتح؛ بيانات الوجهتين لم تُقدّم، لذلك تظهر رسالة أنها غير مهيأة بدل إطلاق رابط غير صحيح. إضافة صلاحيات Android المطلوبة وعبارات استخدام الكاميرا/الصور على iOS، وإظهار رسالة وSnackBar عند رفض صلاحية اختيار الصور في إدارة الكتب والمؤلفين والـCheckout. ربط بحث صفحة التصنيفات بشاشة البحث المركّزة.
- **الجزء 3B — التخطيط المتجاوب:** تقييد وعرض محتوى Home وCategory مركزيًا بحد أقصى 1200px؛ تحويل نتائج التصنيفات إلى Grid متجاوب (عمود واحد للموبايل، 2 للشاشات المتوسطة، 3 للتابلت، و4 للويب العريض). الحفاظ على عرض أقصى لتفاصيل الكتاب والسلة والـCheckout، وتحسين التفاف عنوان/سعر الكتاب وملخص السلة. توسيع لوحة الإدارة إلى حد أقصى 1100px وتغيير شبكة الإحصائيات تلقائيًا بين 2 و3 و4 أعمدة.
- **التحقق:** أضيفت تغطية Widget عند عرضي 360px و1280px للسلة وتفاصيل الكتاب، وعند عرضي محتوى 320px و1200px لبطاقات الكتب والعرض في Home. `flutter test` — 19/19 PASS. `flutter analyze` — لا توجد Errors أو Warnings؛ بقيت 4 Infos لتسمية الملفات المعروفة (`Help_Center.dart`, `My_Acount.dart`, `Your_Favorites.dart`, `order_History.dart`)، والأمر يعيد رمز خروج 1 بسببها.
- **سلامة البيانات:** لم تُرسل رسائل بريد حقيقية ولم تُستخدم بيانات Firestore حقيقية أثناء الاختبارات.

## سجل المرحلة 4A — تحليلات المدير ومراجعات الكتب

- أُضيف اعتماد `fl_chart` لرسوم لوحة المدير.
- أُضيف `AdminAnalyticsSection` إلى لوحة المدير: يقرأ الطلبات والكتب، ويعرض إجمالي مبيعات الطلبات المكتملة/المعتمدة أو ذات الدفع الموثق، مخططًا دائريًا لتوزيع الحالات مع مفتاح ألوان، وأعلى خمسة كتب مبيعًا. عند عدم وجود طلبات يظهر Empty State؛ وأخطاء القراءة تعرض رسالة واضحة.
- أُضيف `BookReviewsSection` إلى تفاصيل الكتاب. يستطيع المستخدم المسجل إضافة تقييم من 1 إلى 5 وتعليق اختياري، وتحديث تقييمه السابق؛ يُحفظ التقييم في `books/{bookId}/reviews/{uid}` وتُحدّث `averageRating` و`reviewsCount` في مستند الكتاب بمعاملة Firestore.
- عُرض متوسط التقييم وعدد المراجعات على بطاقات الكتب في Home والتصنيفات، مع fallback للكتب التي لا تملك تقييمات. عُولج التفاف سطر التقييم على الشاشات الضيقة.
- أُضيفت اختبارات وحدة لحساب التجميع عند إضافة أول تقييم، وإضافة تقييم جديد، وتحديث تقييم مستخدم، ورفض القيم خارج النطاق، واختبار Widget لعرض التقييم والـfallback على عرضي 320px و1280px.
- **التحقق:** `flutter test` — 24/24 PASS. `flutter analyze` — 0 Errors و0 Warnings؛ بقيت 4 Infos لأسماء الملفات المعروفة، لذلك أعاد الأمر exit code 1.
- **حدود التحقق:** لم يُتصل بـ Firestore ولم تُنشأ بيانات اختبار؛ لم يُختبر الحفظ الفعلي للمراجعات أو التحليلات على emulator/مشروع Firebase.

## سجل المرحلة 4B — المظهر الداكن واللغة العربية/الإنجليزية

- أُضيف `AppSettingsCubit` لحفظ `light`/`dark` و`en`/`ar` في `SharedPrefsHelper`. الحالة تتغير فورًا، وتُستعاد عند بدء التطبيق؛ عند فشل الحفظ ترجع الحالة السابقة ويظهر تنبيه للمستخدم.
- رُبطت الحالة بـ`MaterialApp` عبر `themeMode` و`locale`، مع دعم Flutter localization و`Directionality` تلقائيًا/صريحًا للإنجليزية LTR والعربية RTL.
- أُضيفت سمات فاتحة وداكنة تحافظ على اللون الأساسي `#54408C`.
- أُضيفت عناصر Language AR/EN وDark Mode داخل الملف الشخصي، وتُرجمت تسميات التنقل السفلي وعناوين Home/Category/Cart/Profile وبعض أقسام Home وخيارات الملف الشخصي والإعدادات. عُدّلت الألوان الأساسية بهذه الشاشات لاستخدام الثيم.
- أُضيفت اختبارات تحميل الخيارات المحفوظة، وحفظ التغييرات فورًا، ورفض لغة غير مدعومة، والتحقق من الترجمات ولون الهوية.
- **التحقق:** `flutter test` — 29/29 PASS. `flutter analyze` — 0 Errors و0 Warnings؛ بقيت 4 Infos لأسماء الملفات المعروفة فقط، وأعاد الأمر exit code 1 بسببها.
- لم تُعد تسمية `Help_Center.dart` أو `My_Acount.dart` أو `Your_Favorites.dart` أو `order_History.dart`.

## سجل المرحلة 5 — الأنيميشن واللمسات الجمالية

- حافظت شاشة Splash على منطق التوجيه والأدوار دون تغيير؛ خُفّض انتظارها إلى 1.75 ثانية، وأُضيف تدرج بنفسجي وحركة Scale/Fade للشعار وFade/Slide لاسم BazarApp، مع التخلص من `AnimationController` في `dispose()`.
- أُضيفت Hero للغلاف بين بطاقات Home/Category وتفاصيل الكتاب. الوسوم تتضمن نطاق القسم ومعرّف الكتاب لتفادي التكرار عندما يظهر الكتاب في أكثر من قسم.
- استُبدلت مؤشرات التحميل الخاصة بالكتب في Home وCategory بـShimmer مخصص يستجيب للثيم، دون إضافة اعتماد خارجي. أُضيف ظهور Fade/Slide متتابع للبطاقات، مع إلغاء مؤقت التأخير والتخلص من وحدات التحكم عند إزالة العناصر.
- أُضيفت نبضة لعداد السلة في التنقل السفلي وتفاصيل الكتاب عند تغير عدد العناصر.
- أُضيفت اختبارات Widget للشعار المتحرك، وانتقال Hero، وShimmer في الثيمين، ونبضة عداد السلة.
- **التحقق:** `flutter test` — 33/33 PASS. `flutter analyze` — 0 Errors و0 Warnings؛ بقيت 4 Infos المعروفة لتسمية الملفات، وأعاد الأمر exit code 1 بسببها.
- لم يتغير منطق التوجيه التلقائي في Splash، ولم تُضف بيانات أو اتصالات اختبار خارجية.

## التنظيف النهائي للاختبارات والتحليل

- **التاريخ:** 2026-12-31
- حُذفت الدالة غير المستخدمة `_showComingSoon` فقط من `lib/Screans/admin/admin_dashboard_screen.dart`.
- حُذف اختبار العداد الافتراضي القديم من `test/widget_test.dart`؛ تغطية الاختبارات الحالية موجودة في `test/unit/` و`test/widget/cart_routes_test.dart`.
- لم تتم إعادة تسمية ملفات `Help_Center.dart` و`My_Acount.dart` و`Your_Favorites.dart` و`order_History.dart`.
- **التحقق:** `flutter analyze` — 0 errors و0 warnings و4 infos لتسمية الملفات (exit code 1 بسبب infos). `flutter test` — 13/13 PASS.
- **اختبار البريد:** نتيجة PowerShell اليدوي لخدمة Google Apps Script `ok: True` بحسب إفادة المستخدم؛ لم يُعاد تشغيله أثناء التنظيف لتجنب إرسال بريد آخر.

---

## ملخص الجزء الأول: Admin Dashboard & Role Routing

- **التاريخ:** 2026-12-31
- **النطاق:** إنشاء شاشة `AdminDashboardScreen` + ربطها بـ `AppRoutes` + تفعيل توجيه الصلاحيات (`admin` / `user`) بعد تسجيل الدخول.

| النوع | المسار | الحالة |
| --- | --- | --- |
| ملف جديد | `lib/Screans/admin/admin_dashboard_screen.dart` | تم الإنشاء |
| ملف جديد (توثيق) | `ADMIN_CHANGES_LOG.md` | تم الإنشاء |
| ملف معدّل | `lib/core/helpers/app_routes.dart` | تم التعديل |
| ملف معدّل | `lib/Screans/Authentication/log_in_screan.dart` | تم التعديل |
| ملف معدّل | `lib/Screans/Authentication/sign_up_screen.dart` | تم التعديل |

---

## الملفات الجديدة (New Files)

### `lib/Screans/admin/admin_dashboard_screen.dart`
- **الوصف:** شاشة `AdminDashboardScreen` (`StatelessWidget`) بهوية ألوان التطبيق (`#54408C` أساسي، `#FFFFFF` خلفية، خطوط `Open Sans` و`Roboto`).
- **المحتويات:**
  - `AppBar` بعنوان `"Admin Dashboard"` مع `automaticallyImplyLeading: false` وزر Logout يقوم بـ `FirebaseAuth.instance.signOut()` ومسح المفاتيح (`userName`, `userEmail`, `userPhotoUrl`, `userRole`) من `SharedPrefsHelper` ثم العودة إلى `AppRoutes.login` عبر `NavigationHelper.goToAndClearStack`.
  - شبكة إحصائيات حية (2×2) عبر `StreamBuilder<QuerySnapshot>` لكل من: `books`, `authors`, `offers`, `orders` (تعرض `0` عند عدم وجود الكوليكشن أو حدوث خطأ بدون تعطيل الشاشة).
  - قائمة إجراءات سريعة: `Manage Books`, `Manage Authors`, `Manage Offers`, `Manage Orders` — تعرض حالياً `SnackBar` بنص `"Coming soon"`.
- **طريقة التراجع السريع (Rollback):** حذف الملف `lib/Screans/admin/admin_dashboard_screen.dart` بعد التراجع عن تعديل `lib/core/helpers/app_routes.dart`.

---

## التعديلات على الملفات الموجودة (Modified Files)

### 1. `lib/core/helpers/app_routes.dart`

#### التعديل 1.1 — إضافة import شاشة `AdminDashboardScreen`
- **اسم ومسار الملف:** `lib/core/helpers/app_routes.dart`
- **رقم السطر / اسم الدالة أو الـ Widget:** قسم الـ imports — السطر `15`
- **وصف التعديل وسببه:** استيراد `AdminDashboardScreen` لربطها بخريطة الـ routes.
- **التأثير المتوقع:** إتاحة الكلاس داخل `app_routes.dart` فقط؛ لا يؤثر على أي شاشة أخرى.

**الكود قبل التعديل (Before):**
```dart
import 'package:flutter_application_1/Screans/profileScrean/Your_Favorites.dart';
```

**الكود بعد التعديل (After):**
```dart
import 'package:flutter_application_1/Screans/profileScrean/Your_Favorites.dart';
import 'package:flutter_application_1/Screans/admin/admin_dashboard_screen.dart';
```

- **طريقة التراجع السريع (Rollback):** حذف السطر:
```dart
import 'package:flutter_application_1/Screans/admin/admin_dashboard_screen.dart';
```

---

#### التعديل 1.2 — إضافة اسم الـ route الجديد `adminDashboard`
- **اسم ومسار الملف:** `lib/core/helpers/app_routes.dart`
- **رقم السطر / اسم الدالة أو الـ Widget:** كلاس `AppRoutes` — السطر `33`
- **وصف التعديل وسببه:** تعريف ثابت نصي للـ route الجديد باسم `adminDashboard` بنفس أسلوب باقي الـ routes في المشروع.
- **التأثير المتوقع:** توفير `AppRoutes.adminDashboard` للاستخدام في شاشات الدخول والتسجيل؛ لا يغيّر أي route قائم.

**الكود قبل التعديل (Before):**
```dart
  static String helpeCenter = "HelpCenter";
```

**الكود بعد التعديل (After):**
```dart
  static String helpeCenter = "HelpCenter";
  static String adminDashboard = "adminDashboard";
```

- **طريقة التراجع السريع (Rollback):** حذف السطر:
```dart
  static String adminDashboard = "adminDashboard";
```

---

#### التعديل 1.3 — تسجيل `adminDashboard` في خريطة `getRoutes()`
- **اسم ومسار الملف:** `lib/core/helpers/app_routes.dart`
- **رقم السطر / اسم الدالة أو الـ Widget:** `AppRoutes.getRoutes()` — السطر `52`
- **وصف التعديل وسببه:** ربط `AppRoutes.adminDashboard` بـ `const AdminDashboardScreen()`.
- **التأثير المتوقع:** تمكين التنقل عبر `Navigator` إلى لوحة المدير؛ لا يؤثر على أي route آخر.

**الكود قبل التعديل (Before):**
```dart
      helpeCenter: (_) => HelpCenter(),
```

**الكود بعد التعديل (After):**
```dart
      helpeCenter: (_) => HelpCenter(),
      adminDashboard: (_) => const AdminDashboardScreen(),
```

- **طريقة التراجع السريع (Rollback):** حذف السطر:
```dart
      adminDashboard: (_) => const AdminDashboardScreen(),
```

---

### 2. `lib/Screans/Authentication/log_in_screan.dart`

#### التعديل 2.1 — توجيه المدير بعد `loginWithFirebase`
- **اسم ومسار الملف:** `lib/Screans/Authentication/log_in_screan.dart`
- **رقم السطر / اسم الدالة أو الـ Widget:** `_Loginscrean.build` → `ElevatedButton` ("Login") → `onPressed` — الأسطر `240–247`
- **وصف التعديل وسببه:** استبدال الـ TODO بتوجيه المستخدم حسب قيمة `role` الراجعة من `loginWithFirebase`.
- **التأثير المتوقع:**
  - إذا كان `role == 'admin'` يُوجَّه إلى `AppRoutes.adminDashboard`.
  - غير ذلك يُوجَّه إلى `AppRoutes.main` كما كان سابقاً.
  - لا يؤثر على التحقق من المدخلات أو رسائل الخطأ أو إعادة تعيين كلمة المرور.

**الكود قبل التعديل (Before):**
```dart
                                      if (role != null && context.mounted) {
                                        // TODO: Route 'admin' to AdminDashboardScreen
                                        NavigationHelper.goToAndReplace(
                                          context,
                                          AppRoutes.main,
                                        );
                                      }
```

**الكود بعد التعديل (After):**
```dart
                                      if (role != null && context.mounted) {
                                        NavigationHelper.goToAndReplace(
                                          context,
                                          role == 'admin'
                                              ? AppRoutes.adminDashboard
                                              : AppRoutes.main,
                                        );
                                      }
```

- **طريقة التراجع السريع (Rollback):** إعادة البلوك إلى الكود في قسم **Before** أعلاه.

---

#### التعديل 2.2 — توجيه المدير بعد `signInWithGoogle`
- **اسم ومسار الملف:** `lib/Screans/Authentication/log_in_screan.dart`
- **رقم السطر / اسم الدالة أو الـ Widget:** `_Loginscrean.build` → `OutlinedButton.icon` ("Sign in with Google") → `onPressed` — الأسطر `358–365`
- **وصف التعديل وسببه:** استبدال الـ TODO بتوجيه المستخدم حسب قيمة `role` الراجعة من `signInWithGoogle`.
- **التأثير المتوقع:**
  - إذا كان `role == 'admin'` يُوجَّه إلى `AppRoutes.adminDashboard`.
  - غير ذلك يُوجَّه إلى `AppRoutes.main` كما كان سابقاً.

**الكود قبل التعديل (Before):**
```dart
                                      if (role != null && context.mounted) {
                                        // TODO: Route 'admin' to AdminDashboardScreen
                                        NavigationHelper.goToAndReplace(
                                          context,
                                          AppRoutes.main,
                                        );
                                      }
```

**الكود بعد التعديل (After):**
```dart
                                      if (role != null && context.mounted) {
                                        NavigationHelper.goToAndReplace(
                                          context,
                                          role == 'admin'
                                              ? AppRoutes.adminDashboard
                                              : AppRoutes.main,
                                        );
                                      }
```

- **طريقة التراجع السريع (Rollback):** إعادة البلوك إلى الكود في قسم **Before** أعلاه.

---

### 3. `lib/Screans/Authentication/sign_up_screen.dart`

#### التعديل 3.1 — توجيه المدير بعد `signInWithGoogle`
- **اسم ومسار الملف:** `lib/Screans/Authentication/sign_up_screen.dart`
- **رقم السطر / اسم الدالة أو الـ Widget:** `_SignUpScreenState.build` → `OutlinedButton.icon` ("Sign up with Google") → `onPressed` — الأسطر `427–434`
- **وصف التعديل وسببه:** استبدال الـ TODO بتوجيه المستخدم حسب قيمة `role` الراجعة من `signInWithGoogle` (في حال سجل حساب مدير موجود مسبقاً عبر زر Google).
- **التأثير المتوقع:**
  - إذا كان `role == 'admin'` يُوجَّه إلى `AppRoutes.adminDashboard`.
  - الحسابات الجديدة أو العادية (`role == 'user'`) تُوجَّه إلى `AppRoutes.main` كما كان سابقاً.
  - لا يؤثر على مسار التسجيل بالبريد الإلكتروني (`registerWithFirebase` → `VerificationScreen`).

**الكود قبل التعديل (Before):**
```dart
                                      if (role != null && context.mounted) {
                                        // TODO: Route 'admin' to AdminDashboardScreen
                                        NavigationHelper.goToAndReplace(
                                          context,
                                          AppRoutes.main,
                                        );
                                      }
```

**الكود بعد التعديل (After):**
```dart
                                      if (role != null && context.mounted) {
                                        NavigationHelper.goToAndReplace(
                                          context,
                                          role == 'admin'
                                              ? AppRoutes.adminDashboard
                                              : AppRoutes.main,
                                        );
                                      }
```

- **طريقة التراجع السريع (Rollback):** إعادة البلوك إلى الكود في قسم **Before** أعلاه.

---

## ملخص الجزء الثاني: نظام الصلاحيات (RBAC) وإدارة الفريق

- **التاريخ:** 2026-12-31
- **النطاق:** دعم الرتب (`super_admin`, `admin`, `staff`, `user`) + شارة الرتبة في `AdminDashboardScreen` + كارت `Manage Team & Admins` الحصري لـ `super_admin` + شاشة `ManageTeamScreen`.
- **الأمان:** لم يتم كتابة أي إيميل أو كلمة مرور للـ `super_admin` داخل الكود.

| النوع | المسار | الحالة |
| --- | --- | --- |
| ملف جديد | `lib/Screans/admin/manage_team_screen.dart` | تم الإنشاء |
| ملف معدّل | `lib/core/helpers/app_routes.dart` | تم التعديل |
| ملف معدّل | `lib/Screans/Authentication/log_in_screan.dart` | تم التعديل |
| ملف معدّل | `lib/Screans/Authentication/sign_up_screen.dart` | تم التعديل |
| ملف معدّل | `lib/Screans/admin/admin_dashboard_screen.dart` | تم التعديل |

---

## الملفات الجديدة (الجزء الثاني)

### `lib/Screans/admin/manage_team_screen.dart`
- **الوصف:** شاشة `ManageTeamScreen` (`StatefulWidget`) لإدارة أعضاء الفريق والصلاحيات.
- **المحتويات:**
  - تحقق من رتبة المستخدم الحالي (`userRole` من `SharedPrefsHelper` مع تحديث من Firestore `users/{uid}`) وعرض `Access Denied` لغير `super_admin`.
  - شريط بحث مباشر بالإيميل (case-insensitive).
  - قائمة حية عبر `StreamBuilder<QuerySnapshot>` على كوليكشن `users` تعرض الاسم، الإيميل، شارة الرتبة، والصلاحيات (`books`, `authors`, `offers`, `orders`) لرتبة `staff`.
  - نافذة سفلية (`ModalBottomSheet`) لتغيير الرتبة (`user`, `staff`, `admin`) وتحديد صلاحيات `staff` وحفظ `role` و`permissions` في Firestore.
  - حماية كاملة في الواجهة: إخفاء زر التعديل/الحذف عن أي حساب رتبته `super_admin` مع عرض شارة `Protected`، ومنع التعديل داخل الدالة نفسها كحماية مزدوجة.
- **طريقة التراجع السريع (Rollback):** حذف الملف `lib/Screans/admin/manage_team_screen.dart` بعد التراجع عن تعديل `lib/core/helpers/app_routes.dart` و`lib/Screans/admin/admin_dashboard_screen.dart`.

---

## التعديلات على الملفات الموجودة (الجزء الثاني)

### 1. `lib/core/helpers/app_routes.dart`

#### التعديل 1.1 — إضافة import وثابت وربط route لـ `ManageTeamScreen`
- **اسم ومسار الملف:** `lib/core/helpers/app_routes.dart`
- **رقم السطر / اسم الدالة أو الـ Widget:** الـ imports (السطر `16`)، كلاس `AppRoutes` (السطر `35`)، الدالة `AppRoutes.getRoutes()` (السطر `55`)
- **وصف التعديل وسببه:** تسجيل المسار الجديد `AppRoutes.manageTeam` للانتقال إلى `ManageTeamScreen`.
- **التأثير المتوقع:** إتاحة التنقل إلى شاشة إدارة الفريق؛ لا يؤثر على أي route قائم.

**الكود قبل التعديل (Before):**
```dart
import 'package:flutter_application_1/Screans/admin/admin_dashboard_screen.dart';
```
```dart
  static String adminDashboard = "adminDashboard";
```
```dart
      adminDashboard: (_) => const AdminDashboardScreen(),
```

**الكود بعد التعديل (After):**
```dart
import 'package:flutter_application_1/Screans/admin/admin_dashboard_screen.dart';
import 'package:flutter_application_1/Screans/admin/manage_team_screen.dart';
```
```dart
  static String adminDashboard = "adminDashboard";
  static String manageTeam = "manageTeam";
```
```dart
      adminDashboard: (_) => const AdminDashboardScreen(),
      manageTeam: (_) => const ManageTeamScreen(),
```

- **طريقة التراجع السريع (Rollback):** حذف الأسطر الثلاثة المضافة (`manage_team_screen.dart` import، `manageTeam` static string، ومدخل `manageTeam` في `getRoutes()`).

---

### 2. `lib/Screans/Authentication/log_in_screan.dart`

#### التعديل 2.1 — توسيع شرط التوجيه ليشمل `super_admin` و`admin` و`staff`
- **اسم ومسار الملف:** `lib/Screans/Authentication/log_in_screan.dart`
- **رقم السطر / اسم الدالة أو الـ Widget:**
  - `_Loginscrean.build` → `ElevatedButton` ("Login") → `onPressed` — الأسطر `240–249`
  - `_Loginscrean.build` → `OutlinedButton.icon` ("Sign in with Google") → `onPressed` — الأسطر `360–369`
- **وصف التعديل وسببه:** السماح لأي حساب رتبته `super_admin` أو `admin` أو `staff` بالدخول إلى `AppRoutes.adminDashboard`.
- **التأثير المتوقع:** الرتب الثلاث تتجه إلى لوحة المدير؛ المستخدمون العاديون (`user`) يستمرون في التوجه إلى `AppRoutes.main`.

**الكود قبل التعديل (Before):**
```dart
                                      if (role != null && context.mounted) {
                                        NavigationHelper.goToAndReplace(
                                          context,
                                          role == 'admin'
                                              ? AppRoutes.adminDashboard
                                              : AppRoutes.main,
                                        );
                                      }
```

**الكود بعد التعديل (After):**
```dart
                                      if (role != null && context.mounted) {
                                        NavigationHelper.goToAndReplace(
                                          context,
                                          (role == 'super_admin' ||
                                                  role == 'admin' ||
                                                  role == 'staff')
                                              ? AppRoutes.adminDashboard
                                              : AppRoutes.main,
                                        );
                                      }
```

- **طريقة التراجع السريع (Rollback):** إعادة الشرط في الموضعين إلى `role == 'admin'`.

---

### 3. `lib/Screans/Authentication/sign_up_screen.dart`

#### التعديل 3.1 — توسيع شرط التوجيه بعد `signInWithGoogle`
- **اسم ومسار الملف:** `lib/Screans/Authentication/sign_up_screen.dart`
- **رقم السطر / اسم الدالة أو الـ Widget:** `_SignUpScreenState.build` → `OutlinedButton.icon` ("Sign up with Google") → `onPressed` — الأسطر `427–436`
- **وصف التعديل وسببه:** توحيد شرط التوجيه مع شاشة تسجيل الدخول للرتب الثلاث (`super_admin`, `admin`, `staff`).
- **التأثير المتوقع:** الحسابات الإدارية الموجودة مسبقاً تتجه إلى `AppRoutes.adminDashboard`؛ الحسابات العادية والجديدة تتجه إلى `AppRoutes.main`.

**الكود قبل التعديل (Before):**
```dart
                                      if (role != null && context.mounted) {
                                        NavigationHelper.goToAndReplace(
                                          context,
                                          role == 'admin'
                                              ? AppRoutes.adminDashboard
                                              : AppRoutes.main,
                                        );
                                      }
```

**الكود بعد التعديل (After):**
```dart
                                      if (role != null && context.mounted) {
                                        NavigationHelper.goToAndReplace(
                                          context,
                                          (role == 'super_admin' ||
                                                  role == 'admin' ||
                                                  role == 'staff')
                                              ? AppRoutes.adminDashboard
                                              : AppRoutes.main,
                                        );
                                      }
```

- **طريقة التراجع السريع (Rollback):** إعادة الشرط إلى `role == 'admin'`.

---

### 4. `lib/Screans/admin/admin_dashboard_screen.dart`

#### التعديل 4.1 — تحويل الشاشة إلى `StatefulWidget` + إضافة شارة الرتبة + زر `Manage Team & Admins`
- **اسم ومسار الملف:** `lib/Screans/admin/admin_dashboard_screen.dart`
- **رقم السطر / اسم الدالة أو الـ Widget:**
  - `AdminDashboardScreen` / `_AdminDashboardScreenState` — الأسطر `8–159`
  - `_buildRoleBadge()` — الأسطر `71–111`
  - كارت `Manage Team & Admins` داخل `build` — الأسطر `260–269`
- **وصف التعديل وسببه:** قراءة الرتبة الحالية من `SharedPrefsHelper` وتحديثها من Firestore `users/{uid}` لعرض شارة الرتبة (`Super Admin` / `Admin` / `Staff`) جنب العنوان، وإظهار كارت `"Manage Team & Admins"` حصرياً عند `_role == 'super_admin'`.
- **التأثير المتوقع:** وضوح رتبة المدير الحالي في الـ AppBar، وقصر الوصول لزر إدارة الفريق على `super_admin` فقط، دون تغيير كروت الإحصائيات أو زر Logout أو باقي أزرار `Quick Actions`.

**الكود قبل التعديل (Before):**
```dart
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});
  ...
        title: const Text(
          'Admin Dashboard',
          style: TextStyle(
            fontFamily: 'Open Sans',
            fontWeight: FontWeight.w700,
            fontSize: 20,
            color: _textColor,
          ),
        ),
  ...
                  _QuickActionCard(
                    title: 'Manage Orders',
                    subtitle: 'Review and track customer orders',
                    icon: Icons.shopping_bag_outlined,
                    onTap: () => _showComingSoon(context),
                  ),
                ],
```

**الكود بعد التعديل (After):**
```dart
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});
  ...
  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  String _role = 'user';
  // _refreshRole() reads 'role' from users/{uid} and syncs SharedPrefsHelper
  // _buildRoleBadge() renders 'Super Admin' / 'Admin' / 'Staff' badge
  ...
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Flexible(
              child: Text(
                'Admin Dashboard',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Open Sans',
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: AdminDashboardScreen._textColor,
                ),
              ),
            ),
            if (roleBadge != null) ...[
              const SizedBox(width: 8),
              roleBadge,
            ],
          ],
        ),
  ...
                  _QuickActionCard(
                    title: 'Manage Orders',
                    subtitle: 'Review and track customer orders',
                    icon: Icons.shopping_bag_outlined,
                    onTap: () => _showComingSoon(context),
                  ),
                  if (_role == 'super_admin') ...[
                    const SizedBox(height: 12),
                    _QuickActionCard(
                      title: 'Manage Team & Admins',
                      subtitle: 'Manage roles and staff permissions',
                      icon: Icons.admin_panel_settings_outlined,
                      onTap: () =>
                          NavigationHelper.goTo(context, AppRoutes.manageTeam),
                    ),
                  ],
                ],
```

- **طريقة التراجع السريع (Rollback):** إعادة `AdminDashboardScreen` إلى `StatelessWidget` وإزالة `_role`, `_refreshRole()`, `_buildRoleBadge()`, والـ `if (_role == 'super_admin')` block مع إعادة `AppBar.title` إلى `const Text('Admin Dashboard', ...)`.

---

## ملخص الجزء الثالث: إدارة الكتب (`AdminBooksScreen`)

- **التاريخ:** 2026-12-31
- **النطاق:** شاشة إدارة الكتب (CRUD كامل على كوليكشن `books`) + رفع صور الأغلفة على Cloudinary (`Uint8List` / `MultipartFile.fromBytes` لـ Web & Android) + ربطها بـ `AppRoutes` وصلاحيات `Manage Books` في `AdminDashboardScreen`.

| النوع | المسار | الحالة |
| --- | --- | --- |
| ملف جديد | `lib/Screans/admin/admin_books_screen.dart` | تم الإنشاء |
| ملف معدّل | `lib/core/helpers/app_routes.dart` | تم التعديل |
| ملف معدّل | `lib/Screans/admin/admin_dashboard_screen.dart` | تم التعديل |

---

## الملفات الجديدة (إدارة الكتب)

### `lib/Screans/admin/admin_books_screen.dart`
- **الوصف:** شاشة `AdminBooksScreen` (`StatefulWidget`) + نافذة `_BookFormSheet` لإدارة الكتب (إضافة / عرض / بحث / تعديل / حذف).
- **المحتويات:**
  - **حماية الوصول:** تتحقق من `role == 'super_admin' || role == 'admin' || (role == 'staff' && permissions.contains('books'))` من Firestore مع عرض `Access Denied` لغير المصرح لهم.
  - **العرض والبحث:** `StreamBuilder<QuerySnapshot>` على كوليكشن `books` (ترتيب محلي الأحدث أولاً حسب `createdAt`) مع شريط بحث بالاسم (`title`) أو المؤلف (`author`).
  - **بطاقة الكتاب:** صورة الغلاف (أو Placeholder)، العنوان، المؤلف، السعر، التصنيف، المخزون (`stock`)، وزرّي Edit وDelete (مع `AlertDialog` تأكيد قبل الحذف).
  - **نموذج الإضافة/التعديل (`_BookFormSheet` عبر `FloatingActionButton`):**
    - `title` (مطلوب)، `author` (مطلوب)، `price` (رقم موجب مطلوب)، `category` (مطلوب)، `description` (اختياري)، `stock` (عدد صحيح `>= 0`).
    - رفع صورة الغلاف باستخدام `image_picker` + `Uint8List` + `http.MultipartFile.fromBytes` (متوافق مع Web وAndroid) على Cloudinary (`cloudName = 'gibdzo1t'`, `uploadPreset = 'bazar_profile'`) مع رسالة خطأ واضحة داخل النموذج عند الفشل.
    - حفظ `createdAt` (`FieldValue.serverTimestamp()`) عند الإضافة فقط و`updatedAt` عند الإضافة والتعديل.
- **طريقة التراجع السريع (Rollback):** حذف الملف `lib/Screans/admin/admin_books_screen.dart` بعد التراجع عن تعديل `lib/core/helpers/app_routes.dart` و`lib/Screans/admin/admin_dashboard_screen.dart`.

---

## التعديلات على الملفات الموجودة (إدارة الكتب)

### 1. `lib/core/helpers/app_routes.dart`

#### التعديل 1.1 — إضافة import وثابت وربط route لـ `AdminBooksScreen`
- **اسم ومسار الملف:** `lib/core/helpers/app_routes.dart`
- **رقم السطر / اسم الدالة أو الـ Widget:** الـ imports (السطر `17`)، كلاس `AppRoutes` (السطر `37`)، الدالة `AppRoutes.getRoutes()` (السطر `58`)
- **وصف التعديل وسببه:** تسجيل المسار `AppRoutes.adminBooks` للانتقال إلى `AdminBooksScreen`.
- **التأثير المتوقع:** إتاحة التنقل إلى شاشة إدارة الكتب دون التأثير على أي route قائم.

**الكود قبل التعديل (Before):**
```dart
import 'package:flutter_application_1/Screans/admin/manage_team_screen.dart';
```
```dart
  static String manageTeam = "manageTeam";
```
```dart
      manageTeam: (_) => const ManageTeamScreen(),
```

**الكود بعد التعديل (After):**
```dart
import 'package:flutter_application_1/Screans/admin/manage_team_screen.dart';
import 'package:flutter_application_1/Screans/admin/admin_books_screen.dart';
```
```dart
  static String manageTeam = "manageTeam";
  static String adminBooks = "adminBooks";
```
```dart
      manageTeam: (_) => const ManageTeamScreen(),
      adminBooks: (_) => const AdminBooksScreen(),
```

- **طريقة التراجع السريع (Rollback):** حذف الأسطر الثلاثة المضافة (`admin_books_screen.dart` import، `adminBooks` static string، ومدخل `adminBooks` في `getRoutes()`).

---

### 2. `lib/Screans/admin/admin_dashboard_screen.dart`

#### التعديل 2.1 — تحميل `permissions` وإضافة `_canManageBooks` وربط كارت `Manage Books`
- **اسم ومسار الملف:** `lib/Screans/admin/admin_dashboard_screen.dart`
- **رقم السطر / اسم الدالة أو الـ Widget:**
  - `_AdminDashboardScreenState` (`_permissions`, `_canManageBooks`, `_refreshRole()`) — الأسطر `24–62`
  - كارت `Manage Books` داخل `build` — الأسطر `247–256`
- **وصف التعديل وسببه:** تحميل صلاحيات المستخدم (`permissions`) من Firestore في `_refreshRole()`، وقصر إظهار وتفعيل كارت `Manage Books` على `super_admin` و`admin` و`staff` الذي يملك صلاحية `'books'` فقط، وربطه بالانتقال إلى `AppRoutes.adminBooks`.
- **التأثير المتوقع:** فتح `AdminBooksScreen` للمصرح لهم وإخفاء الكارت عن `staff` غير المصرح له؛ لا يؤثر على باقي كروت الإحصائيات أو الأزرار أو زر Logout.

**الكود قبل التعديل (Before):**
```dart
  String _role = 'user';

  @override
  void initState() {
    super.initState();
    _role = SharedPrefsHelper.getData(key: 'userRole') ?? 'user';
    _refreshRole();
  }

  Future<void> _refreshRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final fetchedRole = doc.data()?['role'] as String?;
      if (!mounted || fetchedRole == null) return;
      SharedPrefsHelper.saveData(key: 'userRole', value: fetchedRole);
      if (fetchedRole != _role) {
        setState(() => _role = fetchedRole);
      }
    } catch (_) {}
  }
```
```dart
                  _QuickActionCard(
                    title: 'Manage Books',
                    subtitle: 'Add, edit, or remove books',
                    icon: Icons.library_books_outlined,
                    onTap: () => _showComingSoon(context),
                  ),
                  const SizedBox(height: 12),
```

**الكود بعد التعديل (After):**
```dart
  String _role = 'user';
  List<String> _permissions = [];

  bool get _canManageBooks =>
      _role == 'super_admin' ||
      _role == 'admin' ||
      (_role == 'staff' && _permissions.contains('books'));

  @override
  void initState() {
    super.initState();
    _role = SharedPrefsHelper.getData(key: 'userRole') ?? 'user';
    _refreshRole();
  }

  Future<void> _refreshRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data();
      final fetchedRole = data?['role'] as String?;
      final rawPerms = data?['permissions'];
      final fetchedPerms = rawPerms is List
          ? rawPerms.map((e) => e.toString()).toList()
          : <String>[];
      if (!mounted) return;
      if (fetchedRole != null) {
        SharedPrefsHelper.saveData(key: 'userRole', value: fetchedRole);
      }
      setState(() {
        if (fetchedRole != null) _role = fetchedRole;
        _permissions = fetchedPerms;
      });
    } catch (_) {}
  }
```
```dart
                  if (_canManageBooks) ...[
                    _QuickActionCard(
                      title: 'Manage Books',
                      subtitle: 'Add, edit, or remove books',
                      icon: Icons.library_books_outlined,
                      onTap: () =>
                          NavigationHelper.goTo(context, AppRoutes.adminBooks),
                    ),
                    const SizedBox(height: 12),
                  ],
```

- **طريقة التراجع السريع (Rollback):** إزالة `_permissions` و`_canManageBooks` وإرجاع `_refreshRole()` وكارت `Manage Books` إلى الكود في قسم **Before** أعلاه.

---

## ملخص الجزء الرابع: إدارة المؤلفين (`AdminAuthorsScreen`) وإدارة العروض (`AdminOffersScreen`)

- **التاريخ:** 2026-12-31
- **النطاق:** CRUD كامل للمؤلفين (`authors`) والعروض (`offers`) مع رفع الصور على Cloudinary (`gibdzo1t` / `bazar_profile` — Web & Android) وربطهما بالـ routes وصلاحيات `AdminDashboardScreen`.

| النوع | المسار | الحالة |
| --- | --- | --- |
| ملف جديد | `lib/Screans/admin/admin_authors_screen.dart` | تم الإنشاء |
| ملف جديد | `lib/Screans/admin/admin_offers_screen.dart` | تم الإنشاء |
| ملف معدّل | `lib/core/helpers/app_routes.dart` | تم التعديل |
| ملف معدّل | `lib/Screans/admin/admin_dashboard_screen.dart` | تم التعديل |

---

## الملفات الجديدة (المؤلفون والعروض)

### `lib/Screans/admin/admin_authors_screen.dart`
- **الوصف:** شاشة `AdminAuthorsScreen` + نموذج `_AuthorFormSheet` لإدارة المؤلفين على كوليكشن `authors`.
- **المحتويات:**
  - **حماية الوصول:** تتحقق من `super_admin` أو `admin` أو `staff` الذي يملك صلاحية `authors`.
  - **العرض والبحث:** `StreamBuilder<QuerySnapshot>` مرتب محلياً الأحدث أولاً مع شريط بحث بالاسم.
  - **بطاقة المؤلف:** صورة دائرية (أو Placeholder)، الاسم، النبذة المختصرة، Edit، وDelete مع `AlertDialog` تأكيد.
  - **نموذج الإضافة/التعديل:** `name` (مطلوب)، `bio` (اختياري)، `photoUrl` (Cloudinary `gibdzo1t` / `bazar_profile` باستخدام `image_picker` + `Uint8List` + `http.MultipartFile.fromBytes`)، و`createdAt` / `updatedAt` باستخدام `FieldValue.serverTimestamp()`.
- **طريقة التراجع السريع (Rollback):** حذف `lib/Screans/admin/admin_authors_screen.dart` بعد التراجع عن تعديل `app_routes.dart` و`admin_dashboard_screen.dart`.

### `lib/Screans/admin/admin_offers_screen.dart`
- **الوصف:** شاشة `AdminOffersScreen` + نموذج `_OfferFormSheet` لإدارة العروض والخصومات على كوليكشن `offers`.
- **المحتويات:**
  - **حماية الوصول:** تتحقق من `super_admin` أو `admin` أو `staff` الذي يملك صلاحية `offers`.
  - **العرض والحالة:** `StreamBuilder<QuerySnapshot>` مرتب محلياً الأحدث أولاً مع شارة حالة (`Active` / `Inactive`).
  - **بطاقة العرض:** صورة البانر (أو Placeholder)، العنوان، نسبة الخصم `%`، كود الخصم (إن وجد)، `Switch` لتفعيل/إيقاف العرض مباشرة في Firestore مع تحديث `updatedAt`، وEdit وDelete مع `AlertDialog` تأكيد.
  - **نموذج الإضافة/التعديل:** `title` (مطلوب)، `discountPercent` (رقم من `1` إلى `100`، مطلوب)، `code` (اختياري)، `description` (اختياري)، `isActive` (`bool` الافتراضي `true`)، `imageUrl` (Cloudinary `gibdzo1t` / `bazar_profile` عبر `Uint8List` / `MultipartFile.fromBytes`)، و`createdAt` / `updatedAt` باستخدام `FieldValue.serverTimestamp()`.
- **طريقة التراجع السريع (Rollback):** حذف `lib/Screans/admin/admin_offers_screen.dart` بعد التراجع عن تعديل `app_routes.dart` و`admin_dashboard_screen.dart`.

---

## التعديلات على الملفات الموجودة (المؤلفون والعروض)

### 1. `lib/core/helpers/app_routes.dart`

#### التعديل 1.1 — إضافة imports وثوابت وربط routes لـ `AdminAuthorsScreen` و`AdminOffersScreen`
- **اسم ومسار الملف:** `lib/core/helpers/app_routes.dart`
- **رقم السطر / اسم الدالة أو الـ Widget:** الـ imports (الأسطر `18–19`)، كلاس `AppRoutes` (الأسطر `40–41`)، الدالة `AppRoutes.getRoutes()` (الأسطر `63–64`)
- **وصف التعديل وسببه:** تسجيل المسارين `AppRoutes.adminAuthors` و`AppRoutes.adminOffers`.
- **التأثير المتوقع:** إتاحة التنقل إلى شاشتي المؤلفين والعروض دون التأثير على أي route قائم.

**الكود قبل التعديل (Before):**
```dart
import 'package:flutter_application_1/Screans/admin/admin_books_screen.dart';
```
```dart
  static String adminBooks = "adminBooks";
```
```dart
      adminBooks: (_) => const AdminBooksScreen(),
```

**الكود بعد التعديل (After):**
```dart
import 'package:flutter_application_1/Screans/admin/admin_books_screen.dart';
import 'package:flutter_application_1/Screans/admin/admin_authors_screen.dart';
import 'package:flutter_application_1/Screans/admin/admin_offers_screen.dart';
```
```dart
  static String adminBooks = "adminBooks";
  static String adminAuthors = "adminAuthors";
  static String adminOffers = "adminOffers";
```
```dart
      adminBooks: (_) => const AdminBooksScreen(),
      adminAuthors: (_) => const AdminAuthorsScreen(),
      adminOffers: (_) => const AdminOffersScreen(),
```

- **طريقة التراجع السريع (Rollback):** حذف الأسطر المضافة لكل من `adminAuthors` و`adminOffers` من الـ imports و`AppRoutes` و`getRoutes()`.

---

### 2. `lib/Screans/admin/admin_dashboard_screen.dart`

#### التعديل 2.1 — إضافة `_canManageAuthors` و`_canManageOffers` وربط كارتَي المؤلفين والعروض
- **اسم ومسار الملف:** `lib/Screans/admin/admin_dashboard_screen.dart`
- **رقم السطر / اسم الدالة أو الـ Widget:**
  - `_AdminDashboardScreenState` (`_canManageAuthors`, `_canManageOffers`) — الأسطر `32–40`
  - كارتَا `Manage Authors` و`Manage Offers` داخل `build` — الأسطر `267–287`
- **وصف التعديل وسببه:** قصر إظهار وتفعيل `Manage Authors` و`Manage Offers` على `super_admin` أو `admin` أو `staff` الذي يملك صلاحية `authors` أو `offers` في `permissions`، وربطهما بـ `AppRoutes.adminAuthors` و`AppRoutes.adminOffers`.
- **التأثير المتوقع:** توجيه المصرح لهم للشاشات الحقيقية وإخفاء الكارت غير المصرح به عن `staff`؛ لا يؤثر على باقي الكروت أو الإحصائيات أو Logout.

**الكود قبل التعديل (Before):**
```dart
  bool get _canManageBooks =>
      _role == 'super_admin' ||
      _role == 'admin' ||
      (_role == 'staff' && _permissions.contains('books'));
```
```dart
                  _QuickActionCard(
                    title: 'Manage Authors',
                    subtitle: 'Manage author profiles',
                    icon: Icons.people_outline_rounded,
                    onTap: () => _showComingSoon(context),
                  ),
                  const SizedBox(height: 12),
                  _QuickActionCard(
                    title: 'Manage Offers',
                    subtitle: 'Create and update special offers',
                    icon: Icons.discount_outlined,
                    onTap: () => _showComingSoon(context),
                  ),
                  const SizedBox(height: 12),
```

**الكود بعد التعديل (After):**
```dart
  bool get _canManageBooks =>
      _role == 'super_admin' ||
      _role == 'admin' ||
      (_role == 'staff' && _permissions.contains('books'));

  bool get _canManageAuthors =>
      _role == 'super_admin' ||
      _role == 'admin' ||
      (_role == 'staff' && _permissions.contains('authors'));

  bool get _canManageOffers =>
      _role == 'super_admin' ||
      _role == 'admin' ||
      (_role == 'staff' && _permissions.contains('offers'));
```
```dart
                  if (_canManageAuthors) ...[
                    _QuickActionCard(
                      title: 'Manage Authors',
                      subtitle: 'Manage author profiles',
                      icon: Icons.people_outline_rounded,
                      onTap: () => NavigationHelper.goTo(
                        context,
                        AppRoutes.adminAuthors,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_canManageOffers) ...[
                    _QuickActionCard(
                      title: 'Manage Offers',
                      subtitle: 'Create and update special offers',
                      icon: Icons.discount_outlined,
                      onTap: () =>
                          NavigationHelper.goTo(context, AppRoutes.adminOffers),
                    ),
                    const SizedBox(height: 12),
                  ],
```

- **طريقة التراجع السريع (Rollback):** إزالة `_canManageAuthors` و`_canManageOffers` وإعادة كارتَي `Manage Authors` و`Manage Offers` إلى الكود في قسم **Before** أعلاه.

---

## ملخص الجزء الخامس: التوجيه التلقائي في `SplashScreen`

- **التاريخ:** 2026-12-31
- **النطاق:** تحديث دالة `goNext()` في `lib/Screans/Start_App/splash.dart` فقط (بدون تعديل `build()` أو أي شاشة أخرى) لدعم التوجيه التلقائي حسب حالة تسجيل الدخول، تفعيل البريد الإلكتروني، وصلاحية المستخدم (`role`).

| النوع | المسار | الحالة |
| --- | --- | --- |
| ملف معدّل | `lib/Screans/Start_App/splash.dart` | تم التعديل |

---

## التعديلات على الملفات الموجودة (`SplashScreen`)

### 1. `lib/Screans/Start_App/splash.dart`

#### التعديل 1.1 — إضافة imports وتحديث `goNext()` للتوجيه التلقائي حسب `FirebaseAuth` و`role`
- **اسم ومسار الملف:** `lib/Screans/Start_App/splash.dart`
- **رقم السطر / اسم الدالة أو الـ Widget:** الـ imports (الأسطر `1–8`)، ودالة `goNext()` داخل `_SplashScreenState` (الأسطر `24–97`)
- **وصف التعديل وسببه:**
  - إذا كان المستخدم غير مسجل دخول (`currentUser == null`) يستمر على نفس المسار الحالي (`login` أو `onboarding1`).
  - إذا كان مسجلاً بـ Email/Password ولم يفعّل إيميله (`!emailVerified`) يُوجَّه إلى `AppRoutes.login` بعد محاولة `user.reload()` (بشكل آمن لو غير متصل).
  - إذا كان مسجلاً ومفعلاً (أو Google) يجلب `role` و`permissions` من `users/{uid}` في Firestore (مع fallback آمن على `SharedPrefsHelper.getData(key: 'userRole')` عند خطأ الشبكة):
    - للرتب `super_admin` / `admin` / `staff`: يحدّث `userRole` و`userPermissions` (بصيغة JSON نصية) في `SharedPrefsHelper` ويوجّه إلى `AppRoutes.adminDashboard`.
    - غير ذلك (`user`): يوجّه إلى `AppRoutes.main`.
- **التأثير المتوقع:** توجيه تلقائي سريع وآمن عند فتح التطبيق بدون الحاجة لإعادة تسجيل الدخول، وبدون أي تغيير في واجهة الـ Splash أو الأنيميشن أو أي شاشة أخرى.

**الكود قبل التعديل (Before):**
```dart
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/helpers/navigation_helper.dart';
import 'package:flutter_application_1/core/helpers/app_routes.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';
```
```dart
  void goNext() async {
    Future.delayed(Duration(seconds: 3), () {
      if (!mounted) return;
      final done = SharedPrefsHelper.getData(key: "ondoardingDone");
      if (done == "true") {
        NavigationHelper.goToAndReplace(context, AppRoutes.login);
        return;
      }

      NavigationHelper.goToAndReplace(context, AppRoutes.onboarding1);
    });
  }
```

**الكود بعد التعديل (After):**
```dart
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/helpers/navigation_helper.dart';
import 'package:flutter_application_1/core/helpers/app_routes.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';
```
```dart
  void goNext() async {
    await Future.delayed(const Duration(seconds: 3));
    if (!mounted) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      final done = SharedPrefsHelper.getData(key: "ondoardingDone");
      if (done == "true") {
        NavigationHelper.goToAndReplace(context, AppRoutes.login);
        return;
      }

      NavigationHelper.goToAndReplace(context, AppRoutes.onboarding1);
      return;
    }

    User activeUser = user;
    try {
      await user.reload();
      activeUser = FirebaseAuth.instance.currentUser ?? user;
    } catch (_) {
      // Safe fallback when offline
    }

    final isPasswordProvider = activeUser.providerData.any(
      (info) => info.providerId == 'password',
    );
    if (isPasswordProvider && !activeUser.emailVerified) {
      if (!mounted) return;
      NavigationHelper.goToAndReplace(context, AppRoutes.login);
      return;
    }

    String role = SharedPrefsHelper.getData(key: 'userRole') ?? 'user';
    List<String>? fetchedPermissions;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(activeUser.uid)
          .get();
      final data = doc.data();
      final fetchedRole = data?['role'] as String?;
      if (fetchedRole != null && fetchedRole.isNotEmpty) {
        role = fetchedRole;
      }
      final rawPerms = data?['permissions'];
      fetchedPermissions = rawPerms is List
          ? rawPerms.map((e) => e.toString()).toList()
          : <String>[];
    } catch (_) {
      // Safe fallback to cached userRole if Firestore/network fails
    }

    if (!mounted) return;

    final isAdminPanelRole =
        role == 'super_admin' || role == 'admin' || role == 'staff';

    SharedPrefsHelper.saveData(key: 'userRole', value: role);
    if (isAdminPanelRole) {
      if (fetchedPermissions != null) {
        SharedPrefsHelper.saveData(
          key: 'userPermissions',
          value: jsonEncode(fetchedPermissions),
        );
      }
      NavigationHelper.goToAndReplace(context, AppRoutes.adminDashboard);
      return;
    }

    NavigationHelper.goToAndReplace(context, AppRoutes.main);
  }
```

- **طريقة التراجع السريع (Rollback):** حذف imports (`dart:convert`, `cloud_firestore`, `firebase_auth`) وإعادة دالة `goNext()` إلى الكود في قسم **Before** أعلاه.

---

## ملخص الجزء السادس: تبديل العرض بين لوحة المدير وواجهة المستخدم (`View as User` / `Back to Admin Dashboard`)

- **التاريخ:** 2026-12-31
- **النطاق:** إضافة زر معاينة المتجر في `AdminDashboardScreen` وزر العودة للوحة المدير في `ProfileScrean` للرتب الإدارية (`super_admin` / `admin` / `staff`) دون تغيير `role` في Firestore أو SharedPreferences أو تعديل Firestore Security Rules.

| النوع | المسار | الحالة |
| --- | --- | --- |
| ملف معدّل | `lib/Screans/admin/admin_dashboard_screen.dart` | تم التعديل |
| ملف معدّل | `lib/Screans/profileScrean/profile_screan.dart` | تم التعديل |

---

## التعديلات على الملفات الموجودة (تبديل العرض)

### 1. `lib/Screans/admin/admin_dashboard_screen.dart`

#### التعديل 1.1 — إضافة زر `View as User` في `AppBar.actions`
- **اسم ومسار الملف:** `lib/Screans/admin/admin_dashboard_screen.dart`
- **رقم السطر / اسم الدالة أو الـ Widget:** `_AdminDashboardScreenState.build` → `AppBar.actions` — الأسطر `170–185`
- **وصف التعديل وسببه:** إضافة `IconButton` بأيقونة `storefront_outlined` و`tooltip: 'View as User'` ينقل إلى `AppRoutes.main` باستخدام `NavigationHelper.goTo`.
- **التأثير المتوقع:** تمكين المدير من معاينة المتجر كما يظهر للمستخدم العادي بدون تغيير `role` أو `permissions` أو زر Logout.

**الكود قبل التعديل (Before):**
```dart
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout,
                color: AdminDashboardScreen._logoutColor),
            onPressed: () => _logout(context),
          ),
        ],
```

**الكود بعد التعديل (After):**
```dart
        actions: [
          IconButton(
            tooltip: 'View as User',
            icon: const Icon(
              Icons.storefront_outlined,
              color: AdminDashboardScreen._primaryColor,
            ),
            onPressed: () => NavigationHelper.goTo(context, AppRoutes.main),
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout,
                color: AdminDashboardScreen._logoutColor),
            onPressed: () => _logout(context),
          ),
        ],
```

- **طريقة التراجع السريع (Rollback):** حذف الـ `IconButton` الأول (`View as User`) من `AppBar.actions`.

---

### 2. `lib/Screans/profileScrean/profile_screan.dart`

#### التعديل 2.1 — قراءة `userRole` (بدون تعديل) وإظهار زر `Back to Admin Dashboard`
- **اسم ومسار الملف:** `lib/Screans/profileScrean/profile_screan.dart`
- **رقم السطر / اسم الدالة أو الـ Widget:**
  - `userRole` و`_isAdminPanelUser` — الأسطر `21–26`
  - `_loadUserData()` — الأسطر `34–77`
  - كارت `"Back to Admin Dashboard"` داخل `build()` — الأسطر `260–300`
- **وصف التعديل وسببه:** قراءة `userRole` من `SharedPrefsHelper` (مع fallback للقراءة فقط من Firestore `users/{uid}` لو غير مخزن في الكاش دون الكتابة على Firestore أو SharedPreferences)، وإظهار كارت `"Back to Admin Dashboard"` فقط لـ `super_admin` أو `admin` أو `staff` للرجوع إلى `AppRoutes.adminDashboard` عبر `goToAndReplace`.
- **التأثير المتوقع:**
  - الحسابات الإدارية ترى الكارت وتعود مباشرة للوحة المدير.
  - المستخدمون العاديون (`role == 'user'`) لا يرون الكارت نهائياً.
  - لا يتأثر أي خيار آخر في البروفايل أو تسجيل الخروج.

**الكود قبل التعديل (Before):**
```dart
  String userName = "";
  String userEmail = "";
  String photoUrl = "";
```
```dart
  Future<void> _loadUserData() async {
    // تحميل سريع من الكاش الأول
    setState(() {
      userName = SharedPrefsHelper.getData(key: "userName") ?? "User";
      userEmail = SharedPrefsHelper.getData(key: "userEmail") ?? "";
      photoUrl = SharedPrefsHelper.getData(key: "userPhotoUrl") ?? "";
    });

    // تحديث من Firestore
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data();
      if (!mounted || data == null) return;

      final fetchedName = (data['name'] as String?) ?? userName;
      final fetchedEmail = (data['email'] as String?) ?? userEmail;
      final fetchedPhoto = (data['photoUrl'] as String?) ?? "";

      SharedPrefsHelper.saveData(key: 'userName', value: fetchedName);
      SharedPrefsHelper.saveData(key: 'userEmail', value: fetchedEmail);
      SharedPrefsHelper.saveData(key: 'userPhotoUrl', value: fetchedPhoto);

      setState(() {
        userName = fetchedName;
        userEmail = fetchedEmail;
        photoUrl = fetchedPhoto;
      });
    } catch (_) {}
  }
```
```dart
          ProfileOption(
            icon: Icons.chat,
            title: "Help Center",
            onTap: () {
              NavigationHelper.goTo(context, AppRoutes.helpeCenter);
            },
          ),
          const SizedBox(height: 8),
        ],
```

**الكود بعد التعديل (After):**
```dart
  String userName = "";
  String userEmail = "";
  String photoUrl = "";
  String userRole = "user";

  bool get _isAdminPanelUser =>
      userRole == 'super_admin' ||
      userRole == 'admin' ||
      userRole == 'staff';
```
```dart
  Future<void> _loadUserData() async {
    // تحميل سريع من الكاش الأول
    final cachedRole = SharedPrefsHelper.getData(key: "userRole");
    setState(() {
      userName = SharedPrefsHelper.getData(key: "userName") ?? "User";
      userEmail = SharedPrefsHelper.getData(key: "userEmail") ?? "";
      photoUrl = SharedPrefsHelper.getData(key: "userPhotoUrl") ?? "";
      userRole = (cachedRole != null && cachedRole.isNotEmpty)
          ? cachedRole
          : "user";
    });

    // تحديث من Firestore
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data();
      if (!mounted || data == null) return;

      final fetchedName = (data['name'] as String?) ?? userName;
      final fetchedEmail = (data['email'] as String?) ?? userEmail;
      final fetchedPhoto = (data['photoUrl'] as String?) ?? "";
      final fetchedRole = (data['role'] as String?) ?? userRole;

      SharedPrefsHelper.saveData(key: 'userName', value: fetchedName);
      SharedPrefsHelper.saveData(key: 'userEmail', value: fetchedEmail);
      SharedPrefsHelper.saveData(key: 'userPhotoUrl', value: fetchedPhoto);

      setState(() {
        userName = fetchedName;
        userEmail = fetchedEmail;
        photoUrl = fetchedPhoto;
        if (cachedRole == null || cachedRole.isEmpty) {
          userRole = fetchedRole;
        }
      });
    } catch (_) {}
  }
```
```dart
          ProfileOption(
            icon: Icons.chat,
            title: "Help Center",
            onTap: () {
              NavigationHelper.goTo(context, AppRoutes.helpeCenter);
            },
          ),
          const SizedBox(height: 8),
          if (_isAdminPanelUser)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Material(
                color: const Color(0xFFF3F0FA),
                borderRadius: BorderRadius.circular(12),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: const Color(0xFF54408C).withValues(alpha: 0.25),
                    ),
                  ),
                  leading: const Icon(
                    Icons.admin_panel_settings_outlined,
                    color: Color(0xFF54408C),
                  ),
                  title: const Text(
                    "Back to Admin Dashboard",
                    style: TextStyle(
                      fontFamily: 'Open Sans',
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: Color(0xFF54408C),
                    ),
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: Color(0xFF54408C),
                  ),
                  onTap: () {
                    NavigationHelper.goToAndReplace(
                      context,
                      AppRoutes.adminDashboard,
                    );
                  },
                ),
              ),
            ),
        ],
```

- **طريقة التراجع السريع (Rollback):** إزالة `userRole` و`_isAdminPanelUser` وبلوك `if (_isAdminPanelUser)` وإرجاع `_loadUserData()` إلى الكود في قسم **Before** أعلاه.

---

## ملخص الجزء السابع: ربط شاشة المستخدم الرئيسية (`HomeScreen`) بـ Cloud Firestore

- **التاريخ:** 2026-12-31
- **النطاق:** استبدال البيانات الثابتة في `HomeScreen` ببيانات حية من Firestore (`offers` المفعّلة، `books`، `authors`) + تحديث الـ Widgets (`SpecialOffer`, `BookCard`, `Authors`) لدعم `imageUrl`/`photoUrl` مع Placeholder آمن + إنشاء شاشة `BookDetailsScreen`.
- **الملفات التي لم تُمس:** جميع ملفات `admin/*`، شاشات المصادقة، البروفايل، `app_routes.dart`، وقسم `Best Vendors`.

| النوع | المسار | الحالة |
| --- | --- | --- |
| ملف جديد | `lib/Screans/all_App_screans/book_details_screen.dart` | تم الإنشاء |
| ملف معدّل | `lib/core/Widget/special_offer_card_home.dart` | تم التعديل |
| ملف معدّل | `lib/core/Widget/book_card_home.dart` | تم التعديل |
| ملف معدّل | `lib/core/Widget/authors_card_home.dart` | تم التعديل |
| ملف معدّل | `lib/Screans/all_App_screans/home_screan.dart` | تم التعديل |

---

## الملفات الجديدة (واجهة المستخدم)

### `lib/Screans/all_App_screans/book_details_screen.dart`
- **الوصف:** شاشة `BookDetailsScreen` (`StatelessWidget`) تُفتح عند الضغط على أي كتاب في `HomeScreen` عبر `MaterialPageRoute`.
- **المحتويات:**
  - صورة الغلاف (`coverUrl`) أو Placeholder أنيق عند الفراغ/خطأ التحميل.
  - العنوان (`title`)، المؤلف (`author`)، السعر (`price`)، والتصنيف (`category` إن وجد).
  - شارة المخزون: **`Out of stock`** باللون الأحمر (`#EF5A56`) لو `stock <= 0`، أو **`In stock (X available)`** باللون الأخضر لو `stock > 0`.
  - الوصف (`description`) أو `"No description available."` لو فارغ.
- **طريقة التراجع السريع (Rollback):** حذف `lib/Screans/all_App_screans/book_details_screen.dart` بعد التراجع عن تعديل `home_screan.dart`.

---

## التعديلات على الملفات الموجودة (واجهة المستخدم)

### 1. `lib/core/Widget/special_offer_card_home.dart`
- **رقم السطر / الكلاس:** كلاس `SpecialOffer` — كامل الملف
- **وصف التعديل وسببه:** إضافة `imageUrl` اختياري مع إبقاء `imagePath` اختيارياً، وعرض `Image.network` مع `errorBuilder` وPlaceholder، ووضع الـ `Column` داخل `Expanded` لمنع overflow.
- **التأثير المتوقع:** نفس التصميم والألوان (`#FAF9FD` و`#54408C`) مع دعم صور العروض الحية من Cloudinary.

**الكود قبل التعديل (Before):**
```dart
class SpecialOffer extends StatelessWidget {
  final String title;
  final String discount;
  final String imagePath;

  const SpecialOffer({super.key, required this.title, required this.discount,required this.imagePath});
...
          Image.asset( imagePath, width: 99, height: 145),
```

**الكود بعد التعديل (After):**
```dart
class SpecialOffer extends StatelessWidget {
  final String title;
  final String discount;
  final String imagePath;
  final String imageUrl;

  const SpecialOffer({
    super.key,
    required this.title,
    required this.discount,
    this.imagePath = '',
    this.imageUrl = '',
  });
  // _buildBannerImage(): Image.network(imageUrl) أو Image.asset(imagePath) أو Placeholder
```

- **طريقة التراجع السريع (Rollback):** إزالة `imageUrl` ودالتَي `_buildBannerImage`/`_buildPlaceholder` وإرجاع `Image.asset(imagePath, width: 99, height: 145)`.

---

### 2. `lib/core/Widget/book_card_home.dart`
- **رقم السطر / الكلاس:** كلاس `BookCard` — كامل الملف
- **وصف التعديل وسببه:** إضافة `imageUrl`, `author`, `onTap` اختياريين، دعم `Image.network` مع Placeholder آمن، وتغليف الكارت بـ `InkWell`.
- **التأثير المتوقع:** عرض صورة الغلاف والمؤلف والسعر الحقيقي مع إمكانية فتح تفاصيل الكتاب بالضغط.

**الكود قبل التعديل (Before):**
```dart
class BookCard extends StatelessWidget {
  final String imagePath;
  final String title;
  final String price;
  const BookCard({
    super.key,
    required this.imagePath,
    required this.title,
    required this.price,
  });
```

**الكود بعد التعديل (After):**
```dart
class BookCard extends StatelessWidget {
  final String imagePath;
  final String imageUrl;
  final String title;
  final String author;
  final String price;
  final VoidCallback? onTap;

  const BookCard({
    super.key,
    this.imagePath = '',
    this.imageUrl = '',
    required this.title,
    this.author = '',
    required this.price,
    this.onTap,
  });
```

- **طريقة التراجع السريع (Rollback):** إزالة `imageUrl`, `author`, `onTap` وإرجاع `Image.asset(imagePath, ...)` فقط.

---

### 3. `lib/core/Widget/authors_card_home.dart`
- **رقم السطر / الكلاس:** كلاس `Authors` — كامل الملف
- **وصف التعديل وسببه:** إضافة `photoUrl` اختياري مع استبدال `CircleAvatar(backgroundImage: AssetImage(...))` بـ `ClipOval` مع `Image.network` و`errorBuilder` وPlaceholder، وتفعيل `TextOverflow.ellipsis` على اسم المؤلف.
- **التأثير المتوقع:** نفس التصميم الدائري مع عرض صور المؤلفين الحقيقية بأمان.

**الكود قبل التعديل (Before):**
```dart
class Authors extends StatelessWidget {
  final String imagePath;
  final String authorName;
  final String authorClassification;
  const Authors({
    super.key,
    required this.imagePath,
    required this.authorName,
    required this.authorClassification,
  });
```

**الكود بعد التعديل (After):**
```dart
class Authors extends StatelessWidget {
  final String imagePath;
  final String photoUrl;
  final String authorName;
  final String authorClassification;

  const Authors({
    super.key,
    this.imagePath = '',
    this.photoUrl = '',
    required this.authorName,
    required this.authorClassification,
  });
```

- **طريقة التراجع السريع (Rollback):** إزالة `photoUrl` و`_buildAvatar()` وإرجاع `CircleAvatar(radius: 40, backgroundImage: AssetImage(imagePath), ...)`.

---

### 4. `lib/Screans/all_App_screans/home_screan.dart`
- **رقم السطر / الأجزاء المعدّلة:**
  - Imports ودوال مساعدة آمنة (`_currentOfferIndex`, `_parseDouble`, `_parseInt`, `_formatPrice`, `_formatDiscount`, `_sortByCreatedAtDesc`, `_buildStateBox`) — الأسطر `1–95`
  - قسم **Offers** (`collection('offers').where('isActive', isEqualTo: true)`) — الأسطر `134–215`
  - قسم **Books / Top of Week** (`collection('books')`) — الأسطر `222–296`
  - قسم **Authors** (`collection('authors')`) — الأسطر `333–388`
- **وصف التعديل وسببه:** ربط العروض المفعلة والكتب والمؤلفين بـ `StreamBuilder<QuerySnapshot>` مع معالجة حالات `waiting` و`hasError` وEmpty State، وقراءة آمنة لأي حقل ناقص، وفتح `BookDetailsScreen` عند الضغط على أي كتاب.
- **التأثير المتوقع:** ظهور كل البيانات المدارة من لوحة المدير فورياً داخل شاشة `Home` بدون التأثير على `Best Vendors` أو `AppBar` أو أي شاشة أخرى.

**الكود قبل التعديل (Before):**
```dart
              SpecialOffer(
                title: "Special Offer",
                discount: "Discount 25%",
                imagePath: 'assets/images/Apollo.png',
              ),
              ... // قائمة BookCard ثابتة (4 عناصر)
              ... // قائمة Authors ثابتة (4 عناصر)
```

**الكود بعد التعديل (After):**
```dart
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('offers')
                    .where('isActive', isEqualTo: true)
                    .snapshots(),
                builder: ..., // PageView.builder + نقاط ديناميكية + waiting/error/empty
              ),
              ...
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('books')
                    .snapshots(),
                builder: ..., // ListView.separated أفقي + فتح BookDetailsScreen
              ),
              ...
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('authors')
                    .snapshots(),
                builder: ..., // ListView.separated أفقي لعرض المؤلفين
              ),
```

- **طريقة التراجع السريع (Rollback):** إعادة `home_screan.dart` إلى البيانات الثابتة السابقة (`SpecialOffer`, `BookCard`, `Authors` مع `assets/images/*`) وإزالة imports `cloud_firestore` و`book_details_screen.dart`.

---

## ملخص الجزء الثامن: ربط شاشة التصنيفات (`CategoryScrean`) بـ Cloud Firestore

- **التاريخ:** 2026-12-31
- **النطاق:** استبدال البيانات الوهمية في `CategoryScrean` و`CategoryItemCard` ببيانات حية من كوليكشن `books` في Firestore مع تصنيفات ديناميكية، دعم `imageUrl`، وفتح `BookDetailsScreen`.

| النوع | المسار | الحالة |
| --- | --- | --- |
| ملف معدّل | `lib/core/Widget/category_item_card.dart` | تم التعديل |
| ملف معدّل | `lib/Screans/all_App_screans/category_screan.dart` | تم التعديل |

---

## التعديلات على الملفات الموجودة (التصنيفات)

### 1. `lib/core/Widget/category_item_card.dart`
- **رقم السطر / الكلاس:** `CategoryItemCard` و`_CategoryItemCardState` — كامل الملف
- **وصف التعديل وسببه:** إضافة `imageUrl`, `author`, `onTap` اختياريين مع إبقاء `imagePath` اختيارياً، ودعم `Image.network` مع `errorBuilder` وPlaceholder، وتفعيل `InkWell` للضغط، وحذف `Spacer()` الزائد بجانب `Expanded`. مع الإبقاء على زر المفضلة (`Hive.box("favorites")`) وحفظ `imageUrl` عند الإضافة.
- **التأثير المتوقع:** عرض أغلفة الكتب الحقيقية والمؤلف وإتاحة فتح تفاصيل الكتاب بدون كسر المفضلة.

**الكود قبل التعديل (Before):**
```dart
class CategoryItemCard extends StatefulWidget {
  final String imagePath;
  final String nameBook;
  final String pricBook;
  final String bookId;
  const CategoryItemCard({
    super.key,
    required this.imagePath,
    required this.nameBook,
    required this.pricBook,
    required this.bookId,
  });
```

**الكود بعد التعديل (After):**
```dart
class CategoryItemCard extends StatefulWidget {
  final String imagePath;
  final String imageUrl;
  final String nameBook;
  final String author;
  final String pricBook;
  final String bookId;
  final VoidCallback? onTap;

  const CategoryItemCard({
    super.key,
    this.imagePath = '',
    this.imageUrl = '',
    required this.nameBook,
    this.author = '',
    required this.pricBook,
    required this.bookId,
    this.onTap,
  });
```

- **طريقة التراجع السريع (Rollback):** إزالة `imageUrl`, `author`, `onTap` ودالتَي `_buildThumbnail`/`_buildPlaceholder` وإرجاع `Image.asset(widget.imagePath, width: 48, height: 48)`.

---

### 2. `lib/Screans/all_App_screans/category_screan.dart`
- **رقم السطر / الكلاس:** `_CategoryScreanState` — كامل `body` والدوال المساعدة
- **وصف التعديل وسببه:** استبدال قائمة التصنيفات الثابتة والكتب الوهمية الـ 8 بـ `StreamBuilder<QuerySnapshot>` على كوليكشن `books`، مع بناء شريط التصنيفات ديناميكياً (`All` + التصنيفات الفريدة الفعلية)، وتصفية الكتب حسب التصنيف المختار، ومعالجة حالات `waiting` / `hasError` / Empty State، وفتح `BookDetailsScreen` عند الضغط على أي كتاب.
- **التأثير المتوقع:** تزامن كامل مع الكتب المدارة من لوحة المدير داخل تبويب التصنيفات، دون المساس بأي ملف في `admin/*` أو المصادقة أو البروفايل.

**الكود قبل التعديل (Before):**
```dart
  final List<String> categories = [
    "All", "Novels", "Self Love", "Science",
    "Romantic", "Horror", "Fantasy", "Science Fiction",
  ];
  int selectedIndex = 0;
  ... // 8 عناصر CategoryItemCard ثابتة من assets/images/category*.png
```

**الكود بعد التعديل (After):**
```dart
  String _selectedCategory = 'All';
  ...
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('books').snapshots(),
          builder: ..., // شريط تصنيفات ديناميكي + فلترة + ListView.separated + waiting/error/empty + فتح BookDetailsScreen
        ),
```

- **طريقة التراجع السريع (Rollback):** إزالة imports (`cloud_firestore`, `book_details_screen.dart`) وإرجاع `_CategoryScreanState` إلى قائمة التصنيفات والكتب الثابتة.

---

## ملخص الجزء التاسع: السلة وإتمام الطلب (`Cart` & `Checkout`)

- **التاريخ:** 2026-12-31
- **النطاق:** بناء `CartCubit` و`CartScreen` و`CheckoutScreen` + دعم Promo Code من كوليكشن `offers` + إنشاء الطلبات الحقيقية في كوليكشن `orders` وإنقاص `stock` بأمان عبر `runTransaction` + ربط Badge السلة في `MainScrean` و`BookDetailsScreen`.
- **الملفات التي لم تُمس:** جميع ملفات `admin/*`، شاشات المصادقة، البروفايل، و`app_routes.dart`.

| النوع | المسار | الحالة |
| --- | --- | --- |
| ملف جديد | `lib/cubit/cart_cubit/cart_state.dart` | تم الإنشاء |
| ملف جديد | `lib/cubit/cart_cubit/cart_cubit.dart` | تم الإنشاء |
| ملف جديد | `lib/Screans/all_App_screans/cart_screen.dart` | تم الإنشاء |
| ملف جديد | `lib/Screans/all_App_screans/checkout_screen.dart` | تم الإنشاء |
| ملف معدّل | `lib/main.dart` | تم التعديل |
| ملف معدّل | `lib/Screans/all_App_screans/main_screan.dart` | تم التعديل |
| ملف معدّل | `lib/Screans/all_App_screans/book_details_screen.dart` | تم التعديل |
| ملف معدّل | `lib/Screans/all_App_screans/home_screan.dart` | تم التعديل |
| ملف معدّل | `lib/Screans/all_App_screans/category_screan.dart` | تم التعديل |

---

## الملفات الجديدة (السلة وإتمام الطلب)

### `lib/cubit/cart_cubit/cart_state.dart` و `lib/cubit/cart_cubit/cart_cubit.dart`
- **الوصف:** إدارة حالة السلة بالكامل باستخدام `flutter_bloc` (`CartCubit` / `CartState` / `CartItem`).
- **المحتويات:**
  - `addItem` (يمنع `stock <= 0` ويمنع تجاوز `stock` المتاح).
  - `incrementQuantity` / `decrementQuantity` / `removeItem` / `clearCart`.
  - `applyPromoCode` (يتحقق من `offers` حيث `isActive == true` بمطابقة `code` غير حساسة لحالة الأحرف ويحسب `discountPercent%`).
  - حساب `subtotal` و`discountAmount` و`totalPrice` و`totalItems` بدقة رقمين عشريين.
- **طريقة التراجع السريع (Rollback):** حذف مجلد `lib/cubit/cart_cubit/` بعد التراجع عن تعديلات الملفات أدناه.

### `lib/Screans/all_App_screans/cart_screen.dart`
- **الوصف:** شاشة السلة (`CartScreen`) تعرض العناصر المضافة (صورة الغلاف/Placeholder، العنوان، السعر، `+` / `-`، حذف)، حقل `Promo Code` مع رسائل حالة واضحة، وملخص `Subtotal` / `Discount` / `Total` وزر `Proceed to Checkout`.
- **طريقة التراجع السريع (Rollback):** حذف `lib/Screans/all_App_screans/cart_screen.dart`.

### `lib/Screans/all_App_screans/checkout_screen.dart`
- **الوصف:** شاشة إتمام الطلب (`CheckoutScreen`) بحقول مرتبطة ببيانات المستخدم (`customerName`, `phone`, `address` مطلوب، `notes` اختياري).
- **آلية التنفيذ عند `Place Order`:**
  - التحقق من صحة الحقول وعدم فراغ السلة.
  - تنفيذ `FirebaseFirestore.instance.runTransaction`:
    1. قراءة كل كتب السلة أولاً.
    2. التحقق من توفر `stock` الكافي وإنقاصه بأمان (لا ينزل عن `0`).
    3. إنشاء مستند في كوليكشن `orders` بالحقول: `userId`, `customerName`, `customerEmail`, `phone`, `address`, `notes`, `items`, `subtotal`, `discountCode`, `discountPercent`, `discountAmount`, `totalPrice`, `status: 'pending'`, `createdAt`, `updatedAt`.
  - تفريغ السلة وعرض Dialog نجاح مع رقم الطلب المختصر (أول 8 أحرف).
- **طريقة التراجع السريع (Rollback):** حذف `lib/Screans/all_App_screans/checkout_screen.dart`.

---

## التعديلات على الملفات الموجودة (السلة وإتمام الطلب)

### 1. `lib/main.dart`
- **رقم السطر / الدالة:** `MyApp.build` — تغليف `MaterialApp` بـ `BlocProvider(create: (_) => CartCubit(), ...)`.
- **التأثير المتوقع:** مشاركة نفس نسخة `CartCubit` في كامل التطبيق بدون التأثير على التهيئة أو الـ routes.
- **طريقة التراجع السريع (Rollback):** إزالة `BlocProvider` وإعادة `MaterialApp` مباشرةً وحذف imports `flutter_bloc` و`CartCubit`.

### 2. `lib/Screans/all_App_screans/main_screan.dart`
- **رقم السطر / الكلاس:** `_MainScreanState` — إضافة تبويب `CartScreen` في `BottomNavigationBar` مع `Badge` حي لعدد العناصر (`state.totalItems`).
- **التأثير المتوقع:** وصول فوري للسلة من شريط التنقل السفلي مع تحديث فوري للعداد.
- **طريقة التراجع السريع (Rollback):** إزالة `CartScreen()` من `screens` وعنصر `Cart` من `items`.

### 3. `lib/Screans/all_App_screans/book_details_screen.dart`
- **رقم السطر / الكلاس:** `BookDetailsScreen` — إضافة `bookId` اختياري، أيقونة السلة مع Badge في `AppBar.actions`، و`bottomNavigationBar` بزر **`Add to Cart`** (معطّل بنص `"Out of stock"` لو `stock <= 0`).
- **التأثير المتوقع:** إضافة الكتاب للسلة مع التحقق من المخزون ورسالة `SnackBar` واضحة.
- **طريقة التراجع السريع (Rollback):** إزالة `bookId` و`actions` و`bottomNavigationBar`.

### 4. `lib/Screans/all_App_screans/home_screan.dart`
- **رقم السطر / الدالة:** `StreamBuilder` قسم الكتب — حفظ `final doc = docs[index];` وتمرير `bookId: doc.id` إلى `BookDetailsScreen`.
- **التأثير المتوقع:** ربط الكتاب المفتوح من `HomeScreen` بمعرّفه الحقيقي في Firestore.
- **طريقة التراجع السريع (Rollback):** حذف `bookId: doc.id`.

### 5. `lib/Screans/all_App_screans/category_screan.dart`
- **رقم السطر / الدالة:** `MaterialPageRoute` عند الضغط على `CategoryItemCard` — تمرير `bookId: doc.id` إلى `BookDetailsScreen`.
- **التأثير المتوقع:** ربط الكتاب المفتوح من `CategoryScrean` بمعرّفه الحقيقي في Firestore.
- **طريقة التراجع السريع (Rollback):** حذف `bookId: doc.id`.

## Splash Animation and Just-in-Time Image Permissions

- Replaced the static splash logo with a lightweight custom-painted, four-page book flip. The book then scales and shifts beside the staggered `Bazar` letters and the `App` suffix.
- Kept all existing `goNext()` authentication, onboarding, role, and route decisions unchanged; the animation runs for 2.6 seconds and navigation waits 2.7 seconds.
- Confirmed `main.dart` and `splash.dart` do not request image or camera permissions at startup. The Android manifest already contains only the requested `INTERNET`, `CAMERA`, `READ_MEDIA_IMAGES`, and `READ_EXTERNAL_STORAGE` (max SDK 32) permissions, so it was not changed.
- Improved permission-denial messages for profile photos and admin offer banners; book/author image uploads and checkout receipt uploads already use the shared helper.
- No audio files are present under `assets/audio/`. Since sound is optional, no audio dependency or placeholder audio files were added.

### Verification

- `flutter analyze`: 0 errors and 0 warnings; 4 existing `info` diagnostics remain for `Help_Center.dart`, `My_Acount.dart`, `Your_Favorites.dart`, and `order_History.dart`. These filenames were left unchanged.
- `flutter test`: 39/39 passed, including Splash animation/disposal and photo/camera permission-message tests.
