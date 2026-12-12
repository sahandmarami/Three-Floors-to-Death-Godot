class_name FxLayer
extends Node2D
## لایهٔ افکت‌ها — کپی از drawBullet/drawCoin/drawPowerups/drawParticles/drawTexts/drawCombo/
## drawOffscreenArrows/drawReticle/drawHitMark/drawFlash/drawVignette/drawCinematic/drawColorGrade
## مرجع (خطوط ۴۴۰۳..۴۷۵۱). ترتیب رسم عین render() مرجع است.

var world: Node = null
var font_black: Font = null
var font_bold: Font = null

func _draw() -> void:
        if world == null:
                return
        var w := world
        var W := TFTD.W
        var H := TFTD.H
        var d: float = w.dayness
        # v0.3.0 — افکت‌های تمام‌صفحه باید «قاب دوربین» را بگیرند نه مختصات جهان ۰..۹۶۰ را
        var vo: Vector2 = w.cam_top_left()

        # ---- گلوله‌ها (خط ۴۴۰۳ + انواع ۲۰٫۰) ----
        for b in w.bullets:
                var pos := Vector2(b.x, b.y)
                var tl: float = 0.022 if b.pellet else 0.04
                if b.get("tracer", false):
                        # رد بلند تک‌تیرانداز
                        draw_line(pos - Vector2(b.vx, b.vy) * 0.09, pos, Color(1, 0.95, 0.75, 0.55), 2.4, true)
                        draw_circle(pos, 3.0, Color("#fff3c4"))
                elif b.get("frost", false):
                        draw_line(pos - Vector2(b.vx, b.vy) * tl, pos, Color(0.72, 0.89, 1.0, 0.6), 2.6, true)
                        draw_circle(pos, 4.5, Color(0.72, 0.9, 1.0, 0.35))
                        draw_circle(pos, 2.5, Color("#d8f2ff"))
                elif b.get("flame", false):
                        draw_circle(pos, 6.5, Color(1, 0.5, 0.15, 0.35))
                        draw_circle(pos, 4.2, Color("#ff9a3d"))
                        draw_circle(pos, 2.4, Color("#ffe9a8"))
                elif b.get("missile", false):
                        var ma := atan2(b.vy, b.vx)
                        draw_set_transform_matrix(Gfx.mtx(pos, ma))
                        Gfx.rr_fill(self, -7, -3, 14, 6, 2.5, Color("#c9542e"))
                        draw_circle(Vector2(-7, 0), 2.6, Color("#ffd873"))
                        draw_set_transform_matrix(Transform2D())
                        draw_circle(pos - Vector2(b.vx, b.vy) * 0.015, 4.5, Color(1, 0.7, 0.3, 0.45))
                else:
                        var bullet_col := Color("#ffe9a8")
                        if b.get("gold", false):
                                bullet_col = Color("#ffd873")
                        draw_line(pos - Vector2(b.vx, b.vy) * tl, pos, Color(1, 0.847, 0.451, 0.45), 2.0 if b.pellet else 3.0, true)
                        draw_circle(pos, 5.0 if b.pellet else 7.0, Color(1, 0.784, 0.314, 0.25))
                        draw_circle(pos, 2.5 if b.pellet else 3.5, bullet_col)

        # ---- قوس‌های تسلا و حلقه‌های انفجار (خط ۴۵۱۵ مرجع) ----
        for zp in w.zaps:
                var za: float = 1.0 - float(zp.age) / float(zp.life)
                if zp.get("tesla", false):
                        var pts := PackedVector2Array()
                        for p in zp.pts:
                                pts.append(p)
                        draw_polyline(pts, Color(0.753, 0.302, 1.0, za), 2.6, true)
                        draw_polyline(pts, Color(0.91, 0.76, 1.0, za * 0.7), 1.2, true)
                elif zp.get("ring", false):
                        var rr: float = float(zp.rr) * (0.3 + 0.7 * (float(zp.age) / float(zp.life)))
                        draw_arc(zp.pts[0], rr, 0, TAU, 32, Color(1, 0.7, 0.43, za * 0.8), 3.0, true)
                        draw_arc(zp.pts[0], rr * 0.72, 0, TAU, 28, Color(1, 0.9, 0.75, za * 0.5), 2.0, true)

        # ---- سکه‌ها (خط ۴۴۶۶) ----
        for c in w.coins_arr:
                var s := maxf(0.18, absf(cos(c.t * 5)))
                draw_set_transform_matrix(Gfx.mtx(Vector2(c.x, c.y), 0, s, 1))
                draw_circle(Vector2.ZERO, 9, Color(0.961, 0.773, 0.259, 0.22))
                draw_circle(Vector2.ZERO, 6, Color("#f5c542"))
                draw_arc(Vector2.ZERO, 6, 0, TAU, 20, Color(0.722, 0.525, 0.043), 1.5, true)
                draw_circle(Vector2.ZERO, 3, Color("#ffe98a"))
                draw_set_transform_matrix(Transform2D())

        # ---- جعبه‌های قدرت (خط ۴۵۱۵) ----
        for p in w.powerups:
                var def: Dictionary = TFTD.PTYPES[p.type]
                var blink := 1.0
                if p.t > TFTD.POWER_LIFE - 2:
                        blink = 1.0 if sin(p.t * 18) > 0 else 0.25
                var by := sin(w.anim_time * 4 + p.bob) * 3 if p.phase == "wait" else 0.0
                var col: Color = Color(def.color)
                draw_set_transform_matrix(Transform2D())
                Gfx.glow(self, Vector2(p.x, p.y + by), 16, col, blink * 0.4)
                _draw_power_icon(p.type, Vector2(p.x, p.y + by))

        # ---- ذره‌ها (خط ۴۵۶۲) ----
        for p in w.particles:
                var a: float = 1.0 - float(p.age) / float(p.life)
                var pos2 := Vector2(p.x, p.y)
                if p.get("glow", false):
                        draw_circle(pos2, p.size * 2.4, Color(p.color.r, p.color.g, p.color.b, maxf(0, a * 0.28)))
                        draw_circle(pos2, p.size, Color(p.color.r, p.color.g, p.color.b, maxf(0, a)))
                elif p.get("shell", false):
                        draw_set_transform_matrix(Gfx.mtx(pos2, p.rot))
                        draw_rect(Rect2(-p.size, -p.size * 0.55, p.size * 2, p.size * 1.1), p.color)
                        draw_set_transform_matrix(Transform2D())
                else:
                        draw_circle(pos2, p.size, Color(p.color.r, p.color.g, p.color.b, maxf(0, a)))

        # ---- متن‌های شناور (خط ۴۵۹۰) ----
        for t in w.texts:
                var a: float = 1.0 - float(t.age) / float(t.life)
                var size := int(t.size)
                var pos3 := Vector2(t.x, t.y + t.size * 0.35)
                if font_bold != null:
                        draw_string(font_bold, Vector2(pos3.x - 80, pos3.y + 1), t.str, HORIZONTAL_ALIGNMENT_CENTER, 160, size, Color(0, 0, 0, 0.5 * a))
                        draw_string(font_bold, pos3 - Vector2(0, 1), t.str, HORIZONTAL_ALIGNMENT_CENTER, 160, size, Color(t.color.r, t.color.g, t.color.b, a))

        # ---- گریدینگ رنگی (خط ۴۷۲۳) ----
        var vg_a := 0.10 + 0.16 * (1.0 - d)
        # وینیت نرم: نوارهای تیرهٔ لبه (جایگزین اسپرایت پخته)
        for e in [
                [vo.x, vo.y, W, 26], [vo.x, vo.y + H - 26, W, 26],
                [vo.x, vo.y, 26, H], [vo.x + W - 26, vo.y, 26, H],
                [vo.x, vo.y, 70, 12], [vo.x + W - 70, vo.y, 70, 12],
        ]:
                draw_rect(Rect2(e[0], e[1], e[2], e[3]), Color(0.02, 0.03, 0.06, vg_a))
        if d < 0.85:
                draw_rect(Rect2(vo.x, vo.y, W, H), Color(0.698, 0.753, 0.925, 0.14 * (1.0 - d)))
        if d > 0.15:
                draw_rect(Rect2(vo.x, vo.y, W, H), Color(1.0, 0.769, 0.376, 0.05 * d))

        # ---- فلش قرمز آسیب برج (خط ۴۶۸۱) ----
        if w.flash > 0:
                draw_rect(Rect2(vo.x, vo.y, W, H), Color(1, 0.157, 0.118, w.flash * 0.20))

        # ---- وینیت بحران جون برج (خط ۴۶۸۹) ----
        var ratio: float = w.tower_hp / w.tower_max
        if ratio < 0.3 and w.can_play():
                var a4 := maxf(0.0, (0.3 - ratio) / 0.3 * (0.2 + 0.12 * sin(w.anim_time * 6)))
                if a4 > 0.01:
                        draw_rect(Rect2(vo.x, vo.y, W, H), Color(0.7, 0.05, 0.04, a4 * 0.35))
                        for e2 in [[vo.x, vo.y, W, 60], [vo.x, vo.y + H - 60, W, 60], [vo.x, vo.y, 60, H], [vo.x + W - 60, vo.y, 60, H]]:
                                draw_rect(Rect2(e2[0], e2[1], e2[2], e2[3]), Color(0.75, 0.08, 0.05, a4 * 0.55))

        # ---- ته‌رنگ انجماد (خط ۴۷۰۱) ----
        if w.power_freeze > 0:
                var a5 := minf(0.16, w.power_freeze * 0.05)
                draw_rect(Rect2(vo.x, vo.y, W, H), Color(0.65, 0.85, 1.0, a5))

        # ---- نوارهای سینمایی اسلوموشن (خط ۴۷۱۱) ----
        if w.slowmo > 0:
                var k := minf(1.0, w.slowmo * 2.2)
                var hh := 30.0 * k
                draw_rect(Rect2(vo.x, vo.y, W, hh), Color(0, 0, 0, 0.85))
                draw_rect(Rect2(vo.x, vo.y + H - hh, W, hh), Color(0, 0, 0, 0.85))

        # ---- فلش‌های لبه برای زامبی‌های بیرون کادر (خط ۴۶۲۱) ----
        if w.mode == "playing":
                for z in w.zombies:
                        if z.dead:
                                continue
                        # v0.3.0 — «بیرون کادر» یعنی بیرون قاب فعلی دوربین
                        var off := -1 if z.position.x < vo.x - 12 else (1 if z.position.x > vo.x + W + 12 else 0)
                        if off == 0:
                                continue
                        var ax := vo.x + 14.0 if off < 0 else vo.x + W - 14.0
                        var ay := clampf(z.position.y - 26, 60, TFTD.GROUND_Y - 30)
                        var pulse := 0.55 + 0.45 * sin(w.anim_time * 7)
                        draw_set_transform_matrix(Gfx.mtx(Vector2(ax, ay), 0, -off, 1))
                        draw_colored_polygon(PackedVector2Array([Vector2(10, 0), Vector2(-4, -8), Vector2(-4, 8)]), Color(1, 0.365, 0.302, pulse))
                        draw_set_transform_matrix(Transform2D())

        # ---- نشانگر هدف (خط ۴۶۴۶) ----
        if w.can_play():
                var m: Vector2 = w.mouse
                var r: float = 9.0 + w.recoil * 2.5
                var rc := Color(1, 0.353, 0.314, 0.85)
                draw_arc(m, r, 0, TAU, 28, rc, 1.5, true)
                draw_line(m + Vector2(-r - 4, 0), m + Vector2(-r + 2, 0), rc, 1.5, true)
                draw_line(m + Vector2(r - 2, 0), m + Vector2(r + 4, 0), rc, 1.5, true)
                draw_line(m + Vector2(0, -r - 4), m + Vector2(0, -r + 2), rc, 1.5, true)
                draw_line(m + Vector2(0, r - 2), m + Vector2(0, r + 4), rc, 1.5, true)
                draw_circle(m, 1.5, Color(1, 0.353, 0.314, 0.9))
                # نشانگر برخورد (خط ۴۶۶۲)
                if w.hit_mark > 0:
                        var a6: float = w.hit_mark / 0.14
                        var hc := Color(1, 0.702, 0.278, a6) if w.hit_mark_crit else Color(1, 1, 1, a6)
                        var pts := PackedVector2Array()
                        for dd in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
                                pts.append(m + dd * 5)
                                pts.append(m + dd * 11)
                        draw_multiline(pts, hc, 2.2, true)

        # ---- کمبو (خط ۴۶۰۵) — فقط هنگام مبارزهٔ موج، تا با پنل روز/فروشگاه هم‌پوشانی نکند ----
        if w.combo >= 2 and w.mode == "playing":
                var sc: float = 1.0 + w.combo_pop * 1.6
                draw_set_transform_matrix(Gfx.mtx(Vector2(W / 2, 118), 0, sc, sc))
                if font_black != null:
                        var txt := "کمبو ×" + Gfx.fa_num(w.combo)
                        draw_string(font_black, Vector2(-90, 2 + 9), txt, HORIZONTAL_ALIGNMENT_CENTER, 180, 26, Color(0, 0, 0, 0.55))
                        var col := Color(1, 0.616, 0.239) if w.combo >= 8 else Color(1, 0.847, 0.451)
                        draw_string(font_black, Vector2(-90, 9), txt, HORIZONTAL_ALIGNMENT_CENTER, 180, 26, col)
                draw_set_transform_matrix(Transform2D())

func _draw_power_icon(type: String, pos: Vector2) -> void:
        draw_set_transform_matrix(Gfx.mtx(pos, 0, 1, 1))
        if type == "medkit":
                Gfx.rr_fill(self, -7, -5.5, 14, 11, 2.5, Color(0.949, 0.961, 0.976))
                draw_arc(Vector2.ZERO, 6.5, 0, TAU, 20, Color(0.725, 0.761, 0.812), 1.0, true)
                draw_rect(Rect2(-1.6, -4, 3.2, 8), Color("#e04b3a"))
                draw_rect(Rect2(-4.5, -1.4, 9, 2.8), Color("#e04b3a"))
        elif type == "rapid":
                draw_colored_polygon(PackedVector2Array([
                        Vector2(2.5, -8), Vector2(-3.5, 1), Vector2(-0.5, 1),
                        Vector2(-2.5, 8), Vector2(4, -1.5), Vector2(1, -1.5)]), Color("#ffd873"))
        elif type == "freeze":
                var pts := PackedVector2Array()
                for k in range(3):
                        var a := k * PI / 3.0
                        pts.append(-Vector2(cos(a), sin(a)) * 7)
                        pts.append(Vector2(cos(a), sin(a)) * 7)
                draw_multiline(pts, Color(0.659, 0.886, 1.0), 2.0, true)
                draw_circle(Vector2.ZERO, 2, Color(0.91, 0.969, 1.0))
        else:
                for k in range(-1, 2):
                        draw_circle(Vector2(0, k * 4), 4, Color("#f5c542"))
                        draw_arc(Vector2(0, k * 4), 4, 0, TAU, 16, Color(0.722, 0.525, 0.043), 1.2, true)
                draw_circle(Vector2.ZERO, 1.6, Color(1, 0.953, 0.741))
        draw_set_transform_matrix(Transform2D())
