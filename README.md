# پیامک بعد از تماس (sms_after_call)

پروژه Flutter برای ارسال خودکار/دستی پیامک بعد از تماس.

## بیلد

```bash
cp android/local.properties.example android/local.properties
# flutter.sdk و sdk.dir را تنظیم کنید
flutter pub get
flutter build apk --release
```

خروجی: `build/app/outputs/flutter-apk/app-release.apk`

## Codemagic
فایل `codemagic.yaml` آماده است (Java 21، Flutter stable، APK release).

## نسخه‌ها
- AGP 9.3.1 / Gradle 9.5.0 / Kotlin 2.4.20
- call_log ^6.0.1 (بدون jcenter)
- Java 17 در ماژول اپ

## محدودیت پس‌زمینه
تشخیص پایان تماس بعد از Force Stop اپ **تضمینی نیست**. جزئیات در `BUILD_FIX_REPORT.md` و صفحه تنظیمات اپ.

## قابلیت‌ها
الگوها، قانون‌ها، زمان‌بندی/تاریخچه، تنظیمات، ارسال مستقیم SMS، تشخیص تماس، جلوگیری از تکرار.
