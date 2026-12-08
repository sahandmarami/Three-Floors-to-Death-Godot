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

const BASE_R := 62.0                 # شعاع پایه (فضای UI)
const KNOB_R := 26.0
const DEADZONE := 0.12               # v0.3.2 بخش ۳ — کف مردهٔ ملایم‌تر (حرکت چپ/راست راحت‌تر)
# v0.3.2 بخش ۳ — ناحیهٔ لمس بزرگ‌تر از قبل؛ جای طبیعی شست: پایین-چپ، بالای ناحیهٔ زیرنویس
const AREA_W := 340.0
const AREA_H := 260.0
# حساسیت افقی — v0.3.2 بخش ۳: حتی با زاویهٔ ~۴۵ درجه هم قدرت کامل چپ/راست؛
# هر دو سمت دقیقاً یک‌فرمول‌اند (تقارن کامل — بدون بایاس جهت)
const H_SENS := 0.74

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
        # چسبیده به پایین-چپ — v0.3.2 بخش ۳: کمی پایین‌تر (جای طبیعی شست) ولی
        # نه روی دکمه‌ها/نوار بالایی و نه زیر ناحیهٔ زیرنویس دیالوگ‌ها
        set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
        grow_vertical = Control.GROW_DIRECTION_BEGIN
        grow_horizontal = Control.GROW_DIRECTION_END
        offset_left = 4.0
        offset_bottom = -62.0

func _gui_input(ev: InputEvent) -> void:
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
        if len_ > BASE_R * DEADZONE:
                # v0.3.1 بخش ۳ — نقشه‌برداری نرم: صفرِ دقیق روی لبهٔ کف مرده و یکِ کامل
                # روی لبهٔ پایه؛ دیگر پرش سرعت هنگام عبور از کف مرده وجود ندارد
                var mag := (len_ / BASE_R - DEADZONE) / (1.0 - DEADZONE)
                # v0.3.2 بخش ۳ — مؤلفهٔ افقی با حساسیت H_SENS: کشیدن مورب هم قدرت
                # چپ/راست می‌دهد (عدد بزرگ‌تر از len_) — چپ و راست متقارن و بی‌تلاش
                var hx := absf(d.x) / maxf(H_SENS * len_, 0.001)
                v = signf(d.x) * minf(1.0, mag) * minf(1.0, hx)
        move_vec_changed.emit(v)
        queue_redraw()

func _release() -> void:
        _touch_idx = -1
        _mouse_active = false
        _active = false
        _knob = Vector2.ZERO
        move_vec_changed.emit(0.0)
        queue_redraw()

func _draw() -> void:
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
