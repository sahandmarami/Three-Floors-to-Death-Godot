extends Control
## فاز صفر — صحنهٔ بوت. فقط وضعیت پروژه را نشان می‌دهد.
## هیچ گیم‌پلی، دشمن، برجک، سلاح یا موجی پیاده‌سازی نشده است.

func _ready() -> void:
        var info := $Center/VBox/Info
        info.text = "فاز صفر — اسکلت پروژهٔ Godot ۴ (بدون گیم‌پلی)\n"
        info.text += "دارایی‌های رسمی: %d تصویر، %d صوت، %d فونت (WOFF2+TTF)\n" % [
                AssetRegistry.images.size(),
                AssetRegistry.audio.size(),
                AssetRegistry.fonts_woff2.size() + AssetRegistry.fonts_ttf.size(),
        ]
        info.text += "اسپرایت شخصیت‌ها: %d فایل — ایمپورت آزمایشی، بدون استفاده تا تأیید\n" % [AssetRegistry.character_files.size()]
        info.text += "Canvas اصلی: %d×%d — مرجع: %s — پلتفرم هدف: %s" % [
                GameConfig.ORIGINAL_CANVAS.x,
                GameConfig.ORIGINAL_CANVAS.y,
                GameConfig.REFERENCE_VERSION,
                GameConfig.TARGET_PLATFORM,
        ]
        # تست سیگنال لمسی فقط در کنسول چاپ می‌شود (بدون هیچ اثر گیم‌پلی)
        MobileInput.touch_tap.connect(func(pos: Vector2) -> void:
                print("[MobileInput] tap در %s — فاز صفر: بدون اثر" % pos)
        )
