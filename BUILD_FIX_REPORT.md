# گزارش اصلاح بیلد Codemagic / call_log

## آزمایش بیلد
**بیلد واقعی APK در این محیط اجرا نشده است** (Flutter SDK و Android SDK کامل برای `flutter build apk` در دسترس نیست).  
اصلاحات بر اساس خطای Codemagic، مستندات `call_log 6.0.1` و سازگاری AGP/Gradle/Kotlin انجام شده است.

## علت خطای قبلی
1. **`jcenter()`** در `call_log 4.0.0` — متد `jcenter()` در Gradle/AGP جدید حذف شده.  
   **راه‌حل:** ارتقا به `call_log: ^6.0.1` که فقط `google()` و `mavenCentral()` دارد (بدون دستکاری Pub Cache).

2. **ترتیب پلاگین Kotlin/Android** — پلاگین Kotlin باید بعد از Android اعمال شود.  
   **راه‌حل:** در `app/build.gradle`:
   ```
   id "com.android.application"
   id "org.jetbrains.kotlin.android"
   id "dev.flutter.flutter-gradle-plugin"
   ```

## نسخه‌های نهایی (مطابق درخواست شما)
| مورد | نسخه |
|------|------|
| AGP | 9.3.1 |
| Gradle | 9.5.0 |
| Kotlin | 2.4.20 |
| Java (اپ) | 17 |
| Java (Codemagic) | 21 |
| call_log | ^6.0.1 |
| permission_handler | 11.3.1 (override) |
| intl | 0.19.0 (override) |

## فایل‌های تغییرکرده و علت

| فایل | علت |
|------|-----|
| `pubspec.yaml` | `call_log ^6.0.1`، SDK `>=3.6.0`، overrides برای intl/permission_handler |
| `android/settings.gradle` | AGP 9.3.1 + Kotlin 2.4.20 |
| `android/app/build.gradle` | Java 17، `coreLibraryDesugaring` برای call_log 6، ترتیب پلاگین‌ها، `org.jetbrains.kotlin.android` |
| `android/build.gradle` | فقط google/mavenCentral |
| `android/gradle.properties` | `android.newDsl=false`، `android.builtInKotlin=false` |
| `android/gradle/wrapper/*` | Gradle 9.5.0 + jar/scripts |
| `android/app/src/main/AndroidManifest.xml` | `READ_PHONE_NUMBERS` + `WRITE_CALL_LOG` برای call_log 6 |
| `codemagic.yaml` | Java 21، local.properties، `flutter build apk --release` |
| `android/local.properties.example` | راهنمای مسیر SDK |

## سازگاری کد Dart با call_log 6.0.1
API عمومی (`CallLog.query`، `CallLogEntry`، `CallType`) حفظ شده و با کد فعلی سازگار است.  
مجوز runtime همچنان از `permission_handler` برای phone/sms گرفته می‌شود.

## محدودیت پس‌زمینه (بدون تغییر ادعای نادرست)
تشخیص تماس وقتی اپ Force Stop شده باشد **تضمین نمی‌شود**. این محدودیت اندروید است و در README/تنظیمات اپ ذکر شده.

## بیلد محلی / Codemagic
```bash
cp android/local.properties.example android/local.properties
# مسیرها را پر کنید
flutter pub get
flutter build apk --release
```
