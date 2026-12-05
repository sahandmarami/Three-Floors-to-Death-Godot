class_name IntroCine
extends Node2D
## کات‌سین سینمایی افتتاحیه — مهاجرتِ وفادارِ «اینترو ۴ صحنه‌ای» نسخهٔ HTML (v30+).
## بخش ۵ درخواست v0.2.3: معرفی داستان به شکل سینمایی مستقل — ترتیب صحنه‌ها،
##   دیالوگ‌ها (عیناً INTRO_DLGS مرجع)، کلید صدای هر خط، پیام‌های روی صفحه و
##   دکمهٔ ردکردن، همه مطابق مرجع. هیچ سکانس تازه‌ای ساخته نمی‌شود.
## صحنه‌ها (موسیقی‌متن بصری MG23 مرجع — بازترسیم برداری در گودو):
##   ۱) شهرِ سقوط‌کرده — غروب، دود، پارالاکس شهری، دو بازمانده در حالِ راه
##   ۲) پیدا کردنِ ساختمان — ماه، دو چراغ‌قوه، بنای سه‌طبقه، متنِ شناور
##   ۳) شروع حمله — کوچه، زامبی‌های دور، پالس خطر
##   ۴) پیام رادیویی + استحکام‌بخشی — چراغ کار، تخته، نردبان، تیره‌شدن آسمان
## دیالوگ از سیستم یکپارچهٔ زیرنویس پایین صفحه پخش می‌شود (مثل مرجع DLG.start).

signal finished

const SCENES := [
        {
                "dur": 12.0,
                "lines": [
                        {"who": "n", "v": "n30a", "text": "همه‌چیز با یک ویروس شروع شد؛ بی‌سروصدا از حاشیهٔ شهر رسید و کم‌کم همه‌چیز را تغییر داد."},
                        {"who": "n", "v": "n30b", "text": "چند هفته بیشتر طول نکشید. خیابان‌ها خالی شدند و صدای زندگی جای خودش را به سکوت داد."},
                ],
                "title": ["شهر سقوط کرد", "چهل روز از اولین ویروس — و غروب دارد تمام می‌شود"],
        },
        {
                "dur": 18.0,
                "lines": [
                        {"who": "a", "v": "s30a", "text": "عجیبه... یه زمانی این خیابون‌ها پر از آدم بود."},
                        {"who": "p", "v": "s30p", "text": "نمی‌دونم چند نفر زنده موندن؛ ولی تا وقتی این برج پابرجاست، هنوز یه شانس داریم."},
                        {"who": "a", "v": "s30b", "text": "طبقهٔ سوم جای خوبیه برای دیده‌بانی. از اون بالا می‌تونیم قبل از رسیدن زامبی‌ها ببینیمشون."},
                        {"who": "n", "v": "s30n", "text": "آن دو با هر وسیله‌ای که پیدا می‌کردند، برج را محکم‌تر کردند. می‌دانستند شب که برسد، دیگر فرصتی برای اشتباه ندارند."},
                ],
                "title": [],
        },
        {
                "dur": 12.0,
                "lines": [
                        {"who": "a", "v": "k30a", "text": "صبر کن... اون صدا رو شنیدی؟ دارن میان!"},
                        {"who": "p", "v": "k30p", "text": "آره، دیدمشون! آماده شو؛ این اولین شبه!"},
                ],
                "title": [],
        },
        {
                "dur": 18.0,
                "lines": [
                        {"who": "r", "v": "r30r", "text": "توجه، توجه! همهٔ بازماندگان به سمت پاسگاه شمالی حرکت کنند. آنجا آخرین نقطهٔ امن شناخته‌شده است. این پیام تکرار خواهد شد."},
                        {"who": "a", "v": "r30a", "text": "شنیدی؟ پس هنوز آدم‌های دیگه‌ای هم زنده‌ان!"},
                        {"who": "p", "v": "r30p", "text": "اول باید امشب رو زنده بمونیم. وقتی راه باز شد، دنبال پاسگاه می‌ریم."},
                        {"who": "n", "v": "r30n", "text": "سفر آن‌ها از همان شب آغاز شد؛ سی‌وشش شب مبارزه، برای رسیدن به جایی که شاید هنوز امیدی در آن باقی مانده باشد."},
                ],
                "title": ["پناهگاه آماده شد", "طبقه اول دفاع · طبقه دوم وسایل · طبقه سوم دیده‌بانی"],
        },
]

## پیام‌های روی صفحه هنگام گذر صحنه‌ها — عیناً مرجع (خط ۱۶۵۵۶)
const ANN_SCENE2 := ["برج پیدا شد", "دیده‌بانی از طبقهٔ سوم بالا"]
const ANN_SCENE3 := ["صداها نزدیک می‌شوند...", "آماده باش"]

var world: Node = null
var idx := 0
var t := 0.0
var dlg_started := false
var ended := false
var fade := 1.0                   # محوِ ورود هر صحنه (renderIntro مرجع)
var font_black: FontFile
var font_bold: FontFile
var _skip_layer: CanvasLayer
var _skip_btn: Button
var _seed := 91                   # بذر ثابت برای آوار/جزئیات (rd7 مرجع)

func _ready() -> void:
        z_index = 90                    # بالای موجودیت‌ها روی بومِ بازی — زیر HUD/زیرنویس
        font_black = load("res://assets/fonts/ttf/Vazirmatn-Black.ttf")
        font_bold = load("res://assets/fonts/ttf/Vazirmatn-Bold.ttf")
        _skip_layer = CanvasLayer.new()
        _skip_layer.name = "SkipLayer"
        _skip_layer.layer = 6          # بالای صحنهٔ اینترو، زیر فروشگاه
        add_child(_skip_layer)
        var root := Control.new()
        root.name = "IntroRoot"
        root.set_anchors_preset(Control.PRESET_FULL_RECT)
        _skip_layer.add_child(root)
        UiKit.apply_theme(root)
        # دکمهٔ ردکردن (skipCs مرجع) — بالا-چپ
        _skip_btn = UiKit.gold_button("رد کردن", 14, 10, 40)
        _skip_btn.name = "SkipBtn"
        _skip_btn.custom_minimum_size.x = 110
        _skip_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
        _skip_btn.offset_left = 14
        _skip_btn.offset_top = 12
        _skip_btn.pressed.connect(_skip)
        root.add_child(_skip_btn)
        set_process(true)

func _skip() -> void:
        if ended or world == null:
                return
        world.audio.click()
        _end()

func _end() -> void:
        if ended:
                return
        ended = true
        if world != null and world.subs != null:
                world.subs.hide_now()
        finished.emit()
        queue_free()

func _process(dt: float) -> void:
        if ended or world == null:
                return
        t += dt
        fade = maxf(0.0, fade - dt * 1.6)
        var S: Dictionary = SCENES[idx]
        # شروع گفت‌وگو کمی بعد از ورود صحنه (مرجع: t > 0.75)
        if not dlg_started and t > 0.75:
                dlg_started = true
                var lines: Array = S.lines
                var subs: SubtitleLayer = world.subs
                var first := true
                for ln in lines:
                        if first:
                                subs.say(str(ln.text), str(ln.who), str(ln.v), true)
                                first = false
                        else:
                                subs.enqueue(str(ln.text), str(ln.who), str(ln.v), true)
        # صحنهٔ بعد وقتی گفت‌وگو تمام شد و حداقل نفسِ صحنه رد شد (مرجع: t >= 2.2)
        var dlg_done: bool = not world.subs.visible_line()
        if dlg_started and dlg_done and t >= 2.2:
                idx += 1
                t = 0.0
                fade = 1.0
                dlg_started = false
                world.audio.play("csWhoosh")
                if idx >= SCENES.size():
                        _end()
                        return
                # پیام‌های روی صفحه — عیناً مرجع (INTRO.idx === 2 / 3)
                if idx == 2:
                        world.hud.announce(ANN_SCENE2[0], ANN_SCENE2[1])
                        world.announce_t = 3.0
                elif idx == 3:
                        world.hud.announce(ANN_SCENE3[0], ANN_SCENE3[1])
                        world.announce_t = 3.0
        queue_redraw()

func _draw() -> void:
        if ended:
                return
        match idx:
                0: _sc_city(t)
                1: _sc_find(t)
                2: _sc_street(t)
                3: _sc_fort(t)
        # محوِ ورود صحنه + غبارِ متحرک
        if fade > 0.0:
                draw_rect(Rect2(0, 0, TFTD.W, TFTD.H), Color(0.02, 0.03, 0.06, fade))
        _dust(t)
        # عنوانِ صحنه (MG23.title مرجع)
        var S: Dictionary = SCENES[idx]
        if not (S.title as Array).is_empty():
                _title_card(str(S.title[0]), str(S.title[1]), t)
        # متنِ شناورِ لحظهٔ پیدا شدن (صحنهٔ ۲ مرجع)
        if idx == 1:
                _float_text("سه طبقه. نیمه‌کاره. هنوز سرپا.", TFTD.W * 0.42, TFTD.GROUND_Y - 228,
                        clampf((t - 1.2) / 0.8, 0.0, 1.0) * (1.0 if t < 7.0 else clampf(1.0 - (t - 7.0) / 0.8, 0.0, 1.0)))

# ================= ابزارهای ترسیم =================
func _rr(rect: Rect2, rad: float, col: Color) -> void:
        Gfx.rr_fill(self, rect.position.x, rect.position.y, rect.size.x, rect.size.y, rad, col)

func _circle(p: Vector2, r: float, col: Color) -> void:
        draw_circle(p, r, col)

## لایهٔ شهری پارالاکس با پنجره‌های روشن (MG23.cityLayer مرجع)
func _city_layer(base_y: float, h_min: float, h_max: float, col: Color, off: float, lit: int, _warm: bool) -> void:
        var x := fmod(off, 260.0) - 260.0
        var i := 0
        while x < TFTD.W + 40.0:
                var bw := 42.0 + _det(i * 3 + 1) * 46.0
                var bh := h_min + _det(i * 7 + 2) * (h_max - h_min)
                var bx := x
                _rr(Rect2(bx, base_y - bh, bw, bh + 24.0), 2.0, col)
                if i % 3 == lit % 3 or lit < 0:
                        for wy in range(2):
                                for wx in range(2):
                                        var a := 0.5 + 0.3 * _det(i * 5 + wy * 2 + wx)
                                        if a > 0.55:
                                                _rr(Rect2(bx + 8.0 + wx * (bw / 2.4), base_y - bh + 8.0 + wy * 14.0, 5.0, 7.0),
                                                        1.0, Color(1.0, 0.76, 0.42, 0.62))
                x += bw + 8.0 + _det(i * 11 + 3) * 16.0
                i += 1

## شبه‌تصادفی قطعی (پاسخ rd7 مرجع)
func _det(n: int) -> float:
        var s := int(abs(n) * 2654435761.0) % 2147483647
        return float(s % 1000) / 1000.0

## دو بازمانده در حالِ راه/ایستاده — سیم‌سایه با چرخهٔ راه‌رفتن (MG23.walk2)
func _walk2(x: float, y: float, s: float, ph: float, moving: bool) -> void:
        var dark := Color(0.08, 0.09, 0.16, 0.94)
        for who in range(2):
                var side_x := -12.0 if who == 0 else 12.0
                var lift_y := 2.0 if who == 0 else 0.0
                var px := x + side_x * s
                var py := y - lift_y * s
                var leg := 0.0
                if moving:
                        leg = sin(ph + float(who) * 1.7) * 5.0 * s
                var body_h := 30.0 * s
                # پاها
                draw_line(Vector2(px, py - body_h * 0.45), Vector2(px - leg * 0.5, py), dark, 3.4 * s, true)
                draw_line(Vector2(px, py - body_h * 0.45), Vector2(px + leg * 0.5, py), dark, 3.4 * s, true)
                # بدن
                draw_line(Vector2(px, py - body_h * 0.4), Vector2(px, py - body_h), dark, 5.4 * s, true)
                # سر — آرشان (who=1) کلاه‌قرمز مثل مرجع
                _circle(Vector2(px, py - body_h - 4.5 * s), 4.6 * s, dark)
                if who == 1:
                        draw_arc(Vector2(px, py - body_h - 4.5 * s), 4.6 * s, PI, TAU, 10,
                                Color(0.78, 0.25, 0.2, 0.9), 2.2 * s, true)
                # کولهٔ آرش
                if who == 0:
                        draw_rect(Rect2(px - 6.5 * s, py - body_h * 0.95, 5.0 * s, 9.0 * s),
                                Color(0.42, 0.30, 0.17, 0.92))

## زامبی‌های سایه‌وارِ دور (MG23.bgZombies23)
func _bg_zombies(t: float, x: float, y: float, n: int, spread: float, k: float, sc: float) -> void:
        var dark := Color(0.10, 0.11, 0.19, 0.55)
        for i in range(n):
                var ox := sin(t * 0.7 + float(i) * 1.3) * spread * 0.4
                var px := x + ox + float(i - n / 2) * 12.0 * sc
                var py := y + sin(t * 1.1 + float(i)) * 2.0 + k * 4.0
                var s := sc * (0.8 + 0.2 * _det(i + 4))
                draw_line(Vector2(px, py - 14.0 * s), Vector2(px, py), dark, 4.0 * s, true)
                draw_line(Vector2(px, py - 10.0 * s), Vector2(px - 2.0 * s + sin(t * 3.0 + float(i)) * 2.0 * s, py), dark, 2.0 * s, true)
                draw_line(Vector2(px, py - 10.0 * s), Vector2(px + 2.0 * s - sin(t * 3.0 + float(i)) * 2.0 * s, py), dark, 2.0 * s, true)
                _circle(Vector2(px, py - 16.0 * s), 2.6 * s, dark)

## ستون دود با شعلهٔ دور (MG23.smoke27)
func _smoke27(x: float, y: float, t: float, sc: float) -> void:
        for i in range(7):
                var p := fmod(t * 0.35 + float(i) / 7.0, 1.0)
                var py := y - p * 90.0 * sc
                var px := x + sin(p * 6.0 + float(i)) * 8.0 * sc
                var r := (5.0 + p * 16.0) * sc
                draw_circle(Vector2(px, py), r, Color(0.16, 0.15, 0.18, 0.30 * (1.0 - p)))
        var fl := 0.7 + 0.3 * sin(t * 9.0 + x)
        _circle(Vector2(x, y + 2.0), 6.0 * sc, Color(1.0, 0.55, 0.2, 0.5 * fl))
        _circle(Vector2(x, y), 3.2 * sc, Color(1.0, 0.8, 0.4, 0.75 * fl))

## کلاغ‌های دور (MG23.crows)
func _crows(t: float, y: float) -> void:
        for i in range(5):
                var px := fmod(float(i) * 210.0 + t * 24.0, TFTD.W + 80.0) - 40.0
                var py := y + sin(t * 1.3 + float(i) * 2.1) * 8.0 - float(i) * 6.0
                var w := 4.5 + sin(t * 7.0 + float(i) * 2.0) * 2.2
                draw_line(Vector2(px - w, py), Vector2(px, py - 2.0), Color(0.08, 0.09, 0.14, 0.75), 1.4, true)
                draw_line(Vector2(px, py - 2.0), Vector2(px + w, py), Color(0.08, 0.09, 0.14, 0.75), 1.4, true)

## نوارهای مه (MG23.fogBands)
func _fog_bands(t: float, y: float, n: int, amp: float, a: float, rgb := Vector3(140, 160, 215)) -> void:
        for i in range(n):
                var yy := y + float(i) * 9.0
                var off := sin(t * 0.4 + float(i) * 1.7) * amp * 8.0
                draw_rect(Rect2(-30.0 + off, yy, TFTD.W + 60.0, 7.0),
                        Color(rgb.x / 255.0, rgb.y / 255.0, rgb.z / 255.0, a * (1.0 - float(i) / float(n + 1))))

## بنای سه‌طبقه — found/fort (MG23.building23)
func _building23(x: float, y: float, s: float, t: float, mode: String, lit_boost := 1.0) -> void:
        var body := Color(0.11, 0.13, 0.23, 0.97)
        var edge := Color(0.19, 0.22, 0.36, 0.95)
        for fl in range(3):
                var w := (70.0 - float(fl) * 10.0) * s
                var fh := 44.0 * s
                var fy := y - float(fl + 1) * fh + (2.0 * s if fl == 2 else 0.0)
                _rr(Rect2(x - w, fy, w * 2.0, fh), 2.0, body)
                draw_rect(Rect2(x - w, fy, w * 2.0, 2.4 * s), edge)
                # پنجره‌ها — در حالت fort روشن‌تر (طبقهٔ اولِ دفاع)
                var glow := 0.5 + 0.16 * sin(t * 2.0 + float(fl) * 1.4)
                if mode == "fort":
                        glow = 0.78 + 0.12 * sin(t * 2.0 + float(fl))
                for wx in range(2):
                        var px := x + (-w * 0.45 if wx == 0 else w * 0.45)
                        _rr(Rect2(px - 6.0 * s, fy + 10.0 * s, 12.0 * s, 16.0 * s), 4.0 * s,
                                Color(1.0, 0.85, 0.52, clampf(glow * lit_boost, 0.0, 1.0)))
        # تیرک آنتن خودساخت روی بام
        draw_line(Vector2(x, y - 3.0 * 44.0 * s), Vector2(x, y - 3.0 * 44.0 * s - 30.0 * s),
                Color(0.3, 0.33, 0.45, 0.9), 2.2 * s, true)

## غبارِ معلق
func _dust(t: float) -> void:
        for i in range(12):
                var dx := fmod(float(i) * 137.0 + t * 9.0, TFTD.W)
                var dy := 210.0 + fmod(float(i) * 53.0, 240.0) + sin(t + float(i)) * 6.0
                draw_rect(Rect2(dx, dy, 2.2, 2.2), Color(1.0, 0.9, 0.75, 0.13))

## کارت عنوان (MG23.title)
func _title_card(main: String, sub: String, t: float) -> void:
        var a := clampf(sin(minf(t / 1.1, 1.0) * PI * 0.5) * (1.0 if t < 4.0 else clampf(1.0 - (t - 4.0) / 0.8, 0.0, 1.0)), 0.0, 1.0)
        if a <= 0.01:
                return
        var y := TFTD.H * 0.16
        draw_rect(Rect2(0, y - 40.0, TFTD.W, 92.0), Color(3.0 / 255.0, 5.0 / 255.0, 12.0 / 255.0, 0.62 * a))
        draw_string(font_black, Vector2(TFTD.W / 2.0, y + 2.0), main, HORIZONTAL_ALIGNMENT_CENTER, -1, 34,
                Color(1.0, 0.914, 0.69, a))
        if sub != "":
                draw_string(font_bold, Vector2(TFTD.W / 2.0, y + 34.0), sub, HORIZONTAL_ALIGNMENT_CENTER, -1, 16,
                        Color(0.81, 0.85, 0.95, a))

## متن شناور لحظهٔ پیدا شدن
func _float_text(txt: String, x: float, y: float, a: float) -> void:
        if a <= 0.01:
                return
        draw_string(font_black, Vector2(x, y + 8.0), txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 26,
                Color(1.0, 0.937, 0.753, a))

# ================= صحنه ۱: شهر سقوط‌کرده (introScCityMG) =================
func _sc_city(t: float) -> void:
        # آسمانِ غروبِ دیرهنگام
        _vgrad(Rect2(0, 0, TFTD.W, TFTD.GROUND_Y + 2.0),
                [Color("#1a2044"), Color("#4a2a4e"), Color("#8a3a42"), Color("#c65a34")], [0.0, 0.45, 0.75, 1.0])
        # خورشیدِ در حالِ غروب
        var sx := TFTD.W * 0.62 - t * 3.5
        _glow_circle(Vector2(sx, TFTD.GROUND_Y - 66.0), 170.0,
                Color(1.0, 0.59, 0.31, 0.30), Color(1.0, 0.35, 0.2, 0.0))
        _circle(Vector2(sx, TFTD.GROUND_Y - 66.0), 36.0, Color(1.0, 0.686, 0.41, 0.95))
        _circle(Vector2(sx - 8.0, TFTD.GROUND_Y - 74.0), 14.0, Color(1.0, 0.863, 0.667, 0.9))
        _stars(t, 22, 150, 0.18)
        _crows(t, 92)
        # آتش‌های دوردست
        _smoke27(TFTD.W * 0.14, TFTD.GROUND_Y - 74.0, t, 1.0)
        _smoke27(TFTD.W * 0.34, TFTD.GROUND_Y - 92.0, t * 1.15 + 2.0, 0.8)
        _smoke27(TFTD.W * 0.85, TFTD.GROUND_Y - 66.0, t * 0.9 + 4.0, 0.9)
        # سه لایهٔ شهری پارالاکس
        _city_layer(TFTD.GROUND_Y + 2.0, 60.0, 150.0, Color("#2e3a63"), -t * 26.0, 42, true)
        _city_layer(TFTD.GROUND_Y + 2.0, 34.0, 92.0, Color("#222b4e"), -t * 48.0, 77, true)
        _city_layer(TFTD.GROUND_Y + 2.0, 16.0, 48.0, Color("#161c38"), -t * 78.0, 13, false)
        # خیابان با بازتابِ گرم
        _vgrad(Rect2(0, TFTD.GROUND_Y, TFTD.W, TFTD.H - TFTD.GROUND_Y),
                [Color("#3a2836"), Color("#1c1424")], [0.0, 1.0])
        # خطوط کتانیِ لغزنده
        for i in range(8):
                var lx := fmod(float(i) * 150.0 - t * 52.0, TFTD.W + 200.0) + 50.0
                draw_line(Vector2(lx, TFTD.GROUND_Y + 14.0), Vector2(lx + 26.0, TFTD.GROUND_Y + 14.0),
                        Color(0.94, 0.8, 0.55, 0.16), 4.0, true)
        # تیرهای چراغ خیابان — همه روشن
        for i in range(4):
                var lx := fmod(float(i) * 340.0 - t * 52.0, TFTD.W + 400.0) + 100.0
                var pole := Color("#1a2038")
                draw_line(Vector2(lx, TFTD.GROUND_Y + 10.0), Vector2(lx, TFTD.GROUND_Y - 108.0), pole, 5.0, true)
                draw_line(Vector2(lx, TFTD.GROUND_Y - 108.0), Vector2(lx + 44.0, TFTD.GROUND_Y - 108.0), pole, 5.0, true)
                var fl := 0.75 + 0.25 * sin(t * 7.0 + float(i))
                _glow_circle(Vector2(lx + 44.0, TFTD.GROUND_Y - 104.0), 62.0,
                        Color(1.0, 0.816, 0.51, 0.44 * fl), Color(1.0, 0.78, 0.47, 0.0))
                _circle(Vector2(lx + 44.0, TFTD.GROUND_Y - 105.0), 4.0, Color(1.0, 0.92, 0.745, 0.85 * fl))
        # ماشینِ متروکهٔ لغزنده
        var carx := fmod(-t * 30.0 + 400.0, TFTD.W + 400.0) - 200.0
        _rr(Rect2(carx - 42.0, TFTD.GROUND_Y - 14.0, 84.0, 15.0), 5.0, Color("#1a2038"))
        _rr(Rect2(carx - 26.0, TFTD.GROUND_Y - 24.0, 48.0, 13.0), 4.0, Color("#1a2038"))
        _circle(Vector2(carx - 26.0, TFTD.GROUND_Y + 2.0), 7.0, Color("#0a0c18"))
        _circle(Vector2(carx + 26.0, TFTD.GROUND_Y + 2.0), 7.0, Color("#0a0c18"))
        # زامبی‌های سایه‌وارِ دور
        _bg_zombies(t, TFTD.W * 0.18, TFTD.GROUND_Y - 8.0, 3, 58.0, 0.22, 1.1)
        _bg_zombies(t + 3.0, TFTD.W * 0.82, TFTD.GROUND_Y - 12.0, 3, 50.0, 0.16, 1.35)
        # دو بازمانده در حالِ راه — مرکزِ قاب ثابت، جهان می‌لغزد
        _walk2(TFTD.W * 0.46, TFTD.GROUND_Y + 30.0, 3.3, t * 5.4, true)

# ================= صحنه ۲: پیدا کردنِ ساختمان (introScFindMG) =================
func _sc_find(t: float) -> void:
        _vgrad(Rect2(0, 0, TFTD.W, TFTD.GROUND_Y + 2.0),
                [Color("#0e1430"), Color("#1a2138"), Color("#2c2440")], [0.0, 0.7, 1.0])
        var mx := TFTD.W * 0.74
        var my := 100.0
        _glow_circle(Vector2(mx, my), 210.0, Color(0.894, 0.91, 1.0, 0.35), Color(0.82, 0.85, 1.0, 0.0))
        _circle(Vector2(mx, my), 44.0, Color("#eaeefc"))
        _circle(Vector2(mx - 14.0, my - 10.0), 8.0, Color(0.686, 0.725, 0.882, 0.5))
        _circle(Vector2(mx + 16.0, my + 12.0), 6.0, Color(0.686, 0.725, 0.882, 0.5))
        _circle(Vector2(mx + 6.0, my - 18.0), 5.0, Color(0.686, 0.725, 0.882, 0.5))
        _stars(t, 26, 170, 0.16)
        _city_layer(TFTD.GROUND_Y + 2.0, 40.0, 100.0, Color("#1c2547"), -t * 4.0, 91, true)
        _city_layer(TFTD.GROUND_Y + 2.0, 20.0, 55.0, Color("#131a34"), -t * 8.0, 33, false)
        _vgrad(Rect2(0, TFTD.GROUND_Y, TFTD.W, TFTD.H - TFTD.GROUND_Y),
                [Color("#1e2136"), Color("#131526")], [0.0, 1.0])
        # آوار آجر + میل‌گرد + تکه‌چوب (بازترسیم rd7)
        _seed = 91
        for i in range(14):
                var bx := 60.0 + _rd() * (TFTD.W - 120.0)
                var by := TFTD.GROUND_Y + 12.0 + _rd() * (TFTD.H - TFTD.GROUND_Y - 24.0)
                var bs := 3.0 + _rd() * 4.5
                draw_set_transform(Vector2(bx, by), _rd() * 2.4)
                var brick := Color(0.478, 0.259, 0.188, 0.75) if i % 3 == 0 else Color(0.251, 0.275, 0.376, 0.7)
                draw_rect(Rect2(-bs, -bs * 0.42, bs * 2.0, bs * 0.84), brick)
                draw_rect(Rect2(-bs, -bs * 0.42, bs * 2.0, bs * 0.28), Color(1, 1, 1, 0.09))
                draw_set_transform_matrix(Transform2D())
        draw_line(Vector2(TFTD.W * 0.16, TFTD.GROUND_Y + 30.0), Vector2(TFTD.W * 0.25, TFTD.GROUND_Y + 32.0),
                Color(0.282, 0.314, 0.431, 0.85), 2.6, true)
        draw_line(Vector2(TFTD.W * 0.78, TFTD.GROUND_Y + 40.0), Vector2(TFTD.W * 0.87, TFTD.GROUND_Y + 42.0),
                Color(0.282, 0.314, 0.431, 0.85), 2.6, true)
        # زومِ آرام به بنا
        var zk := 1.0 + clampf(t / 9.0, 0.0, 1.0) * 0.16
        draw_set_transform(Vector2(TFTD.W * 0.42, TFTD.GROUND_Y + 6.0), 0.0, Vector2(zk, zk))
        # دو چراغ‌قوه به سمت بنا
        for pair in [[TFTD.W * 0.24 + 6.0, TFTD.GROUND_Y - 24.0, TFTD.W * 0.42 - 60.0, TFTD.GROUND_Y - 150.0],
                        [TFTD.W * 0.24 - 20.0, TFTD.GROUND_Y - 18.0, TFTD.W * 0.42 - 10.0, TFTD.GROUND_Y - 190.0]]:
                var bx2: float = pair[0]
                var by2: float = pair[1]
                var tx2: float = pair[2]
                var ty2: float = pair[3]
                draw_colored_polygon(PackedVector2Array([
                        Vector2(bx2 - 5.0, by2), Vector2(bx2 + 5.0, by2),
                        Vector2(tx2 + 52.0, ty2 + 26.0), Vector2(tx2 - 52.0, ty2 - 26.0)]),
                        Color(1.0, 0.92, 0.71, 0.20))
                _circle(Vector2(bx2, by2), 3.0, Color(1.0, 0.957, 0.784, 0.95))
        # بنای سه‌طبقه + دو بازماندهٔ نگاه‌کننده
        _building23(TFTD.W * 0.42, TFTD.GROUND_Y + 6.0, 1.0, t, "found", 1.25)
        _walk2(TFTD.W * 0.24, TFTD.GROUND_Y + 24.0, 1.5, t * 0.4, false)
        draw_set_transform_matrix(Transform2D())
        _fog_bands(t, TFTD.GROUND_Y - 30.0, 6, 7.0, 0.085)

# ================= صحنه ۳: شروع حمله (introScStreetMG) =================
func _sc_street(t: float) -> void:
        var k := clampf(t / 8.0, 0.0, 1.0)
        _vgrad(Rect2(0, 0, TFTD.W, TFTD.GROUND_Y + 2.0), [Color("#101833"), Color("#232a4e")], [0.0, 1.0])
        var mx2 := TFTD.W * 0.3
        var my2 := 96.0
        _glow_circle(Vector2(mx2, my2), 190.0, Color(0.882, 0.91, 1.0, 0.5), Color(0.82, 0.86, 1.0, 0.0))
        _circle(Vector2(mx2, my2), 40.0, Color("#e8ecff"))
        _circle(Vector2(mx2 - 12.0, my2 - 8.0), 7.0, Color(0.706, 0.745, 0.882, 0.5))
        _circle(Vector2(mx2 + 14.0, my2 + 10.0), 5.0, Color(0.706, 0.745, 0.882, 0.5))
        _circle(Vector2(mx2 + 4.0, my2 - 16.0), 4.0, Color(0.706, 0.745, 0.882, 0.5))
        _stars(t, 30, 170, 0.16)
        # دو ساختمانِ بلندِ دو طرفِ کوچه — پرسپکتیو
        _alley_side(false)
        _alley_side(true)
        # ته کوچه — نورِ سردِ انتهای مسیر
        draw_rect(Rect2(TFTD.W * 0.5 - 110.0, TFTD.GROUND_Y - 230.0, 220.0, 232.0),
                Color(0.51, 0.61, 0.9, 0.13))
        _vgrad(Rect2(0, TFTD.GROUND_Y, TFTD.W, TFTD.H - TFTD.GROUND_Y),
                [Color("#1e2440"), Color("#12162a")], [0.0, 1.0])
        # سطل و گاری واژگون
        _rr(Rect2(TFTD.W * 0.16, TFTD.GROUND_Y - 22.0, 30.0, 22.0), 4.0, Color("#1a2038"))
        draw_arc(Vector2(TFTD.W * 0.78, TFTD.GROUND_Y - 5.0), 26.0, PI, TAU, 16, Color("#1a2038"), 12.0, true)
        # لکه‌آبِ بازتابنده
        for i in range(3):
                var pxx := TFTD.W * (0.2 + float(i) * 0.28) + sin(float(i) * 2.4) * 40.0
                var pyy := TFTD.GROUND_Y + 14.0 + float(i % 2) * 16.0
                var pw := 34.0 + float(i % 3) * 22.0
                draw_set_transform(Vector2(pxx, pyy))
                Gfx.ellipse_fill(self, 0, 0, pw, 5.0 + float(i % 2) * 2.6,
                        Color(0.745, 0.804, 0.96, 0.16 - float(i) * 0.04))
                draw_set_transform_matrix(Transform2D())
        _fog_bands(t, TFTD.GROUND_Y - 36.0, 5, 9.0, 0.09)
        # زامبی‌های در حالِ نزدیک‌شدن از تهِ کوچه
        _bg_zombies(t, TFTD.W * 0.5 + 190.0, TFTD.GROUND_Y - 34.0, 4, 44.0, k, 1.5)
        _bg_zombies(t + 1.7, TFTD.W * 0.5 - 210.0, TFTD.GROUND_Y - 26.0, 3, 40.0, k * 0.8, 1.2)
        # دو بازماندهٔ ایستاده
        _walk2(TFTD.W * 0.38, TFTD.GROUND_Y + 26.0, 2.05, t * 0.6, false)
        # پالسِ قرمزِ خطر در لبه‌ها
        var pr := 0.08 + 0.08 * sin(t * 3.2)
        draw_rect(Rect2(0, 0, 130.0, TFTD.H), Color(0.667, 0.157, 0.157, pr * 0.5))
        draw_rect(Rect2(TFTD.W - 130.0, 0, 130.0, TFTD.H), Color(0.667, 0.157, 0.157, pr * 0.5))

func _alley_side(right: bool) -> void:
        var deep := right
        var col := Color("#1b2344") if deep else Color("#232b54")
        var ix := TFTD.W * 0.5 + (60.0 if deep else -60.0)
        var pts := PackedVector2Array()
        if right:
                pts.append_array([Vector2(TFTD.W, 0), Vector2(TFTD.W, TFTD.GROUND_Y + 2.0), Vector2(ix, TFTD.GROUND_Y + 2.0), Vector2(ix, TFTD.GROUND_Y - 210.0)])
        else:
                pts.append_array([Vector2(0, 0), Vector2(0, TFTD.GROUND_Y + 2.0), Vector2(ix, TFTD.GROUND_Y + 2.0), Vector2(ix, TFTD.GROUND_Y - 210.0)])
        draw_colored_polygon(pts, col)
        draw_polyline(pts, Color(0.784, 0.843, 1.0, 0.30), 2.2, true)
        # پنجره‌های کوچه
        for j in range(7):
                var f := float(j) / 7.0
                var wx := (TFTD.W - f * (TFTD.W - ix) - 30.0 * (1.0 - f)) if right else (f * ix + 22.0 * (1.0 - f))
                var wy := 60.0 + float(j) * 26.0
                var wsc := 1.0 - f * 0.55
                draw_rect(Rect2(wx, wy, 16.0 * wsc, 22.0 * wsc), Color(1.0, 0.765, 0.47, 0.16))

# ================= صحنه ۴: پیام رادیویی + استحکام‌بخشی (introScFortMG) =================
func _sc_fort(t: float) -> void:
        var k := clampf(t / 9.0, 0.0, 1.0)
        var c_a := Color("#232b58").lerp(Color("#141b38"), k)
        var c_b := Color("#7a3a44").lerp(Color("#1e2742"), k)
        var c_c := Color("#c25a34").lerp(Color("#2c3050"), k)
        _vgrad(Rect2(0, 0, TFTD.W, TFTD.GROUND_Y + 2.0), [c_a, c_b, c_c], [0.0, 0.6, 1.0])
        _stars(t, 30, 190, k * 0.2)
        _city_layer(TFTD.GROUND_Y + 2.0, 36.0, 92.0, Color("#1e2749"), -t * 3.0, 55, k < 0.7)
        _city_layer(TFTD.GROUND_Y + 2.0, 18.0, 50.0, Color("#141a34"), -t * 6.0, 21, false)
        _vgrad(Rect2(0, TFTD.GROUND_Y, TFTD.W, TFTD.H - TFTD.GROUND_Y),
                [Color("#3c2a34").lerp(Color("#1e2136"), k), Color("#241824").lerp(Color("#141729"), k)], [0.0, 1.0])
        # تخته‌های خوابیده
        _plank(TFTD.W * 0.24, TFTD.GROUND_Y + 30.0, 0.12, 64.0)
        _plank(TFTD.W * 0.3, TFTD.GROUND_Y + 38.0, -0.06, 48.0)
        _plank(TFTD.W * 0.68, TFTD.GROUND_Y + 34.0, 0.05, 56.0)
        _plank(TFTD.W * 0.74, TFTD.GROUND_Y + 44.0, -0.14, 42.0)
        # جعبه‌ابزار قرمز + دستهٔ چکش
        _rr(Rect2(TFTD.W * 0.41, TFTD.GROUND_Y + 20.0, 34.0, 15.0), 3.0, Color("#8f2f24"))
        draw_rect(Rect2(TFTD.W * 0.41, TFTD.GROUND_Y + 20.0, 34.0, 2.6), Color(1, 1, 1, 0.16))
        draw_line(Vector2(TFTD.W * 0.41 + 6.0, TFTD.GROUND_Y + 27.0), Vector2(TFTD.W * 0.41 + 12.0, TFTD.GROUND_Y + 27.0), Color("#e8b54a"), 1.8, true)
        draw_line(Vector2(TFTD.W * 0.41 + 22.0, TFTD.GROUND_Y + 27.0), Vector2(TFTD.W * 0.41 + 28.0, TFTD.GROUND_Y + 27.0), Color("#e8b54a"), 1.8, true)
        draw_arc(Vector2(TFTD.W * 0.41 + 17.0, TFTD.GROUND_Y + 20.0), 7.0, PI, TAU, 10, Color("#5f1e16"), 2.6, true)
        # ارابه‌کوهی با نوار هشدار
        var shx := TFTD.W * 0.58
        var shy := TFTD.GROUND_Y + 30.0
        var wood := Color(0.431, 0.337, 0.22, 0.95)
        draw_line(Vector2(shx - 16.0, shy), Vector2(shx - 6.0, shy - 16.0), wood, 3.4, true)
        draw_line(Vector2(shx + 4.0, shy - 16.0), Vector2(shx + 14.0, shy), wood, 3.4, true)
        draw_line(Vector2(shx - 6.0, shy - 16.0), Vector2(shx + 4.0, shy - 16.0), wood, 3.4, true)
        draw_rect(Rect2(shx - 9.0, shy - 19.0, 20.0, 5.0), Color(0.839, 0.698, 0.25, 0.85))
        draw_rect(Rect2(shx - 5.0, shy - 19.0, 4.0, 5.0), Color(0.094, 0.086, 0.07, 0.85))
        draw_rect(Rect2(shx + 3.0, shy - 19.0, 4.0, 5.0), Color(0.094, 0.086, 0.07, 0.85))
        # چراغ کارِ کنار نردبان — نورِ گرمِ صحنهٔ کار
        var lx0 := TFTD.W * 0.5 - 108.0
        var pole2 := Color("#3a3040")
        draw_line(Vector2(lx0, TFTD.GROUND_Y + 4.0), Vector2(lx0, TFTD.GROUND_Y - 44.0), pole2, 4.0, true)
        draw_line(Vector2(lx0, TFTD.GROUND_Y - 44.0), Vector2(lx0 + 16.0, TFTD.GROUND_Y - 40.0), pole2, 4.0, true)
        var lampFlick := 0.9 + 0.1 * sin(t * 11.0)
        _glow_circle(Vector2(lx0 + 18.0, TFTD.GROUND_Y - 44.0), 120.0,
                Color(1.0, 0.839, 0.549, 0.35 * lampFlick), Color(1.0, 0.745, 0.43, 0.0))
        draw_colored_polygon(PackedVector2Array([
                Vector2(lx0 + 8.0, TFTD.GROUND_Y - 40.0), Vector2(lx0 + 28.0, TFTD.GROUND_Y - 40.0),
                Vector2(lx0 + 24.0, TFTD.GROUND_Y - 52.0), Vector2(lx0 + 12.0, TFTD.GROUND_Y - 52.0)]),
                Color(1.0, 0.941, 0.784, 0.95 * lampFlick))
        # حوضهٔ نور روی زمین
        draw_set_transform(Vector2(lx0 + 18.0, TFTD.GROUND_Y + 8.0))
        Gfx.ellipse_fill(self, 0, 0, 90.0, 26.0, Color(1.0, 0.784, 0.47, 0.16))
        draw_set_transform_matrix(Transform2D())
        # بنای استحکام‌یافته + نردبان + آرشانِ چکش‌به‌دست
        _building23(TFTD.W * 0.5, TFTD.GROUND_Y + 6.0, 1.06, t, "fort", 1.35)
        var hx := TFTD.W * 0.5 + 88.0
        var ladder := Color("#4a3c24")
        draw_line(Vector2(hx, TFTD.GROUND_Y + 4.0), Vector2(hx - 14.0, TFTD.GROUND_Y - 92.0), ladder, 3.0, true)
        draw_line(Vector2(hx + 22.0, TFTD.GROUND_Y + 4.0), Vector2(hx + 8.0, TFTD.GROUND_Y - 92.0), ladder, 3.0, true)
        for i in range(5):
                var yy := TFTD.GROUND_Y - float(i) * 18.0 - 8.0
                draw_line(Vector2(hx - 2.0 - float(i) * 1.1, yy), Vector2(hx + 20.0 - float(i) * 1.1, yy + 3.0), ladder, 3.0, true)
        _walk2(hx - 42.0, TFTD.GROUND_Y + 18.0, 1.35, t * 0.3, false)
        # آرشان روی نردبان — چکش بالا/پایین
        var hammer := absf(sin(t * 4.2))
        var fig := Color(0.08, 0.09, 0.16, 0.94)
        var ax := hx + 4.0
        var ay := TFTD.GROUND_Y - 76.0
        draw_line(Vector2(ax, ay - 20.0), Vector2(ax, ay - 6.0), fig, 4.6, true)
        _circle(Vector2(ax, ay - 23.0), 4.2, fig)
        draw_arc(Vector2(ax, ay - 23.0), 4.2, PI, TAU, 10, Color(0.78, 0.25, 0.2, 0.9), 2.0, true)
        draw_line(Vector2(ax, ay - 16.0), Vector2(ax + 9.0 + hammer * 3.0, ay - 22.0 + hammer * 2.0), fig, 2.6, true)

func _plank(px: float, py: float, ang: float, len: float) -> void:
        draw_set_transform(Vector2(px, py), ang)
        _rr(Rect2(-len / 2.0, -3.4, len, 6.8), 1.6, Color(0.478, 0.361, 0.212, 0.92))
        draw_rect(Rect2(-len / 2.0, -3.4, len, 1.8), Color(1, 1, 1, 0.14))
        draw_set_transform_matrix(Transform2D())

## ستاره‌های چشمک‌زن
func _stars(t: float, n: int, h_max: float, a0: float) -> void:
        for i in range(n):
                var stx := fmod(float(i) * 157.1, TFTD.W)
                var sty := fmod(float(i) * 83.3, h_max)
                var a := a0 + 0.14 * absf(sin(t * 1.6 + float(i)))
                draw_rect(Rect2(stx, sty, 1.6, 1.6), Color(0.863, 0.894, 1.0, a))

## هالهٔ دایره‌ای (radial gradient ساده با حلقه‌ها — بیرون شفاف، داخل پررنگ)
func _glow_circle(p: Vector2, r: float, c_in: Color, _c_out: Color) -> void:
        var steps := 7
        for i in range(steps):
                var k := 1.0 - float(i) / float(steps)      # ۱=بیرون، ۰=داخل
                var col := c_in
                col.a = c_in.a * (1.0 - k)
                draw_circle(p, r * (0.15 + 0.85 * k), col)
        _circle(p, r * 0.16, Color(c_in.r, c_in.g, c_in.b, clampf(c_in.a * 1.35, 0.0, 1.0)))

## گرادیان عمودی با ایست‌های دلخواه
func _vgrad(rect: Rect2, cols: Array, offs: Array) -> void:
        var steps := 24
        for i in range(steps):
                var k0 := float(i) / float(steps)
                var k1 := float(i + 1) / float(steps)
                var c0 := _sample_grad(cols, offs, k0)
                var c1 := _sample_grad(cols, offs, k1)
                var y0 := rect.position.y + rect.size.y * k0
                var y1 := rect.position.y + rect.size.y * k1
                draw_rect(Rect2(rect.position.x, y0, rect.size.x, y1 - y0 + 1.0), c0.lerp(c1, 0.5))

func _sample_grad(cols: Array, offs: Array, k: float) -> Color:
        if k <= float(offs[0]):
                return cols[0]
        for i in range(1, offs.size()):
                if k <= float(offs[i]):
                        var t := (k - float(offs[i - 1])) / maxf(0.0001, float(offs[i]) - float(offs[i - 1]))
                        return (cols[i - 1] as Color).lerp(cols[i], t)
        return cols[cols.size() - 1]

var _rd_state := 91
func _rd() -> float:
        _rd_state = int((_rd_state * 1103515245 + 12345) % 2147483647)
        if _rd_state < 0:
                _rd_state = -_rd_state
        return float(_rd_state % 100000) / 100000.0
