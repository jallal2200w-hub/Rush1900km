# ظاهر خودرو

ظاهر (`player_car.tres`) و رفتار رانندگی (`player_car_spec.tres`) از هم جدا هستند.

## هماهنگ کردن با خودروی شما

برای بهترین نتیجه این عکس‌ها را بفرستید: **نمای کنار (کاملاً از پهلو)**، **نمای پشت**، **نمای جلو** و یک عکس سه‌رخ.
همچنین مدل و سال خودرو را بنویسید.

تبدیل عکس به ظاهر خودرو **خودکار نیست**؛ مقادیر زیر از روی عکس تنظیم می‌شوند:

| ویژگی عکس | تنظیم |
|---|---|
| نیم‌رخ بدنه | `body_sections` و `cabin_sections` |
| رنگ بدنه و براقی | `paint_color`، `paint_metallic`، `paint_roughness` |
| رینگ و چرخ | `rim_color`، `spoke_count`، `wheel_radius` |
| محور چرخ‌ها | `front_axle_z`، `rear_axle_z`، `axle_half_width` |
| چراغ‌ها، بال، پلاک | `headlight_color`، `taillight_color`، `has_spoiler`، `plate_text` |

ظاهر ساخته‌شده ساده (low-poly) است. برای شباهت دقیق، یک مدل سه‌بعدی `.glb` را در `custom_model` قرار دهید
و در صورت نیاز `custom_model_scale`، `custom_model_offset` و `custom_model_yaw_degrees` را تنظیم کنید.
چرخ‌های مدل اگر `Wheel_FL`، `Wheel_FR`، `Wheel_RL` و `Wheel_RR` نام داشته باشند (محور چرخش X) متحرک می‌شوند.
