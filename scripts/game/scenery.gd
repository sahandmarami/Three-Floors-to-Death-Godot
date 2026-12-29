class_name Scenery
extends Node2D
## v0.4.4 — پس‌زمینهٔ وکتوری fallback (آسمان آبی ساده و تپه‌های سبز) کامل حذف شد
## (دستور کاربر: «تا فقط پس‌زمینهٔ شهری نمایش داده شود»).
## تنها پس‌زمینهٔ محیط = ویدیوی شهری روز/شب (SceneBackdrop + GroundStrip)؛ این گره
## فقط رعدوبرقِ درامِ فصل ۱ را روی ویدیو رسم می‌کند (اثر حفظ‌شدهٔ v0.2.8 بند ۴).

var dayness := 0.0
var anim_time := 0.0

var lightning_t := 9.0
var lightning_a := 0.0

func _ready() -> void:
        lightning_t = randf_range(TFTD.CHAPTER_1.lightningMin, TFTD.CHAPTER_1.lightningMax)

func _process(delta: float) -> void:
        # رعدوبرق — هم‌ارز updateLightning مرجع؛ روی ویدیوی پس‌زمینه می‌درخشد
        lightning_t -= delta
        if lightning_t <= 0.0:
                lightning_t = randf_range(TFTD.CHAPTER_1.lightningMin, TFTD.CHAPTER_1.lightningMax)
                lightning_a = 1.0
        if lightning_a > 0.0:
                lightning_a = maxf(0.0, lightning_a - delta * 2.6)
        queue_redraw()

func _draw() -> void:
        _draw_lightning_fx()

## رعدوبرق — افقت شب، در کل عرض جهان (با دوربین هرجا هست قاب را می‌گیرد)
func _draw_lightning_fx() -> void:
        var W := TFTD.WORLD_W
        var H := TFTD.H
        var GY := TFTD.GROUND_Y
        var d := dayness
        if lightning_a > 0.02 and d < 0.5:
                var flick := 0.55 + 0.45 * absf(sin(anim_time * 55))
                var k: float = lightning_a * flick
                draw_rect(Rect2(-20, -20, W + 40, GY + 20), Color(0.804, 0.882, 1.0, 0.30 * k))
                draw_rect(Rect2(-20, GY, W + 40, H - GY + 20), Color(0.804, 0.882, 1.0, 0.10 * k))
