class_name Scenery
extends Node2D
## محیط بازی — کپی وفادار از مرجع: drawSky/drawClouds/drawSkyline/drawHills/drawTree/drawLamps
## + کرم شب‌تاب/رعدوبرق/شهاب. ساخت عناصر با بذر ۱۳۷۹ = همان منظرهٔ همیشگی نسخهٔ اصلی.
## فاز ۱: فقط فصل ۱ (شب‌های آجری — افق شهر).

var dayness := 0.0
var anim_time := 0.0
var shake_seed := 0.0            # نویز لرزش برای flicker چراغ‌ها
# v0.2.8 بند ۴ — پس‌زمینهٔ ویدیویی روز/شب فعال است: لایهٔ برنامه‌ای (آسمان/زمین/
# افق/درخت/چراغ/...) رسم نمی‌شود تا زیر ویدیو دفن نشود؛ فقط رعدوبرق (اثر
# درامِ فصل ۱) روی ویدیو حفظ می‌شود. اگر ویدیو نبود خودکار false می‌شود (fallback).

var stars := []                  # {x,y,r,ph,sp}
var big_stars := []
var hills1 := []
var hills2 := []
var pebbles := []
var fireflies := []
var grass := []
var puddles := []
var skyline := []
var skyline_wins := []
var antennas := []
var flowers := []
var grass_edge := []
var ground_streaks := []

var lightning_t := 9.0
var lightning_a := 0.0
var shoot_star = null            # {x,y,vx,vy,life}
var shoot_star_t := 4.0

var backdrop_on := false
var font_bold: Font = null

func _ready() -> void:
        _build()

func _build() -> void:
        Gfx.srand_reset()
        # v0.3.0 — محیط fallback در کل عرض جهان (۲۴۰۰) ساخته می‌شود تا با دوربین
        # دنبال‌کننده همه‌جا کامل باشد
        var W: float = TFTD.WORLD_W
        for i in range(80):
                stars.append({"x": Gfx.srange(0, W), "y": Gfx.srange(0, TFTD.GROUND_Y - 90), "r": 0.6 + Gfx.srange(0, 1.4) * 1.0,
                        "ph": Gfx.srange(0, 6.28), "sp": 0.5 + Gfx.srange(0, 1.6)})
        for i in range(ceil((W + 90) / 60.0)):
                hills1.append({"x": -30 + i * 60.0, "h": 22 + Gfx.srange(0, 36)})
        for i in range(ceil((W + 125) / 85.0)):
                hills2.append({"x": -40 + i * 85.0, "h": 10 + Gfx.srange(0, 18)})
        for i in range(26):
                pebbles.append({"x": Gfx.srange(0, W), "dy": 2 + Gfx.srange(0, 12), "r": 0.8 + Gfx.srange(0, 1.6)})
        puddles = [{"x": W * 0.156, "w": 52.0}, {"x": W * 0.408, "w": 66.0}, {"x": W * 0.663, "w": 46.0}]
        for i in range(14):
                fireflies.append({"cx": Gfx.srange(0, W), "cy": TFTD.GROUND_Y - 8 - Gfx.srange(0, 66),
                        "rx": 18 + Gfx.srange(0, 40), "ry": 6 + Gfx.srange(0, 22), "ph": Gfx.srange(0, 6.28), "sp": 0.35 + Gfx.srange(0, 0.6)})
        for i in range(40):
                grass.append({"x": Gfx.srange(0, W), "h": 4 + Gfx.srange(0, 8), "ph": Gfx.srange(0, 6.28)})
        # ---- افق شهر (خط ۲۰۰ مرجع) ----
        var x := -12.0
        while x < W + 12:
                var bw := 34 + Gfx.srange(0, 52)
                var bh := 26 + Gfx.srange(0, 95)
                skyline.append({"x": x, "w": bw, "h": bh})
                var cols := int((bw - 8.0) / 9.0)
                var rows := int((bh - 10.0) / 13.0)
                # v0.3.9 §6 — شبکهٔ پنجره‌های روشن دقیقاً قفل به قاب داخلی همان ساختمان:
                # ستون‌ها حول مرکز بدنه پخش می‌شوند (نه از لبهٔ چپ با آفست ثابت) و
                # نقطهٔ نور با حاشیهٔ تضمینی ≥۳px از هر دو لبهٔ افقی داخل بدنه می‌ماند —
                # نور هرگز کنار ساختمان/روی مرز آن نمی‌افتد (گزارش کاربر)
                for c in range(cols):
                        var wx := x + bw * 0.5 + (float(c) - float(cols - 1) * 0.5) * 9.0 - 1.25
                        for r in range(rows):
                                if Gfx.srand() > 0.72:
                                        skyline_wins.append({
                                                "x": wx, "y": TFTD.GROUND_Y - bh + 6 + r * 13, "ph": Gfx.srange(0, 6.28),
                                                "c": Color(0.5, 0.7, 1.0, 0.8) if Gfx.srand() > 0.82 else Color(1.0, 0.84, 0.48, 0.75),
                                        })
                x += bw + 8
        for i in range(6):
                big_stars.append({"x": 30 + Gfx.srange(0, W - 60), "y": 16 + Gfx.srange(0, TFTD.GROUND_Y - 210),
                        "r": 1.5 + Gfx.srange(0, 1.1), "ph": Gfx.srange(0, 6.28), "sp": 0.6 + Gfx.srange(0, 1.1)})
        for b in skyline:
                if b.h > 82 and antennas.size() < 7 and Gfx.srand() > 0.3:
                        antennas.append({"x": b.x + b.w / 2.0, "top": TFTD.GROUND_Y - b.h, "h": 13 + Gfx.srange(0, 17), "ph": Gfx.srange(0, 6.28)})
        for i in range(14):
                flowers.append({"x": 20 + Gfx.srange(0, W - 40), "dy": 4 + Gfx.srange(0, 12),
                        "hue": Gfx.srange(0, 360), "s": 0.75 + Gfx.srange(0, 0.5), "ph": Gfx.srange(0, 6.28)})
        for i in range(70):
                grass_edge.append({"x": Gfx.srange(0, W), "h": 2 + Gfx.srange(0, 4.5), "ph": Gfx.srange(0, 6.28)})
        for i in range(12):
                ground_streaks.append({"x": Gfx.srange(0, W), "w": 46 + Gfx.srange(0, 110), "dy": 7 + Gfx.srange(0, 36), "a": 0.05 + Gfx.srange(0, 0.06)})
        lightning_t = randf_range(TFTD.CHAPTER_1.lightningMin, TFTD.CHAPTER_1.lightningMax)

func _process(delta: float) -> void:
        # رعدوبرق و شهاب — هم‌ارز updateLightning/updateShootingStar مرجع
        lightning_t -= delta
        if lightning_t <= 0.0:
                lightning_t = randf_range(TFTD.CHAPTER_1.lightningMin, TFTD.CHAPTER_1.lightningMax)
                lightning_a = 1.0
        if lightning_a > 0.0:
                lightning_a = maxf(0.0, lightning_a - delta * 2.6)
        shoot_star_t -= delta
        if shoot_star_t <= 0.0 and shoot_star == null:
                shoot_star_t = randf_range(3.0, 7.0)
                shoot_star = {"x": randf_range(120, TFTD.WORLD_W - 60), "y": randf_range(20, 150), "vx": -randf_range(220, 320), "vy": randf_range(90, 160), "life": 0.8}
        if shoot_star != null:
                shoot_star.life -= delta
                shoot_star.x += shoot_star.vx * delta
                shoot_star.y += shoot_star.vy * delta
                if shoot_star.life <= 0.0:
                        shoot_star = null
        queue_redraw()

func _draw() -> void:
        if backdrop_on:
                _draw_lightning_fx()
                return
        var d := dayness
        var W := TFTD.WORLD_W
        var H := TFTD.H
        var GY := TFTD.GROUND_Y
        var TH: Dictionary = TFTD.CHAPTER_1
        # ---- آسمان (خط ۲۵۱۸) ----
        var stops := [0.0, 0.42, 0.78, 1.0]
        var cols := []
        for s in TH.sky:
                cols.append(Gfx.mix(Color(s[0]), Color(s[1]), d))
        Gfx.vgradient4(self, -20.0, -20.0, GY, W + 40, stops, cols)
        # ---- ستاره‌ها (فقط شب) ----
        if d < 0.98:
                var sf := 1.0 - d
                for s in stars:
                        var a := (0.3 + 0.7 * (0.5 + 0.5 * sin(anim_time * s.sp + s.ph))) * sf
                        if a < 0.02:
                                continue
                        draw_circle(Vector2(s.x, s.y), s.r, Color(0.84, 0.89, 1.0, a))
                for s in big_stars:
                        var tw := 0.5 + 0.5 * sin(anim_time * s.sp + s.ph)
                        var a2 := (0.35 + 0.65 * tw) * sf
                        if a2 < 0.03:
                                continue
                        var L: float = s.r * (2.1 + tw * 1.6)
                        var p := Vector2(s.x, s.y)
                        draw_line(p + Vector2(-L, 0), p + Vector2(L, 0), Color(0.9, 0.94, 1.0, a2 * 0.85), 1.1, true)
                        draw_line(p + Vector2(0, -L), p + Vector2(0, L), Color(0.9, 0.94, 1.0, a2 * 0.85), 1.1, true)
                        draw_circle(p, s.r * 0.8, Color(0.96, 0.98, 1.0, a2))
                # ---- ماه (خط ۲۵۶۵) ----
                var M: Dictionary = TH.moon
                var mx: float = M.x
                var my: float = M.y
                var mr: float = M.r
                Gfx.glow(self, Vector2(mx, my), mr, Color(0.956, 0.933, 0.824), (1.0 - d) * 0.34)
                var body0 := Color(0.976, 0.953, 0.867)
                var body1 := Color(0.937, 0.902, 0.769)
                var body2 := Color(0.812, 0.765, 0.612)
                draw_circle(Vector2(mx, my), mr, body1)
                draw_circle(Vector2(mx - mr * 0.28, my - mr * 0.32), mr * 0.52, Color(body0.r, body0.g, body0.b, 0.5))
                draw_circle(Vector2(mx + mr * 0.32, my + mr * 0.4), mr * 0.55, Color(body2.r, body2.g, body2.b, 0.4))
                var crater := Color(0.47, 0.43, 0.31, 0.16)
                draw_circle(Vector2(mx - 12, my - 8), 7, crater)
                draw_circle(Vector2(mx + 9, my + 10), 5, crater)
                draw_circle(Vector2(mx + 15, my - 12), 3.4, crater)
                draw_circle(Vector2(mx - 2, my + 16), 3, crater)
                draw_circle(Vector2(mx - 20, my + 8), 2.6, crater)
                draw_arc(Vector2(mx, my), mr - 1, PI * 0.95, PI * 1.55, 24, Color(1.0, 0.988, 0.92, 0.5 * (1.0 - d)), 1.6, true)
        # ---- خورشید روز (خط ۲۵۹۶) ----
        if d > 0.02:
                var sx := 790.0
                var sy := 92.0
                var sr := 30.0
                Gfx.glow(self, Vector2(sx, sy), sr, Color(1.0, 0.941, 0.706), d * 0.55)
                draw_circle(Vector2(sx, sy), sr, Color(1.0, 0.886, 0.541, d))
                draw_circle(Vector2(sx - sr * 0.25, sy - sr * 0.28), sr * 0.6, Color(1.0, 0.969, 0.812, d))
                draw_circle(Vector2(sx - 66, sy + 40), 7, Color(1.0, 0.965, 0.784, 0.35 * d))
                draw_circle(Vector2(sx - 108, sy + 66), 4, Color(1.0, 0.965, 0.784, 0.35 * d))
        # ---- ابرها (خط ۲۶۲۲) — سه‌لایه، رنگ شب/روز ----
        var cloud_sh := Gfx.mix(Color(0.16, 0.2, 0.3, 0.5), Color(0.72, 0.79, 0.87, 0.55), d)
        var cloud_bd := Gfx.mix(Color(0.25, 0.31, 0.44, 0.9), Color(0.96, 0.97, 0.99, 0.92), d)
        var cloud_hi := Gfx.mix(Color(0.33, 0.4, 0.55, 0.6), Color(1.0, 1.0, 1.0, 0.7), d)
        for c in [[W * 0.146, 58.0, 1.15, 6.0], [W * 0.542, 96.0, 0.8, 9.0], [W * 0.865, 44.0, 1.35, 5.0], [W * 0.313, 128.0, 0.6, 12.0], [W * 0.688, 30.0, 0.75, 10.0]]:
                var m := W + 300.0
                var cx := fposmod(c[0] - anim_time * c[3], m) - 150.0
                var cy: float = c[1]
                var cs: float = c[2]
                _draw_cloud(cx, cy, cs, cloud_sh, cloud_bd, cloud_hi)
        # ---- افق شهر (خط ۲۶۴۶) ----
        var sk0 := Gfx.mix(Color(0.043, 0.071, 0.149), Color(0.416, 0.49, 0.588), d)
        var sk1 := Gfx.mix(Color(0.078, 0.114, 0.239), Color(0.561, 0.635, 0.722), d)
        for b in skyline:
                draw_rect(Rect2(b.x, GY - b.h, b.w, b.h), sk0)
                draw_rect(Rect2(b.x, GY - b.h, b.w, 2.5), sk1)
        if d < 0.95:
                var nf := 1.0 - d
                for w2 in skyline_wins:
                        var tw2 := 0.7 + 0.3 * sin(anim_time * 1.4 + w2.ph)
                        draw_rect(Rect2(w2.x, w2.y, 2.5, 3.5), Color(w2.c.r, w2.c.g, w2.c.b, w2.c.a * nf * tw2))
        for a in antennas:
                var ac := Gfx.mix(Color(0.055, 0.086, 0.188), Color(0.333, 0.4, 0.494), d)
                draw_line(Vector2(a.x, a.top), Vector2(a.x, a.top - a.h), ac, 1.6, true)
                draw_line(Vector2(a.x - 3.5, a.top - a.h * 0.35), Vector2(a.x + 3.5, a.top - a.h * 0.35), ac, 1.6, true)
                if d < 0.7:
                        var blink := 1.0 if sin(anim_time * 1.6 + a.ph) > 0.1 else 0.12
                        var aa := (1.0 - d) * blink
                        Gfx.glow(self, Vector2(a.x, a.top - a.h), 5.0, Color(1.0, 0.275, 0.235), 0.8 * aa)
                        draw_circle(Vector2(a.x, a.top - a.h), 1.6, Color(1.0, 0.47, 0.43, aa))
        # مه پایهٔ ساختمان‌ها
        var fog_a := 0.20 * d if d > 0.5 else 0.16 * (1.0 - d)
        var fog_c := Color(0.745, 0.843, 0.91, fog_a) if d > 0.5 else Color(0.275, 0.373, 0.588, fog_a)
        Gfx.vgradient(self, -20.0, GY - 46.0, GY, W + 40, Color(fog_c.r, fog_c.g, fog_c.b, 0.0), fog_c)
        # ---- تپه‌ها + زمین (خط ۲۶۹۸) ----
        var GC: Dictionary = TH.ground
        _draw_hill_row(hills1, Gfx.mix(Color(GC.h1[0]), Color(GC.h1[1]), d))
        _stroke_crest(hills1, Gfx.mix(Color(GC.h1c[0]), Color(GC.h1c[1]), d))
        _draw_hill_row(hills2, Gfx.mix(Color(GC.h2[0]), Color(GC.h2[1]), d))
        _stroke_crest(hills2, Gfx.mix(Color(GC.h2c[0]), Color(GC.h2c[1]), d))
        Gfx.vgradient(self, -20.0, GY, H, W + 40, Gfx.mix(Color(GC.soil[0]), Color(GC.soil[1]), d), Gfx.mix(Color(GC.soilD[0]), Color(GC.soilD[1]), d))
        draw_rect(Rect2(-20, GY - 2, W + 40, 9), Gfx.mix(Color(GC.grass[0]), Color(GC.grass[1]), d))
        var blade := Gfx.mix(Color(GC.blade[0]), Color(GC.blade[1]), d)
        var blade_pts := PackedVector2Array()
        for e in grass_edge:
                var sway := sin(anim_time * 1.6 + e.ph) * 1.2
                blade_pts.append(Vector2(e.x, GY + 2))
                blade_pts.append(Vector2(e.x + sway, GY - e.h))
        draw_multiline(blade_pts, blade, 1.4, true)
        # مسیر فرسودهٔ زامبی‌ها
        var path_a := 0.26 + 0.10 * d if d > 0.5 else 0.30 * (1.0 - d * 0.4)
        Gfx.ellipse_fill(self, TFTD.TOWER_X - 185, GY + 7, 172, 8.5, Color(0.439, 0.376, 0.251, path_a))
        Gfx.ellipse_fill(self, TFTD.TOWER_X + 185, GY + 7, 172, 8.5, Color(0.439, 0.376, 0.251, path_a))
        Gfx.ellipse_fill(self, TFTD.TOWER_X - 185, GY + 8, 128, 4.5, Color(0.227, 0.188, 0.133, 0.25))
        Gfx.ellipse_fill(self, TFTD.TOWER_X + 185, GY + 8, 128, 4.5, Color(0.227, 0.188, 0.133, 0.25))
        # رگه‌های خاک + سنگ‌ریزه
        for s2 in ground_streaks:
                draw_rect(Rect2(s2.x, GY + s2.dy, s2.w, 2), Color(0, 0, 0, s2.a))
                draw_rect(Rect2(s2.x + 6, GY + s2.dy + 2.4, s2.w * 0.8, 1.2), Color(1.0, 0.941, 0.784, s2.a * 0.5))
        for p in pebbles:
                draw_circle(Vector2(p.x, GY + p.dy), p.r, Color(0.471, 0.412, 0.314, 0.35))
        # گل‌ها (روز باز و رنگی، شب بسته)
        for f in flowers:
                var fx: float = f.x
                var fy: float = GY + f.dy
                draw_line(Vector2(fx, fy + 2), Vector2(fx + sin(anim_time + f.ph), fy - 4 * f.s), Gfx.mix(Color(0.173, 0.239, 0.11), Color(0.298, 0.478, 0.204), d), 1.0, true)
                if d > 0.35:
                        var col := Color.from_hsv(fmod(f.hue, 360.0) / 360.0, 0.65, (58 + 14 * d) / 100.0)
                        for k in range(5):
                                var ang: float = k * 1.256 + f.ph
                                draw_circle(Vector2(fx + cos(ang) * 2.6 * f.s, fy - 5 * f.s + sin(ang) * 2.6 * f.s), 1.5 * f.s, col)
                        draw_circle(Vector2(fx, fy - 5 * f.s), 1.2 * f.s, Color(1.0, 0.941, 0.627, 0.95))
                else:
                        draw_circle(Vector2(fx, fy - 5 * f.s), 1.4 * f.s, Color(0.588, 0.588, 0.549, 0.4))
        # ---- برکه‌ها (خط ۲۷۹۵) ----
        for p2 in puddles:
                var sh := 0.5 + 0.5 * sin(anim_time * 1.3 + p2.x)
                draw_rect(Rect2(-20, 0, 0.001, 0.001), Color(0, 0, 0, 0))  # noop حفظ ترتیب
                if d > 0.5:
                        Gfx.ellipse_fill(self, p2.x, GY + 8, p2.w / 2.0, 5.0, Color(0.549, 0.745, 0.922, 0.16))
                else:
                        Gfx.ellipse_fill(self, p2.x, GY + 8, p2.w / 2.0, 5.0, Color(0.471, 0.588, 0.804, 0.10))
                var ref_a := (1.0 - d) * (0.05 + sh * 0.05) + d * 0.07
                draw_rect(Rect2(p2.x - 1.2, GY + 3, 2.4, 9), Color(0.745, 0.882, 1.0, ref_a))
        # ---- درخت‌ها (خط ۲۸۶۹) — فصل ۱: زنده؛ v0.3.0 در عرض جهان پخش ----
        _draw_tree(160.0, 0.95)
        _draw_tree(2240.0, 0.7)
        _draw_tree(640.0, 0.62)
        _draw_tree(1760.0, 0.66)
        # ---- چراغ‌های خیابان (خط ۲۹۱۹) ----
        _draw_lamps()
        # ---- کرم شب‌تاب (خط ۲۹۶۲) ----
        var nf2 := 1.0 - d
        if nf2 >= 0.1:
                for f2 in fireflies:
                        var x2: float = f2.cx + sin(anim_time * f2.sp + f2.ph) * f2.rx
                        var y2: float = f2.cy + sin(anim_time * f2.sp * 1.7 + f2.ph * 2) * f2.ry
                        var a3 := (0.18 + 0.5 * (0.5 + 0.5 * sin(anim_time * 2.2 + f2.ph * 3))) * nf2
                        draw_circle(Vector2(x2, y2), 3.4, Color(0.804, 0.961, 0.588, a3 * 0.25))
                        draw_circle(Vector2(x2, y2), 1.3, Color(0.902, 1.0, 0.745, a3))
        # ---- شهاب ----
        if shoot_star != null:
                var a4 := clampf(shoot_star.life / 0.8, 0, 1)
                var tail := Vector2(shoot_star.x - shoot_star.vx * 0.14, shoot_star.y - shoot_star.vy * 0.14)
                draw_line(Vector2(shoot_star.x, shoot_star.y), tail, Color(1, 1, 1, 0.9 * a4), 2.0, true)
                draw_line(Vector2(shoot_star.x, shoot_star.y), (Vector2(shoot_star.x, shoot_star.y) + tail) * 0.5, Color(1, 1, 1, 0.45 * a4), 4.0, true)
        # ---- رعدوبرق (خط ۲۸۵۶) — فقط شب ----
        _draw_lightning_fx()

## رعدوبرق — اثر مشترک هر دو حالت (برنامه‌ای/ویدیویی)
func _draw_lightning_fx() -> void:
        # v0.3.0 — در کل عرض جهان ترسیم می‌شود تا با دوربین، هرجا که هست، قاب را بگیرد
        var W := TFTD.WORLD_W
        var H := TFTD.H
        var GY := TFTD.GROUND_Y
        var d := dayness
        if lightning_a > 0.02 and d < 0.5:
                var flick := 0.55 + 0.45 * absf(sin(anim_time * 55))
                var k: float = lightning_a * flick
                draw_rect(Rect2(-20, -20, W + 40, GY + 20), Color(0.804, 0.882, 1.0, 0.30 * k))
                draw_rect(Rect2(-20, GY, W + 40, H - GY + 20), Color(0.804, 0.882, 1.0, 0.10 * k))

func _draw_cloud(cx: float, cy: float, s: float, sh: Color, bd: Color, hi: Color) -> void:
        # سه‌لایه: سایه زیرین، بدنه، هایلایت — هم‌ارز cloudBlob مرجع
        Gfx.ellipse_fill(self, cx, cy + 3 * s, 46 * s, 15 * s, sh)
        Gfx.ellipse_fill(self, cx + 34 * s, cy - 3 * s, 30 * s, 12 * s, sh)
        Gfx.ellipse_fill(self, cx - 36 * s, cy + 5 * s, 26 * s, 10 * s, sh)
        Gfx.ellipse_fill(self, cx, cy, 46 * s, 15 * s, bd)
        Gfx.ellipse_fill(self, cx + 34 * s, cy - 6 * s, 30 * s, 12 * s, bd)
        Gfx.ellipse_fill(self, cx - 36 * s, cy + 2 * s, 26 * s, 10 * s, bd)
        Gfx.ellipse_fill(self, cx + 2 * s, cy - 7 * s, 34 * s, 8 * s, hi)

func _draw_hill_row(pts: Array, col: Color) -> void:
        var arr := PackedVector2Array()
        arr.append(Vector2(-20, TFTD.GROUND_Y))
        for p in pts:
                arr.append(Vector2(p.x, TFTD.GROUND_Y - p.h))
        arr.append(Vector2(TFTD.WORLD_W + 20, TFTD.GROUND_Y))
        draw_colored_polygon(arr, col)

func _stroke_crest(pts: Array, col: Color) -> void:
        var arr := PackedVector2Array()
        arr.append(Vector2(-20, TFTD.GROUND_Y - pts[0].h))
        for p in pts:
                arr.append(Vector2(p.x, TFTD.GROUND_Y - p.h))
        arr.append(Vector2(TFTD.WORLD_W + 20, TFTD.GROUND_Y - pts[pts.size() - 1].h))
        draw_polyline(arr, col, 1.4, true)

func _draw_tree(x: float, s: float) -> void:
        # درخت زندهٔ فصل ۱ (خط ۲۸۶۹ — dead=false)
        var tm := Gfx.mtx(Vector2(x, TFTD.GROUND_Y + 2), 0, s, s)
        draw_set_transform_matrix(tm)
        var col := Color(0.039, 0.059, 0.118)
        draw_line(Vector2(0, 0), Vector2(2, -44), col, 7.0, true)
        var branches := PackedVector2Array([
                Vector2(2, -40), Vector2(-14, -58),
                Vector2(2, -36), Vector2(16, -54),
                Vector2(2, -44), Vector2(-8, -70),
                Vector2(2, -42), Vector2(10, -72),
                Vector2(2, -44), Vector2(1, -80),
        ])
        draw_multiline(branches, col, 3.5, true)
        var twigs := PackedVector2Array([
                Vector2(-14, -58), Vector2(-22, -64),
                Vector2(-8, -70), Vector2(-13, -78),
                Vector2(16, -54), Vector2(24, -60),
                Vector2(10, -72), Vector2(15, -80),
                Vector2(1, -80), Vector2(-4, -88),
        ])
        draw_multiline(twigs, col, 1.6, true)
        draw_set_transform_matrix(Transform2D())

func _draw_lamps() -> void:
        # تیر چراغ با مخروط نور (خط ۲۹۱۹) — گرادیان با رنگ رأس‌ها
        var dim := 1.0 - dayness * 0.9
        # v0.3.۰ — چهار چراغ در عرض جهان (دو تا کنار برج، دو تا میانهٔ مسیرها)
        for lx in [int(TFTD.TOWER_X - 330.0), int(TFTD.TOWER_X + 330.0),
                int(TFTD.TOWER_X - 900.0), int(TFTD.TOWER_X + 900.0)]:
                var fx := float(lx)
                var fl := 0.8 + 0.2 * sin(anim_time * 9 + fx) * sin(anim_time * 3.7 + fx * 2)
                if randf() < 0.012:
                        fl = 0.3
                fl *= dim
                var pole := Gfx.mix(Color(0.082, 0.114, 0.2), Color(0.227, 0.267, 0.341), dayness)
                draw_line(Vector2(fx, TFTD.GROUND_Y + 2), Vector2(fx, TFTD.GROUND_Y - 58), pole, 4.0, true)
                draw_line(Vector2(fx, TFTD.GROUND_Y - 58), Vector2(fx + 10, TFTD.GROUND_Y - 58), pole, 3.0, true)
                Gfx.rr_fill(self, fx + 5, TFTD.GROUND_Y - 62, 12, 7, 2, Color(0.11, 0.153, 0.259))
                draw_circle(Vector2(fx + 11, TFTD.GROUND_Y - 56), 3, Color(1.0, 0.839, 0.471, 0.75 * fl))
                # مخروط نور به سمت زمین
                var c0 := Color(1.0, 0.839, 0.471, 0.15 * fl)
                var c1 := Color(1.0, 0.839, 0.471, 0.0)
                var pts := PackedVector2Array([
                        Vector2(fx + 5, TFTD.GROUND_Y - 54), Vector2(fx + 17, TFTD.GROUND_Y - 54),
                        Vector2(fx + 34, TFTD.GROUND_Y + 6), Vector2(fx - 12, TFTD.GROUND_Y + 6)])
                draw_polygon(pts, PackedColorArray([c0, c0, c1, c1]))
                Gfx.ellipse_fill(self, fx + 11, TFTD.GROUND_Y + 6, 26, 6, Color(1.0, 0.839, 0.471, 0.06 * fl))
