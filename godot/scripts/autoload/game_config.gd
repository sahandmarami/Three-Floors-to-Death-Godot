extends Node
## فاز صفر — ثابت‌های پروژه + تنظیمات پایدار (فاز ۲٫۱).
## تنظیمات (صدا/لرزش) و وضعیت «پیام آموزشی شب» در user://settings.cfg ذخیره می‌شود
## تا حتی بعد از بستن بازی یا شروع دوباره، وضعیت درست بماند.

## Canvas اصلی بازی در HTML مرجع: <canvas id="game" width="960" height="560">
const ORIGINAL_CANVAS := Vector2i(960, 560)

## نسخهٔ مرجع مهاجرت: HTML اصلی با اعمال همهٔ وصله‌ها تا v43
const REFERENCE_VERSION := "HTML v43 (تمام وصله‌ها اعمال شده)"

## پلتفرم هدف تعیین‌شده توسط کاربر
const TARGET_PLATFORM := "android"

## ریشه‌های دارایی‌ها
const DIR_IMAGES := "res://assets/images"
const DIR_AUDIO := "res://assets/audio"
const DIR_FONTS := "res://assets/fonts"
const DIR_FONTS_TTF := "res://assets/fonts/ttf"
## اسپرایت‌های شخصیت‌ها — اسپرایت‌های ارسالی کاربر
const DIR_CHARACTERS := "res://assets/characters"

# ---------- تنظیمات پایدار (m27-grid34 مرجع) ----------
const CFG_PATH := "user://settings.cfg"

var sfx_on := true                # جلوه‌های صوتی
var music_on := true              # موسیقی محیطی
var shake_on := true              # لرزش صفحه
var volume := 50.0                # بلندی صدا (۰..۱۰۰)
var night_hint_shown := false     # پیام آموزشی تغییر روز به شب — یک‌بار برای همیشه
# v0.3.7 §1 — «نمایش دکمه‌های کنترل (جوی‌استیک و شلیک)»: تنظیمِ ذخیره‌شدنی؛
# پیش‌فرض روشن تا دکمهٔ شلیک دایره‌ای و جوی‌استیک حرکت هرگز از صفحه حذف نشوند؛
# روی دسکتاپ هم از تنظیمات قابل روشن/خاموش است (اگر بازیکن بخواهد فعال می‌ماند).
var touch_controls_on := true

func _ready() -> void:
        _ensure_audio_buses()
        load_cfg()
        apply_audio()

## ساخت باس‌های SFX/Music/Voice — همه به Master (دکمهٔ قطع صدا همه را قطع می‌کند)
func _ensure_audio_buses() -> void:
        for bus_name in ["SFX", "Music", "Voice"]:
                if AudioServer.get_bus_index(bus_name) == -1:
                        var idx := AudioServer.bus_count
                        AudioServer.add_bus(idx)
                        AudioServer.set_bus_name(idx, bus_name)
                        AudioServer.set_bus_send(idx, "Master")

## اعمال تنظیمات صدا روی باس‌ها
func apply_audio() -> void:
        var master := AudioServer.get_bus_index("Master")
        AudioServer.set_bus_volume_db(master, linear_to_db(clampf(volume / 100.0, 0.0005, 1.0)))
        AudioServer.set_bus_mute(master, volume <= 0.0)
        var sfx := AudioServer.get_bus_index("SFX")
        if sfx != -1:
                AudioServer.set_bus_mute(sfx, not sfx_on)
        var voc := AudioServer.get_bus_index("Voice")
        if voc != -1:
                AudioServer.set_bus_mute(voc, not sfx_on)   # گفتار با جلوه‌های صوتی خاموش می‌شود
        var mus := AudioServer.get_bus_index("Music")
        if mus != -1:
                AudioServer.set_bus_mute(mus, not music_on)

func save_cfg() -> void:
        var cf := ConfigFile.new()
        cf.set_value("audio", "sfx_on", sfx_on)
        cf.set_value("audio", "music_on", music_on)
        cf.set_value("audio", "volume", volume)
        cf.set_value("game", "shake_on", shake_on)
        cf.set_value("game", "night_hint_shown", night_hint_shown)
        cf.set_value("game", "touch_controls_on", touch_controls_on)
        cf.save(CFG_PATH)

func load_cfg() -> void:
        var cf := ConfigFile.new()
        if cf.load(CFG_PATH) != OK:
                return
        sfx_on = bool(cf.get_value("audio", "sfx_on", true))
        music_on = bool(cf.get_value("audio", "music_on", true))
        volume = float(cf.get_value("audio", "volume", 50.0))
        shake_on = bool(cf.get_value("game", "shake_on", true))
        night_hint_shown = bool(cf.get_value("game", "night_hint_shown", false))
        touch_controls_on = bool(cf.get_value("game", "touch_controls_on", true))
