# LBank Gold — Windows Desktop

نسخهٔ دسکتاپ ویندوزی برنامهٔ ثبت معاملات، مدیریت دارایی، تحلیل بازار و گزارش‌گیری.

## ساخت محلی

1. Flutter 3.44 یا جدیدتر و Visual Studio 2022 با Desktop development with C++ را نصب کنید.
2. در ریشهٔ پروژه اجرا کنید:
   `flutter create --platforms=windows --project-name=lbank_gold .`
3. سپس:
   `flutter pub get`
4. ساخت نسخهٔ انتشار:
   `flutter build windows --release`

## پایگاه داده

در ویندوز از SQLite با `sqflite_common_ffi` استفاده می‌شود و فایل پایگاه داده در پوشهٔ Application Support ذخیره می‌شود. در Android همچنان پیاده‌سازی native خود `sqflite` فعال است.

## وب‌سایت تحلیل

در ویندوز، به‌جای WebView داخلی، وب‌سایت تحلیل در مرورگر پیش‌فرض سیستم باز می‌شود؛ در Android همچنان WebView داخلی حفظ شده است.

## Build خودکار

از GitHub Actions با اجرای workflow با نام **Windows Desktop Build** می‌توان بستهٔ ZIP نسخهٔ ویندوز را دریافت کرد.
