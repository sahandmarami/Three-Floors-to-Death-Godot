class_name MenuBackdrop
extends Node2D
## پس‌زمینهٔ هنری متحرک منوی اصلی — بخش ۹ درخواست v0.2.۲.
## به‌جای صحنهٔ گیم‌پلی/اسکرین‌شات: صحنهٔ مستقل «شهرِ سقوط‌کرده در شب» با
## پارالاکس سه‌لایه (ابر/آسمان‌خراش‌های مخروبه/تلی از آوار در پیش‌زمینه)،
## ماه با هاله، ستاره‌های سوسوزن، آتش‌های سوسوی دور، خاکسترِ بالارونده و
## مهِ آرامِ زمین — همه با ترسیم برداری و حرکت پیوستهٔ نرم.
## نیمهٔ راست (محل ستون دکمه‌ها) آرام‌تر و تیره‌تر نگه داشته می‌شود.

var anim_time := 0.0
var _sky_tex: GradientTexture2D
var _stars: Array = []
var _clouds_far: Array = []
var _clouds_near: Array = []
var _city_far: Array = []
var _city_mid: Array = []
var _ash: Array = []

func _ready() -> void:
        # آسمان شب: بنفش‌سرمه‌ای بالا → کهربایی نزدیک افق
        var g := Gradient.new()
        g.colors = PackedColorArray([Color("#05070f"), Color("#0b1126"), Color("#1a1c38"), Color("#3a2233"), Color("#55311f")])
        g.offsets = PackedFloat32Array([0.0, 0.34, 0.62, 0.84, 1.0])
        _sky_tex = GradientTexture2D.new()
        _sky_tex.gradient = g
        _sky_tex.fill_from = Vector2(0, 0)
        _sky_tex.fill_to = Vector2(0, 1)
        _sky_tex.width = 64
        _sky_tex.height = 512
        # ستاره‌ها — توزیع ثابت با بذر مشخص
        var rs := RandomNumberGenerator.new()
        rs.seed = 20260101.0
        for i in range(90):
                _stars.append({
                        "x": rs.randf_range(0, TFTD.W),
                        "y": rs.randf_range(0, TFTD.H * 0.52),
                        "r": rs.randf_range(0.6, 1.8),
                        "w": rs.randf_range(0.6, 2.4),
                        "ph": rs.randf_range(0, TAU),
                })
        # ابرهای لایهٔ دور (سریع‌تر) و نزدیک (کندتر) — پارالاکس
        for i in range(7):
                _clouds_far.append({
                        "x": rs.randf_range(-120, TFTD.W + 120),
                        "y": rs.randf_range(40, 170),
                        "s": rs.randf_range(0.8, 1.5),
                        "v": rs.randf_range(4.0, 8.0),
                        "a": rs.randf_range(0.10, 0.2),
                })
        for i in range(5):
                _clouds_near.append({
                        "x": rs.randf_range(-140, TFTD.W + 140),
                        "y": rs.randf_range(70, 210),
                        "s": rs.randf_range(1.3, 2.2),
                        "v": rs.randf_range(10.0, 18.0),
                        "a": rs.randf_range(0.14, 0.26),
                })
        # خط آسمان‌خراش‌های مخروبهٔ دور — قله‌های شکسته + پنجره‌های روشن کم
        var x := -30.0
        while x < TFTD.W + 30.0:
                var w := rs.randf_range(46, 108)
                var h := rs.randf_range(90, 200)
                var broken := rs.randf() < 0.62
                var fires: Array = []
                for k in range(rs.randi_range(0, 2)):
                        fires.append({"fx": rs.randf_range(0.2, 0.8), "r": rs.randf_range(3, 7), "w": rs.randf_range(3, 7)})
                var wins: Array = []
                for k in range(rs.randi_range(3, 9)):
                        wins.append({"wx": rs.randf_range(0.12, 0.88), "wy": rs.randf_range(0.15, 0.92), "w": rs.randf_range(0.8, 2.2)})
                _city_far.append({"x": x, "w": w, "h": h, "broken": broken, "fires": fires, "wins": wins})
                x += w + rs.randf_range(6, 26)
        # تلی از آوار/ساختمان‌های نزدیک‌تر — تیره‌تر و کوتاه‌تر
        x = -60.0
        while x < TFTD.W + 60.0:
                var w := rs.randf_range(80, 190)
                var h := rs.randf_range(46, 120)
                _city_mid.append({"x": x, "w": w, "h": h, "tilt": rs.randf_range(-0.06, 0.06)})
                x += w - rs.randf_range(20, 70)
        # خاکستر بالارونده
        for i in range(26):
                _ash.append({
                        "x": rs.randf_range(0, TFTD.W),
                        "y": rs.randf_range(0, TFTD.H),
                        "v": rs.randf_range(6, 18),
                        "s": rs.randf_range(1.0, 2.4),
                        "ph": rs.randf_range(0, TAU),
                        "a": rs.randf_range(0.18, 0.5),
                })

func _process(delta: float) -> void:
        anim_time += delta
        queue_redraw()

## هالهٔ نرم چندلایه — افت تدریجی (برخلاف Gfx.glow دومکانی)
func _soft_glow(pos: Vector2, r: float, col: Color, a: float) -> void:
        var steps := 7
        for k in range(steps):
                var t := float(k) / float(steps)
                var rr := r * lerpf(2.6, 0.6, t)
                var aa := a * pow(1.0 - t, 1.8) * 0.55
                draw_circle(pos, rr, Color(col.r, col.g, col.b, aa))
        draw_circle(pos, r * 0.45, Color(col.r, col.g, col.b, a * 0.85))

func _draw() -> void:
        var t := anim_time
        var H := TFTD.H
        var W := TFTD.W
        var horizon := TFTD.GROUND_Y - 28.0
        # ---- آسمان ----
        draw_texture_rect(_sky_tex, Rect2(0, 0, W, H), false)
        # ---- ستاره‌ها (سوسو آرام) ----
        for s in _stars:
                var a := 0.35 + 0.5 * (0.5 + 0.5 * sin(t * float(s.w) + float(s.ph)))
                draw_circle(Vector2(float(s.x), float(s.y)), float(s.r), Color(0.92, 0.95, 1.0, a * 0.75))
        # ---- ماه با هالهٔ نرم (بالا-چپ تا ستون دکمه‌ها را شلوغ نکند) ----
        var mx := 176.0
        var my := 96.0
        _soft_glow(Vector2(mx, my), 42.0, Color(1.0, 0.93, 0.75), 0.30)
        draw_circle(Vector2(mx, my), 38.0, Color("#f4e9c8"))
        draw_circle(Vector2(mx - 10, my - 8), 7.0, Color(0.87, 0.82, 0.68, 0.8))
        draw_circle(Vector2(mx + 12, my + 6), 5.0, Color(0.87, 0.82, 0.68, 0.7))
        draw_circle(Vector2(mx - 2, my + 14), 3.4, Color(0.85, 0.8, 0.66, 0.6))
        # ---- ابرهای دور و نزدیک (پارالاکس افقی) ----
        for c in _clouds_far:
                var cx2 := fposmod(float(c.x) + t * float(c.v), W + 260.0) - 130.0
                _cloud(cx2, float(c.y), float(c.s), float(c.a), Color(0.72, 0.68, 0.85))
        for c in _clouds_near:
                var cx3 := fposmod(float(c.x) + t * float(c.v), W + 320.0) - 160.0
                _cloud(cx3, float(c.y), float(c.s), float(c.a), Color(0.5, 0.5, 0.68))
        # ---- خط شهر مخروبهٔ دور ----
        for b in _city_far:
                var bx := float(b.x)
                var bw := float(b.w)
                var bh := float(b.h)
                var top := horizon - bh
                var col := Color(0.10, 0.11, 0.17)
                if bool(b.broken):
                        # قلهٔ شکسته — پله‌ای پایین
                        var pts := PackedVector2Array([
                                Vector2(bx, horizon), Vector2(bx, top + 18),
                                Vector2(bx + bw * 0.3, top + 4), Vector2(bx + bw * 0.52, top + 26),
                                Vector2(bx + bw * 0.74, top + 12), Vector2(bx + bw, top + 30),
                                Vector2(bx + bw, horizon)])
                        draw_colored_polygon(pts, col)
                else:
                        draw_rect(Rect2(bx, top, bw, bh), col)
                # پنجره‌های کم‌سوی روشن
                for w2 in b.wins:
                        var wa := 0.25 + 0.3 * (0.5 + 0.5 * sin(t * float(w2.w) + bx))
                        draw_rect(Rect2(bx + float(w2.wx) * bw - 1.5, top + float(w2.wy) * bh, 3.0, 4.4),
                                Color(1.0, 0.82, 0.45, wa))
                # آتش‌های سوسوی بام — هالهٔ نرم و کم‌جسیم
                for f2 in b.fires:
                        var fa := 0.5 + 0.5 * sin(t * float(f2.w) + bx * 1.7)
                        var fx := bx + float(f2.fx) * bw
                        var fy := top + 6.0 if bool(b.broken) else top
                        _soft_glow(Vector2(fx, fy), 7.0 + 3.0 * fa, Color(1.0, 0.55, 0.25), 0.24 + 0.2 * fa)
                        draw_circle(Vector2(fx, fy), 2.4 + 1.2 * fa, Color(1.0, 0.62, 0.28, 0.75))
        # ---- مه زمین (نوار نرم) ----
        var fog := Color(0.62, 0.58, 0.72, 0.10)
        for k in range(4):
                var fy2 := horizon - 10.0 + k * 9.0
                var off := sin(t * 0.35 + k * 1.4) * 26.0
                draw_rect(Rect2(-40 + off, fy2, W + 80, 16.0), Color(fog.r, fog.g, fog.b, fog.a * (1.0 - k * 0.2)))
        # ---- تلی از آوار نزدیک (سیلوئت تیره‌تر، حرکت خیلی کند = عمق) ----
        for b in _city_mid:
                var bx := float(b.x) + sin(t * 0.18 + float(b.x)) * 1.6
                var bw := float(b.w)
                var bh := float(b.h)
                var tg := Transform2D(float(b.tilt), Vector2(bx + bw / 2.0, horizon))
                tg.origin -= tg.x * bw / 2.0
                draw_set_transform_matrix(tg)
                draw_rect(Rect2(0, -bh, bw, bh), Color(0.055, 0.06, 0.10))
                # کج‌نهادهٔ لبهٔ شکسته
                draw_colored_polygon(PackedVector2Array([
                        Vector2(bw * 0.2, -bh), Vector2(bw * 0.42, -bh - 14.0),
                        Vector2(bw * 0.58, -bh), Vector2(bw * 0.8, -bh + 6.0),
                        Vector2(bw * 0.2, -bh + 6.0)]), Color(0.055, 0.06, 0.10))
                draw_set_transform_matrix(Transform2D())
        # ---- زمین/ریل پیش‌زمینه ----
        draw_rect(Rect2(0, horizon, W, H - horizon), Color(0.028, 0.032, 0.06))
        draw_rect(Rect2(0, horizon, W, 3.0), Color(0.10, 0.12, 0.2, 0.8))
        # تیرک‌های شکستهٔ پیش‌زمینه با لرزش ملایم
        for k in range(5):
                var px := 60.0 + k * 190.0
                var ph := 34.0 + 12.0 * (k % 3)
                var sway := sin(t * 0.9 + k * 2.0) * 1.6
                draw_line(Vector2(px, horizon + 2.0), Vector2(px + sway, horizon - ph), Color(0.02, 0.024, 0.04), 5.0, true)
                draw_line(Vector2(px + sway, horizon - ph * 0.6), Vector2(px + sway + 9.0, horizon - ph * 0.9), Color(0.02, 0.024, 0.04), 2.6, true)
        # ---- خاکستر بالارونده ----
        for a in _ash:
                var ay := fposmod(float(a.y) - t * float(a.v), H + 30.0) - 15.0
                var ax := float(a.x) + sin(t * 0.7 + float(a.ph)) * 12.0
                draw_circle(Vector2(ax, ay), float(a.s), Color(0.85, 0.62, 0.4, float(a.a) * 0.55))

## ابر نرم = خوشه‌ای از بیضی‌های هم‌پوشان
func _cloud(x: float, y: float, s: float, a: float, base: Color) -> void:
        var c := Color(base.r, base.g, base.b, a)
        var c2 := Color(base.r, base.g, base.b, a * 0.7)
        draw_circle(Vector2(x, y), 26.0 * s, c)
        draw_circle(Vector2(x + 22.0 * s, y + 4.0 * s), 20.0 * s, c)
        draw_circle(Vector2(x - 22.0 * s, y + 5.0 * s), 18.0 * s, c2)
        draw_circle(Vector2(x + 6.0 * s, y - 10.0 * s), 17.0 * s, c2)
        draw_circle(Vector2(x - 10.0 * s, y + 8.0 * s), 16.0 * s, c2)
