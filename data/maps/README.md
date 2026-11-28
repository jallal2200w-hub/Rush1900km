# داده‌های نقشه

بازی فقط از رابط `MapDataProvider` استفاده می‌کند. منبع نقشه‌ی فعال در `active_map.json` تعیین می‌شود.

| provider | فایل ورودی | کاربرد |
|---|---|---|
| `local_route` | مسیر دستی با مختصات متری | پیست آزمایشی فعلی |
| `osm_straight` | `tehran/hemmat.json` (ساخته‌شده با `tools/osm/fetch.py`) | نقشه‌ی فعال: بزرگراه همت، صاف‌شده |
| `geojson` | `LineString`های GeoJSON با مختصات جغرافیایی | نقشه واقعی تهران (پارت‌های بعد) |

## نمونه‌ی تنظیم برای تهران

```json
{
	"name": "تهران",
	"provider": "geojson",
	"file": "res://data/maps/tehran/roads.geojson",
	"origin_lat": 35.6997,
	"origin_lon": 51.3381,
	"attribution": "© OpenStreetMap contributors"
}
```

- ویژگی‌های خوانده‌شده از هر راه: `name`، `highway`، `lanes`، `width`.
- مبدأ پیش‌فرض: میدان آزادی. محور X شرق و ‎-Z شمال است.
- داده‌ی OpenStreetMap تحت مجوز ODbL است و نمایش attribution الزامی است.
- هنوز ساخته نشده (پارت‌های بعد): تقاطع‌ها، پل‌ها و ارتفاع زمین، بارگذاری تکه‌ای (streaming)
  و جابه‌جایی مبدأ (floating origin). برای مسافت‌های ده‌ها کیلومتری دو مورد آخر ضروری‌اند.
- پیش‌تنظیم Export فایل‌های `*.json` و `*.geojson` را داخل APK قرار می‌دهد.

## به‌روزرسانی نقشه‌ی همت

Workflow با نام **Fetch map data** داده را از سرورهای Overpass می‌گیرد و در شاخه‌ی `map-data` می‌گذارد؛
سپس `hemmat.json` را در `data/maps/tehran/` کپی و Commit کنید.
