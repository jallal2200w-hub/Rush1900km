# Car Rush 1900km

بازی سه‌بعدی رانندگی برای Android با **Godot 4.7.2** (رندرر Compatibility). هدف نهایی: سفر جاده‌ای ۱۹۰۰ کیلومتری روی نقشه واقعی تهران.

## وضعیت: پارت ۱

- خودروی قابل رانندگی (گاز، ترمز، دنده عقب، فرمان وابسته به سرعت، برخورد با حفاظ)
- کنترل لمسی چندانگشتی + کیبورد (WASD / جهت‌ها، `R` برگشت به جاده، `Esc` توقف)
- دوربین سوم‌شخص، حالت Landscape
- پیست آزمایشی حدود ۳٫۵ کیلومتر، زمین، آسمان غروب، نور و سایه، کوه و درخت
- منوی شروع، تنظیمات ذخیره‌شونده، منوی توقف

**هنوز ساخته نشده:** نقشه واقعی تهران، مسیر ۱۹۰۰ کیلومتری، ترافیک، صدا، ذخیره‌ی پیشرفت.

## دریافت APK

در GitHub: **Actions → Android APK →** آخرین اجرای موفق **→ Artifacts → `CarRush1900km-apk`**.
فایل zip را باز کنید و `CarRush1900km.apk` را نصب کنید (Android 7 به بالا، ‎ARM 32/64 بیت). نسخه‌ی debug است.

### امضای ثابت (برای به‌روزرسانی بدون حذف نسخه قبلی)

به‌طور پیش‌فرض هر اجرا کلید امضای موقت می‌سازد. برای امضای ثابت، یک keystore بسازید و مقدار base64 آن را در
Secret با نام `ANDROID_DEBUG_KEYSTORE_BASE64` بگذارید (alias: `androiddebugkey`، رمز: `android`):

```bash
keytool -genkeypair -keystore debug.keystore -storepass android -keypass android \
  -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug"
base64 -w0 debug.keystore
```

فایل keystore را در مخزن Commit نکنید.

## اجرا و آزمایش

```bash
godot --path .                 # اجرای بازی (یا باز کردن پروژه در ویرایشگر)
tools/run_checks.sh godot      # import و تست‌های headless
```

## ساختار

| مسیر | محتوا |
|---|---|
| `scripts/vehicle/` | فیزیک رانندگی و ساخت ظاهر خودرو |
| `scripts/map/` | منابع نقشه (مسیر دستی و GeoJSON) |
| `scripts/world/` | جاده، زمین، آسمان، مناظر |
| `scripts/camera/`، `scripts/ui/` | دوربین، کنترل لمسی، HUD و منوها |
| `data/vehicles/` | مشخصات و ظاهر خودرو — [راهنمای هماهنگی با عکس](data/vehicles/README.md) |
| `data/maps/` | داده نقشه — [راهنمای افزودن تهران](data/maps/README.md) |
| `tests/`، `tools/` | تست‌ها و اسکریپت‌های CI |

## فونت

[Vazirmatn](https://github.com/rastikerdar/vazirmatn) با مجوز SIL OFL 1.1 (`assets/fonts/OFL.txt`).
