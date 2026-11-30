class_name TowerView
extends Node2D
## برج سه‌طبقه — کپی بصری خط خطی از drawTowerShell/drawTowerLive مرجع (خط ۳۳۰۴ و ۳۴۵۹)
## پوستهٔ فصل ۱: سنگی/آجری/آبی + در قوس‌دار + بنر + پرچم + پنجره‌های سوسوزن + ترک آسیب.

var dayness := 0.0
var anim_time := 0.0
var hp := 100.0
var max_hp := 100.0

func _process(_delta: float) -> void:
        queue_redraw()

func _draw() -> void:
        var d := dayness
        var GY := TFTD.GROUND_Y
        var cx := TFTD.TOWER_X
        var TOP := TFTD.TOWER_TOP_Y
        var SK: Dictionary = TFTD.TOWER_SKIN_1
        var widths := [136.0, 124.0, 112.0]
        var ratio := hp / max_hp

        # ---- سکوی سنگی پایه (پلینث) ----
        draw_rect(Rect2(cx - 82, GY - 5, 164, 15), Gfx.mix(Color(SK.plinth[0]), Color(SK.plinth[1]), d))
        Gfx.rr_fill(self, cx - 82, GY - 5, 164, 15, 3, Gfx.mix(Color(SK.plinth[0]), Color(SK.plinth[1]), d))
        draw_rect(Rect2(cx - 82, GY - 5, 164, 2), Color(1, 1, 1, 0.09))
        draw_rect(Rect2(cx - 82, GY + 6, 164, 4), Color(0, 0, 0, 0.28))

        # ---- طبقه‌ها از پایین به بالا ----
        for i in range(3):
                var hw: float = widths[i] / 2.0
                var yT: float = GY - (i + 1) * TFTD.TOWER_FLOOR_H
                var yB: float = GY - i * TFTD.TOWER_FLOOR_H
                var F: Dictionary = SK.floors[i]
                var cLight := Gfx.mix(Color(F.light), Color(F.light), 1.0)
                # گرادیان افقی مهتاب (چپ روشن → راست تیره) با سه باند رنگ
                var n_bands := 4
                for bnd in range(n_bands):
                        var t0 := float(bnd) / float(n_bands)
                        var t1 := float(bnd + 1) / float(n_bands)
                        var c0 := Gfx.mix(Gfx.mix(cLight, Color(F.base), t0), Color(F.dark), t0)
                        var c1 := Gfx.mix(Gfx.mix(cLight, Color(F.base), t1), Color(F.dark), t1)
                        var pts := PackedVector2Array([
                                Vector2(cx - hw + (hw * 2) * t0, yT), Vector2(cx - hw + (hw * 2) * t1, yT),
                                Vector2(cx - hw + (hw * 2) * t1, yB), Vector2(cx - hw + (hw * 2) * t0, yB)])
                        draw_polygon(pts, PackedColorArray([c0, c1, c1, c0]))
                # بافت بلوک‌های سنگی/آجری
                var rows := 6 if i == 1 else 5
                var bw := 16.0 if i == 1 else 22.0
                var tex_pts := PackedVector2Array()
                for r2 in range(rows):
                        var y := yT + (r2 + 1) * TFTD.TOWER_FLOOR_H / rows
                        if r2 < rows - 1:
                                tex_pts.append(Vector2(cx - hw + 3, y))
                                tex_pts.append(Vector2(cx + hw - 3, y))
                        var off := (r2 % 2) * (bw / 2.0)
                        var xx := cx - hw + off + bw
                        while xx < cx + hw - 4:
                                tex_pts.append(Vector2(xx, y - TFTD.TOWER_FLOOR_H / rows + 2))
                                tex_pts.append(Vector2(xx, y - 1))
                                xx += bw
                draw_multiline(tex_pts, Color(0, 0, 0, 0.15), 1.0, true)
                # لبهٔ طبقه + سایهٔ جداکننده
                Gfx.rr_stroke(self, cx - hw + 1, yT + 1, hw * 2 - 2, TFTD.TOWER_FLOOR_H - 2, 1, Color(F.edge), 2)
                draw_rect(Rect2(cx - hw, yB - 4, hw * 2, 4), Color(0, 0, 0, 0.28))
                # کورنیس برآمده بالای طبقه‌های ۱ و ۲
                if i < 2:
                        draw_rect(Rect2(cx - hw - 4, yT - 5, hw * 2 + 8, 6), Color(F.edge))
                        draw_rect(Rect2(cx - hw - 4, yT - 5, hw * 2 + 8, 1.6), Color(1, 1, 1, 0.13))

        # ---- در قوس‌دار چوبی + قاب سنگی ----
        var frameC := Gfx.mix(Color(SK.doorFrame[0]), Color(SK.doorFrame[1]), d)
        _draw_door_arch(cx, GY - 2, 17.0, GY - 24.0, 3.5, frameC)
        draw_colored_polygon(_arch_pts(cx, GY - 3, 13.0, GY - 22.0), Color(0.141, 0.102, 0.071))
        var planks := PackedVector2Array()
        for dx in [-6.0, 0.0, 6.0]:
                var topY: float = GY - 22.0 - sqrt(maxf(0.0, 169.0 - dx * dx)) + 1
                planks.append(Vector2(cx + dx, GY - 4))
                planks.append(Vector2(cx + dx, topY))
        draw_multiline(planks, Color(0, 0, 0, 0.4), 1.2, true)

        # ---- بنر دیواری طبقهٔ دوم ----
        var by := GY - 122.0
        var banner := Gfx.mix(Color(SK.banner[0]), Color(SK.banner[1]), 0.35 + 0.3 * d)
        var bpts := PackedVector2Array([Vector2(cx - 11, by), Vector2(cx + 11, by), Vector2(cx + 11, by + 25), Vector2(cx, by + 33), Vector2(cx - 11, by + 25)])
        draw_colored_polygon(bpts, banner)
        draw_polyline(bpts + PackedVector2Array([Vector2(cx - 11, by)]), Color(0, 0, 0, 0.35), 1.2, true)
        draw_circle(Vector2(cx, by + 12), 4.2, Color(0.969, 0.788, 0.282))
        draw_circle(Vector2(cx, by + 12), 1.8, Color(SK.bannerMark))
        draw_rect(Rect2(cx - 12, by - 2, 24, 2.5), Gfx.mix(Color(SK.pole[0]), Color(SK.pole[1]), d))

        # ---- میلهٔ پرچم + گوی ----
        draw_rect(Rect2(cx - 1.5, TOP - 38, 3, 38), Gfx.mix(Color(SK.pole[0]), Color(SK.pole[1]), d))
        draw_circle(Vector2(cx, TOP - 39), 2.2, Color(0.969, 0.788, 0.282))

        # ---- کنگره‌های بام ----
        var topW: float = widths[2] / 2.0
        draw_rect(Rect2(cx - topW - 5, TOP - 6, topW * 2 + 10, 6), Color(SK.floors[2].edge))
        draw_rect(Rect2(cx - topW - 5, TOP - 6, topW * 2 + 10, 1.5), Color(1, 1, 1, 0.12))
        var batt := Gfx.mix(Color(SK.batt[0]), Color(SK.batt[1]), d)
        for k in range(6):
                draw_rect(Rect2(cx - topW + 2 + k * 19, TOP - 9, 12, 9), batt)
                draw_rect(Rect2(cx - topW + 2 + k * 19 + 10, TOP - 9, 2, 9), Color(0, 0, 0, 0.25))

        # ---- ترک‌ها وقتی برج آسیب دیده ----
        # نکته: polyline پیوسته (زنجیرهٔ ترک) — draw_multiline تعداد فرد نقطه را نمی‌پذیرد
        var crack := Color(0.078, 0.055, 0.031, 0.8)
        if ratio < 0.55:
                draw_polyline(PackedVector2Array([
                        Vector2(cx - 40, GY - 14), Vector2(cx - 33, GY - 30), Vector2(cx - 41, GY - 44),
                        Vector2(cx + 44, GY - 80), Vector2(cx + 37, GY - 96)]), crack, 2.0, true)
        if ratio < 0.28:
                draw_polyline(PackedVector2Array([
                        Vector2(cx + 20, GY - 100), Vector2(cx + 13, GY - 118), Vector2(cx + 21, GY - 132),
                        Vector2(cx - 14, GY - 150), Vector2(cx - 7, GY - 166)]), crack, 2.0, true)
                var rub := Gfx.mix(Color(0.365, 0.298, 0.224), Color(0.58, 0.51, 0.408), d)
                draw_rect(Rect2(cx - 74, GY - 8, 10, 6), rub)
                draw_rect(Rect2(cx - 68, GY - 4, 7, 4), rub)
                draw_rect(Rect2(cx + 62, GY - 7, 11, 6), rub)
                draw_rect(Rect2(cx + 70, GY - 3, 6, 4), rub)

        # ---- جزئیات زنده: نور در + پنجره‌ها + پرچم (خط ۳۴۵۹) ----
        if d < 0.6:
                var doorGlow := 0.5 + 0.2 * sin(anim_time * 2.1)
                Gfx.glow(self, Vector2(cx, GY - 10), 24.0, Color(1.0, 0.72, 0.35), (1.0 - d) * doorGlow * 0.30)
        # پنجره‌های قوس‌دار نورانی
        var wins := [
                [-36.0, GY - 46.0], [36.0, GY - 46.0],
                [-38.0, GY - 108.0], [38.0, GY - 108.0],
                [-28.0, GY - 176.0], [28.0, GY - 176.0],
        ]
        for i in range(wins.size()):
                var w2: Array = wins[i]
                var a := 0.66 + 0.25 * sin(anim_time * 2.1 + i * 1.9)
                if ratio < 0.5 and randf() < 0.05:
                        a *= 0.2
                _draw_window(cx + w2[0], w2[1], a)
        # پرچم دوبخشی موج‌دار
        var wv := sin(anim_time * 4)
        var wv2 := sin(anim_time * 4 - 1.3)
        var f0 := Vector2(cx + 2, TOP - 36)
        var f1 := Vector2(cx + 13 + wv * 2, TOP - 34.5)
        var f2 := Vector2(cx + 21 + wv * 3, TOP - 32.5 + wv2)
        var f3 := Vector2(cx + 27 + wv * 3, TOP - 29.5)
        var f4 := Vector2(cx + 27 + wv * 3, TOP - 20.5)
        var f5 := Vector2(cx + 19 + wv * 2, TOP - 22.5)
        var f6 := Vector2(cx + 10, TOP - 23.5)
        var f7 := Vector2(cx + 2, TOP - 21)
        var flag_pts := Gfx.cpts(f0, f1, f2, f3, 10)
        flag_pts.append_array(Gfx.cpts(f4, f5, f6, f7, 10))
        draw_colored_polygon(flag_pts, Color(SK.flag))
        draw_circle(Vector2(cx + 15 + wv * 2, TOP - 26), 2, Color(SK.flagMark))

func _arch_pts(cx: float, yBottom: float, r: float, yArcCenter: float) -> PackedVector2Array:
        var pts := PackedVector2Array()
        pts.append(Vector2(cx - r, yBottom))
        pts.append(Vector2(cx - r, yArcCenter))
        for i in range(13):
                var a := PI - PI * float(i) / 12.0
                pts.append(Vector2(cx + cos(a) * r, yArcCenter + sin(a) * r))
        pts.append(Vector2(cx + r, yBottom))
        return pts

func _draw_door_arch(cx: float, yBottom: float, r: float, yArcCenter: float, width: float, col: Color) -> void:
        var pts := _arch_pts(cx, yBottom, r, yArcCenter)
        pts.append(Vector2(cx - r, yBottom))
        draw_polyline(pts, col, width, true)

func _draw_window(wx: float, wy: float, a: float) -> void:
        # پنجرهٔ قوس‌دار ۱۷×۲۳ با قاب تیره (هم‌ارز WINSPR مرجع)
        var frame := Color(0.086, 0.078, 0.067, minf(a * 1.6, 1.0))
        Gfx.rr_fill(self, wx - 9.5, wy - 12.5, 19, 25, 8, frame)
        Gfx.rr_fill(self, wx - 8.5, wy - 11.5, 17, 23, 7.5, Color(1.0, 0.849, 0.52, a))
        draw_line(Vector2(wx, wy - 11.5), Vector2(wx, wy + 11.5), frame, 1.4, true)
        draw_line(Vector2(wx - 8.5, wy), Vector2(wx + 8.5, wy), frame, 1.4, true)
