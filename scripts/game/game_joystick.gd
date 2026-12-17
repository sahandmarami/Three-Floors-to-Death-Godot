class_name GameJoystick
extends Control
## توجه: نام VirtualJoystick در Godot 4.7 کلاس بومیِ موتور است — برای جلوگیری از
## تداخل رزولوشن کلاس، نام این کنترل GameJoystick انتخاب شد (رفع اشکال runtime).
## v0.3.0 — جوی‌استیک مجازی (دستور بازسازی گیم‌پلی فصل ۱ — بخش ۱ بند ۲):
##   · جایگزین کامل دکمه‌های چپ/راست قدیمی (حذف قطعی — نه مخفی‌کاری)
##   · حرکت پیوسته و آنالوگ: مقدار خروجی −۱..+۱ (سرعت ∝ جابه‌جایی دسته)
##   · رها کردن = توقف فوری شخصیت
##   · مدیریت چندلمسی: فقط ایندکس لمسیِ گرفته‌شده داخل ناحیه پردازش می‌شود؛
##     لمس‌های دیگر (شلیک/رابط) به مسیر خودشان می‌روند
##   · اندازه‌ها نسبی‌اند تا در اندازه‌های مختلف صفحهٔ Android درست بایستد
##   · ظاهر با پالت بازی (کارت/HUD) هماهنگ — بدون تصویر جدید

signal move_vec_changed(v: float)

const BASE_R := 52.0                 # v0.3.9 — شعاع پایه (فضای UI) — از ۶۲ به ۵۲
const KNOB_R := 26.0
const DEADZONE := 0.10               # v0.3.9 — کف مرده (نسبت به شعاع) — از ۰٫۱۲ به ۰٫۱۰
# v0.3.9 — ناحیهٔ لمس: قفل‌شده در گوشهٔ پایین-چپ (بالای ناحیهٔ زیرنویس).
# قبلاً ۳۴۰×۲۶۰ بود که با MOUSE_FILTER_STOP روی دکمه‌های بالا-چپ (کوله/صدا/توقف)
# می‌افتاد و کلیکشان را می‌گرفت (گزارش کاربر) — حالا کوچک‌تر و کاملاً پایین-چپ.
const AREA_W := 240.0
const AREA_H := 200.0
# v0.3.9 — منحنی سرعت افقی: خروجی مستقیماً از مؤلفهٔ افقی جابه‌جایی (d.x):
#   · بلافاصله بعد از کف مرده = حداقل ۰٫۵۵ سرعت (دیگر با کشیدنِ کوتاه/کم‌مورب
#     آراش کند راه نمی‌رود — ضرب دوگانهٔ mag×hx حذف شد)
#   · در ~۶۵٪ شعاع سرعت کامل ۱٫۰
#   · چپ و راست دقیقاً یک‌فرمول‌اند (تقارن کامل — بدون بایاس جهت)
const OUT_MIN := 0.55
const OUT_FULL_AT := 0.65

# v0.4.0 §1 — مرز شفاف رویدادهای شبیه‌سازی‌شده: رویدادهای تولیدی گودو از لمس↔ماوس
# همیشه device = DEVICE_ID_EMULATION (−۱) دارند (پروب input_probe — آزمون تجربی).
# هر «مسیر واقعی» فقط از رویدادهای سخت‌افزاری (device ≥ ۰) پیروی می‌کند:
#   · اندروید: لمس واقعی انگشت (هر ایندکسی) — ماوسِ شبیه‌سازی‌شده نادیده
#   · دسکتاپ: ماوس واقعی — لمسِ شبیه‌سازی‌شده از ماوس نادیده
# ایراد قبلی: ماوسِ شبیه‌سازی‌شدهٔ انگشت اول «قبل از» لمس واقعی می‌رسید و جلسهٔ
# ماوس (_touch_idx=۲۵۵) باز می‌شد؛ بعد لمس واقعی به‌خاطر _touch_idx ≠ −۱ دور ریخته
# می‌شد — جوی‌استیک به‌جای مسیر لمسِ ایندکس‌دار، مسیر شکنندهٔ شبیه‌سازی می‌رفت.

var _touch_idx := -1                 # ایندکس لمسی فعال (−۱ = هیچ)
var _mouse_active := false           # جلسهٔ ماوس دسکتاپ
var _origin := Vector2.ZERO          # مرکز پایه (محل شروع لمس)
var _knob := Vector2.ZERO            # آفست دسته از مرکز
var _active := false

func _init() -> void:
        name = "GameJoystick"
        custom_minimum_size = Vector2(AREA_W, AREA_H)
        size = Vector2(AREA_W, AREA_H)
        mouse_filter = Control.MOUSE_FILTER_STOP

func _ready() -> void:
        # v0.3.9 — قفل صریح در گوشهٔ پایین-چپ (بالای ناحیهٔ زیرنویس).
        # ایراد قبلی: set_anchors_preset(PRESET_BOTTOM_LEFT) همراه با آفست‌های
        # به‌جامانده از _init و بازنویسی آفست‌ها در hud.gd، مستطیل ۳۴۰×۴۷۶ را
        # در بالا-چپ صفحه می‌نشاند که با MOUSE_FILTER_STOP روی دکمه‌های
        # کوله‌پشتی/صدا/توقف می‌افتاد و کلیکشان را می‌گرفت (گزارش کاربر).
        # حالا هر چهار anchor و هر چهار آفست صریح‌اند — هیچ preset متغیری
        # در کار نیست و مستطیل دقیقاً ۲۴۰×۲۰۰ در پایین-چپ می‌نشیند:
        anchor_left = 0.0
        anchor_right = 0.0
        anchor_top = 1.0
        anchor_bottom = 1.0
        offset_left = 14.0
        offset_right = 14.0 + AREA_W
        offset_bottom = -64.0
        offset_top = -64.0 - AREA_H

func _gui_input(ev: InputEvent) -> void:
        # v0.4.0 §1 — رویدادهای شبیه‌سازی‌شده (device = −۱) کامل نادیده گرفته می‌شوند
        if ev.device == InputEvent.DEVICE_ID_EMULATION:
                return
        if ev is InputEventScreenTouch:
                if ev.pressed and _touch_idx == -1:
                        _touch_idx = ev.index
                        _origin = ev.position
                        _knob = Vector2.ZERO
                        _active = true
                        accept_event()
                elif not ev.pressed and ev.index == _touch_idx:
                        _release()
                        accept_event()
        elif ev is InputEventScreenDrag and ev.index == _touch_idx:
                _update_drag(ev.position)
                accept_event()
        elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
                # دسکتاپ/ماوس — emulate_touch_from_mouse رویداد لمسی هم می‌سازد؛
                # این شاخه فقط پشتیبان است
                if ev.pressed and _touch_idx == -1:
                        _touch_idx = 255
                        _mouse_active = true
                        _origin = ev.position
                        _knob = Vector2.ZERO
                        _active = true
                        accept_event()
                elif not ev.pressed and _mouse_active:
                        _release()
                        accept_event()
        elif ev is InputEventMouseMotion and _mouse_active:
                _update_drag(ev.position)
                accept_event()

func _update_drag(pos: Vector2) -> void:
        var d := pos - _origin
        var len_ := d.length()
        if len_ > BASE_R:
                d = d / len_ * BASE_R
        _knob = d
        var v := 0.0
        # v0.3.9 — خروجی افقی مستقیماً از d.x (ضرب دوگانهٔ mag×hx حذف شد):
        # به محض عبور از کف مرده حداقل ۰٫۵۵، در ۶۵٪ شعاع سرعت کامل ۱٫۰ —
        # قرینهٔ کامل چپ/راست از abs(d.x)
        var rn := absf(d.x) / BASE_R
        if rn > DEADZONE:
                var t := (rn - DEADZONE) / (OUT_FULL_AT - DEADZONE)
                v = signf(d.x) * clampf(OUT_MIN + (1.0 - OUT_MIN) * t, OUT_MIN, 1.0)
        move_vec_changed.emit(v)
        queue_redraw()

func _release() -> void:
        _touch_idx = -1
        _mouse_active = false
        _active = false
        _knob = Vector2.ZERO
        move_vec_changed.emit(0.0)
        queue_redraw()

## v0.4.0 §1 — ریست عمومی: وقتی کنترل مخفی می‌شود (توقف/فروشگاه/کوله) انگشت
## رها نمی‌شود و هیچ رویداد رهایی هم به کنترل مخفی نمی‌رسد — بدون این ریست،
## پس از بستن منو آراش با سرعتِ آخرین حالتِ دسته خودش راه می‌رود (گزارش رفتار چسبیده).
func reset() -> void:
        _release()

func _draw() -> void:
        # مرکز پایه در حالت ساکن — داخل ناحیهٔ ۲۴۰×۲۰۰ پایین-چپ
        var c := _origin if _active else Vector2(AREA_W * 0.36, AREA_H * 0.62)
        # ناحیهٔ پایه — حلقهٔ بیرونی + بدنهٔ نیمه‌شفاف (پالت HUD بازی)
        draw_circle(c, BASE_R + 8, Color(0.039, 0.067, 0.149, 0.22))
        draw_circle(c, BASE_R, Color(0.078, 0.125, 0.259, 0.40))
        draw_arc(c, BASE_R, 0, TAU, 48, Color(0.24, 0.33, 0.55, 0.75), 2.4, true)
        # نشانگرهای جهت (۴ فلش کوچک داخل حلقه)
        var arrow_c := Color(0.69, 0.77, 0.94, 0.5)
        for dir_v in [Vector2.LEFT, Vector2.RIGHT]:
                var tip: Vector2 = c + dir_v * (BASE_R - 12.0)
                var b1: Vector2 = tip + dir_v.orthogonal() * 6.0 - dir_v * 8.0
                var b2: Vector2 = tip - dir_v.orthogonal() * 6.0 - dir_v * 8.0
                draw_colored_polygon(PackedVector2Array([tip, b1, b2]), arrow_c)
        # دسته — با رنگ طلایی ملایم هنگام فعال بودن
        var kc := UiKit.GOLD if _active else Color(0.85, 0.88, 0.96, 0.85)
        draw_circle(c + _knob, KNOB_R, Color(0.16, 0.22, 0.42, 0.92))
        draw_circle(c + _knob, KNOB_R - 3, kc * Color(1, 1, 1, 0.55 if _active else 0.35))
        draw_arc(c + _knob, KNOB_R, 0, TAU, 40, kc, 2.0, true)
