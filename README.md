# Car Rush 1900km

بازی سه‌بعدی رانندگی برای Android با **Godot 4.7.2** (رندرر Compatibility). هدف نهایی: سفر جاده‌ای ۱۹۰۰ کیلومتری روی نقشه واقعی تهران.

## وضعیت: پارت ۲ — بزرگراه همت

- مسیر **کاملاً مستقیم** بر اساس بزرگراه همت تهران؛ پیچ‌های واقعی صاف شده‌اند و جای هر چیز نسبت به جاده حفظ شده است
- ساختمان‌ها (شکل پلان)، درخت‌ها، پارک‌ها و پل‌های عابر از داده‌ی OpenStreetMap؛ درخت و گلِ حاشیه‌ی جاده تزئینی و افزوده است
- شتاب تا **۱۹۰۰ کیلومتر بر ساعت** (در بازی واقعاً حدود ۵۲۸ متر در ثانیه)؛ در پایان مسیر از ابتدا ادامه می‌یابد
- نمای **داخل خودرو** با سرعت‌سنج ۰ تا ۱۹۰۰ و فرمان متحرک؛ دکمه‌ی دوربین (کلید `C`) نمای بیرون
- صدای موتور، ترمز و باد (ساخته‌شده در خود بازی)، خط ترمز
- برج میلاد با تناسب برگرفته از عکس، رشته‌کوه البرز در شمال
- روی هر پل عابر یک حدیث با ذکر سند (`data/hadith.json`)
- کنترل لمسی چندانگشتی + کیبورد (`WASD` / جهت‌ها، `R` برگشت به جاده، `Esc` توقف)

**هنوز ساخته نشده:** مسیر ۱۹۰۰ کیلومتری، ترافیک، ذخیره‌ی پیشرفت.

محدودیت داده: ارتفاع بیشتر ساختمان‌ها در نقشه ثبت نشده و تخمینی است؛ پستی‌وبلندی زمین مدل نشده است.

© OpenStreetMap contributors — ODbL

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

### امضای انتشار

با تنظیم سه Secret با نام‌های `ANDROID_RELEASE_KEYSTORE_BASE64`، `ANDROID_RELEASE_KEYSTORE_PASSWORD` و
`ANDROID_RELEASE_KEY_ALIAS`، هر اجرا علاوه بر نسخه‌ی آزمایشی، `CarRush1900km-release.apk` امضاشده هم می‌سازد.
فایل keystore و رمز آن را هرگز در مخزن قرار ندهید.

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
