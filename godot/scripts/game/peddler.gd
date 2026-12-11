class_name Peddler
extends Node2D
## فروشندهٔ دوره‌گرد — با اسپرایت‌های راه‌رفتنِ کاربر (۴ ظاهر، بدون چهرهٔ پنجم — تصمیم پروژه).
## رفتار وفادار به v43 (خطوط ۱۲۳۱۰..۱۲۴۰۴): از یک سمت می‌آید (تناوبی)، پای برج می‌ایستد،
## حرف می‌زند، قفسهٔ کالا باز می‌شود، تا غروب می‌ماند و از همان سمت می‌رود.

signal talk_line(idx: int)
signal shop_ready
signal left

const WALK_SPEED := 118.0
const LEAVE_SPEED := 150.0
# v0.3.8 §4 — خروجِ سریع در شروع شب (دستور: «سریع و تمیز از سمت خود خارج شود»):
# مسیر خروج از پای برج تا بیرونِ قاب ~۱۱۳۵px است؛ با ۱۵۰px/s حدود ۷٫۶ ثانیه طول
# می‌کشید و فروشنده در موج‌های شب کنار برج جا می‌ماند. ۴۰۰px/s ≈ ۲٫۸ ثانیه —
# تقریباً هم‌گام با تاریک‌شدن آسمان (گذار dayness ~۲٫۲ ثانیه).
const LEAVE_SPEED_FAST := 400.0
# v0.2.9 — بیرونِ پهنای جدید برج (۱۰۶ + نیم‌پهنای دستفروش + حاشیه) تا پای برج شناور نماند
const STAND_OFF := 135.0          # فاصلهٔ ایستادن از مرکز برج (متناسب با برج پهن‌تر v0.2.9)

var active := false
var phase := "idle"                # idle | enter | talk | stay | leave
var meeting := ""                  # "" | "m1" — گفت‌وگوی داستانی ملاقات ۱ (بخش ۵ v0.2.3)
var look := 0                      # ۰..۳ — ایندکس ظاهر (اسپرایت کاربر)
var dir_from := 1                  # از کدام سمت آمد (۱=چپ، -۱=راست)
var dir := 1
var t := 0.0
var walk_t := 0.0

var frames: Array[Texture2D] = []
var sprite: Sprite2D
var world: Node = null
var _leave_speed := LEAVE_SPEED     # v0.3.8 §4 — سرعت جاریِ خروج (عادی/سریعِ شب)
# v0.3.7 §4 — جهت اسپرایت با scale.x منفی (مشابه آرش) — نه flip_h:
# flip_h حول مرکز بافت آینه می‌کند و چون لنگر = کف پا با offset ثابت است، فروشنده
# موقع چرخش/بازوبسته‌شدن فروشگاه «می‌پرد». آینه حول مبدأ (کف پا) با scale.x منفی
# پایه را ثابت نگه می‌دارد.
var face := 1                       # +۱ = رو به راست (هنر طبیعی)، −۱ = آینه

func _ready() -> void:
        sprite = Sprite2D.new()
        add_child(sprite)
        visible = false

## بارگذاری فریم‌های ظاهر موردنظر — فقط فایل‌های موجود کاربر (بدون فریم جدید)
func load_look(l: int) -> void:
        look = clampi(l, 0, TFTD.PED_LOOKS.size() - 1)
        var info: Dictionary = TFTD.PED_LOOKS[look]
        frames.clear()
        for i in range(int(info.frames)):
                var p: String = "%s/راه رفتن/sprite_%03d.png" % [info.dir, i + 1]
                var tex: Texture2D = load(p)
                if tex != null:
                        frames.append(tex)
        if frames.is_empty():
                push_error("[Peddler] هیچ فریمی برای ظاهر " + str(look) + " پیدا نشد")
                return
        # v0.3.0 — فریم ایستادن درست هر ظاهر (باریک‌ترین ردیف کف — بند ۱۲ دستور)
        var stand_i := int(info.get("stand", 1)) - 1
        _stand_frame = clampi(stand_i, 0, frames.size() - 1)
        sprite.texture = frames[_stand_frame]
        # v0.2.2 بخش ۷ — فروشنده بزرگ‌تر تا از فاصلهٔ معمول قابل‌تشخیص باشد؛
        # نسبت‌ها حفظ می‌شود (مقیاس یکسان افقی/عمودی — بدون کشیدگی/تاری).
        sprite.scale = Vector2(TFTD.PED_SCALE, TFTD.PED_SCALE)
        # لنگرگاه = مرکزِ پایینِ محتوای تصویر (مثل آرش: offset ۱۵٬-۲۸۸ برای کف پا)
        var rect := _used_rect_safe()
        var bx := float(rect.position.x + rect.size.x / 2)
        var by := float(rect.position.y + rect.size.y)
        sprite.offset = Vector2(320.0 - bx, 320.0 - by)
        _base_offset_y = sprite.offset.y

func look_name() -> String:
        return str(TFTD.PED_LOOKS[look].name)

func enter(look_index: int, from_side: int) -> void:
        load_look(look_index)
        active = true
        phase = "enter"
        dir_from = from_side
        dir = from_side
        # v0.3.0 — ورود از سرِ دنیای کشیده (خارج از قاب دوربین)
        position.x = -46.0 if dir_from > 0 else TFTD.WORLD_W + 46.0
        position.y = TFTD.GROUND_Y + 10.0
        t = 0.0
        walk_t = 0.0
        visible = true
        _apply_frame(0)

func talk() -> void:
        phase = "talk"
        talk_line.emit(0)

func open_shop() -> void:
        phase = "stay"
        shop_ready.emit()

## v0.3.8 §4 — fast=true: خروجِ سریعِ هم‌گام با تاریکی (شروع شب از world.start_night)
## سیگنال left فقط پس از خروجِ واقعی از صحنه صادر می‌شود (در tick، پس از reset) —
## نه در لحظهٔ شروع خروج؛ وگرنه گیرنده‌ها فروشنده را «رفته» فرض می‌کنند در حالی که
## هنوز روی صحنه راه می‌رود (باگ گزارش‌شدهٔ تست گیم‌پلی).
func leave(fast := false) -> void:
        if not active or phase == "leave":
                return
        phase = "leave"
        dir = -dir_from
        _leave_speed = LEAVE_SPEED_FAST if fast else LEAVE_SPEED

func reset() -> void:
        active = false
        phase = "idle"
        visible = false
        position.x = -46.0

## v0.3.7 §4 — اعمال جهت با scale.x منفی حول لنگر کف پا (بدون پرش پایه)
func _apply_face() -> void:
        sprite.scale = Vector2(TFTD.PED_SCALE * float(face), TFTD.PED_SCALE)

func tick(dt: float) -> void:
        if not active:
                return
        t += dt
        var target := TFTD.TOWER_X - STAND_OFF * float(dir_from)
        if phase == "enter":
                walk_t += dt
                position.x += WALK_SPEED * float(dir_from) * dt
                var done := position.x >= target if dir_from > 0 else position.x <= target
                if done:
                        position.x = target
                        talk()
        elif phase == "leave":
                walk_t += dt
                # v0.3.8 §4 — سرعت خروج قابل‌تنظیم (عادی ۱۵۰ / شب ۴۰۰ px/s)
                position.x += _leave_speed * float(dir) * dt
                if position.x < -70.0 or position.x > TFTD.WORLD_W + 70.0:
                        # خروجِ واقعی از صحنه — تنها جای صدور سیگنال left
                        reset()
                        left.emit()
        elif phase == "talk" or phase == "stay":
                # ایستادن با فریم درست + تابِ ملایم (bob = sin(t*1.8)*1.1 — خط ۱۲۴۱۳)
                if not frames.is_empty() and sprite.texture != frames[_stand_frame]:
                        sprite.texture = frames[_stand_frame]
                sprite.offset.y = _base_offset_y + sin(t * 1.8) * 1.1 / TFTD.PED_SCALE
        if (phase == "enter" or phase == "leave") and not frames.is_empty():
                sprite.texture = frames[int(walk_t * 8.0) % frames.size()]
        # v0.3.7 §4 — فلیپ درست با scale.x منفی (آینه حول کف پا — بدون پرش)
        face = 1 if dir >= 0 else -1
        _apply_face()
        queue_redraw()

var _base_offset_y := -288.0
var _stand_frame := 0                # فریم ایستادن طبیعی این ظاهر (v0.3.0)

func _used_rect_safe() -> Rect2i:
        if frames.is_empty():
                return Rect2i(0, 0, 640, 640)
        var img := frames[_stand_frame].get_image()
        if img == null:
                return Rect2i(0, 0, 640, 640)
        var rect := img.get_used_rect()
        if rect.size.x <= 0 or rect.size.y <= 0:
                return Rect2i(0, 0, 640, 640)
        return rect

func _apply_frame(_i: int) -> void:
        if not frames.is_empty():
                sprite.texture = frames[_stand_frame]
        var rect := _used_rect_safe()
        _base_offset_y = 320.0 - float(rect.position.y + rect.size.y)
        sprite.offset.y = _base_offset_y

func _draw() -> void:
        if not active:
                return
        # سایهٔ ایستادن روی زمین
        Gfx.ellipse_fill(self, 0, 1, 15, 4.5, Color(0, 0, 0, 0.35))
