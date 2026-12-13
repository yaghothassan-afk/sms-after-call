# پیامک بعد از تماس (SMS After Call)

پروژه کامل Flutter — آماده باز شدن در Android Studio و بیلد با Codemagic / `flutter build apk`.

## محدودیت مهم اندروید (بخوانید)

**تشخیص پایان تماس وقتی اپ Force Stop شده یا توسط سیستم از حافظه خارج شده باشد تضمین نمی‌شود.**

روی Android 10+ محدودیت‌های پس‌زمینه شدید است. این اپ:
- وقتی **باز یا در پس‌زمینه اخیر** باشد، با `PhoneStateListener` و `BroadcastReceiver` رویداد پایان تماس را می‌گیرد.
- وقتی کاربر اپ را از Recent Tasks جارو کند یا Force Stop کند، رویداد تماس **ممکن است نرسد**.
- ارسال خودکار در آن حالت **قابلیت قطعی نیست**؛ به‌عنوان «بهترین تلاش» در نظر بگیرید.
- برای اطمینان: بعد از تماس مهم، اپ را باز کنید و از دکمه «ارسال برای آخرین تماس» استفاده کنید.

## ساخت APK

### پیش‌نیاز
- Flutter SDK (3.16+)
- Android SDK

### مراحل
```bash
cd sms_after_call
cp android/local.properties.example android/local.properties
# مسیر flutter.sdk و sdk.dir را در local.properties اصلاح کنید

flutter pub get
flutter build apk --release
```

خروجی: `build/app/outputs/flutter-apk/app-release.apk`

### Android Studio
1. Open پوشه `sms_after_call`
2. صبر برای Gradle Sync
3. اگر `local.properties` نیست از روی example بسازید
4. Build → Flutter → Build APK

### Codemagic
- Workflow: Flutter
- Script استاندارد `flutter build apk --release`
- فایل‌های `gradlew` و `gradle-wrapper.jar` داخل پروژه هستند

## نسخه‌ها
| مورد | نسخه |
|------|------|
| AGP | 8.1.4 |
| Gradle | 8.3 |
| Kotlin | 1.9.22 |
| compileSdk / targetSdk | 34 |
| minSdk | 23 |

## Application ID
`com.example.sms_after_call`

## کانال‌های Native
- `com.example.sms_after_call/sms`
- `com.example.sms_after_call/call_events`

## مجوزها
READ_PHONE_STATE, READ_CALL_LOG, PROCESS_OUTGOING_CALLS, SEND_SMS, READ_SMS, RECEIVE_SMS, CALL_PHONE, INTERNET

## جلوگیری از تکرار
کلید یکتا بر اساس شماره + روز تقویمی در SharedPreferences ذخیره می‌شود.

## ساختار
```
sms_after_call/
├── android/
│   ├── gradlew, gradlew.bat
│   ├── gradle/wrapper/gradle-wrapper.jar
│   ├── app/src/main/kotlin/.../MainActivity.kt
│   ├── app/src/main/kotlin/.../CallStateReceiver.kt
│   └── ...
├── lib/
└── pubspec.yaml
```
