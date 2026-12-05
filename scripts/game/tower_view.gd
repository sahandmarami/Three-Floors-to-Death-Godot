class_name TowerView
extends Node2D
## برج سه‌طبقه — کپی بصری خط خطی از drawTowerShell/drawTowerLive مرجع (خط ۳۳۰۴ و ۳۴۵۹)
## پوستهٔ فصل ۱: سنگی/آجری/آبی + در قوس‌دار + بنر + پرچم + پنجره‌های سوسوزن + ترک آسیب.
## فاز ۰٫۲٫۲ — پشتیبانی کات‌سین باخت: جابه‌جایی/چرخش/محوِ هر طبقه + ترک رشدکننده + آوار
## (هم‌ارز CS.draw.floors/cracks/rubble مرجع، خط ۱۷۷۹۰ و ۱۷۸۵۵)

var dayness := 0.0
var anim_time := 0.0
var hp := 100.0
var max_hp := 100.0

# وضعیت کات‌سین تخریب — مقدار پیش‌فرض = برج سالم
var cine_floors := [{"a": 1.0, "dy": 0.0, "rot": 0.0}, {"a": 1.0, "dy": 0.0, "rot": 0.0}, {"a": 1.0, "dy": 0.0, "rot": 0.0}]
var cine_cracks := -1.0           # 0..1 رشد ترک‌ها (-1 = بر اساس hp)
var cine_rubble := -1.0           # 0..1 تودهٔ آوار پای برج

func _process(_delta: float) -> void:
        queue_redraw()

## تبدیل مکانی حول مرکز طبقه با dy — بازسازی نشستن طبقهٔ مرجع
func _floor_xf(i: int, yT: float, yB: float) -> Transform2D:
        var f: Dictionary = cine_floors[i]
        var rot := float(f.rot)
        var dy := float(f.dy)
        var pivot := Vector2(TFTD.TOWER_X, (yT + yB) / 2.0)
        var c := cos(rot)
        var s := sin(rot)
        var rp := Vector2(pivot.x * c - pivot.y * s, pivot.x * s + pivot.y * c)
        return Transform2D(rot, Vector2(0, dy) + pivot - rp)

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

        # ---- طبقه‌ها از پایین به بالا (با وضعیت کات‌سین) ----
        for i in range(3):
                var fa := float(cine_floors[i].a)
                if fa <= 0.02:
                        continue
                var hw: float = widths[i] / 2.0
                var yT: float = GY - (i + 1) * TFTD.TOWER_FLOOR_H
                var yB: float = GY - i * TFTD.TOWER_FLOOR_H
                var F: Dictionary = SK.floors[i]
                draw_set_transform_matrix(_floor_xf(i, yT, yB))
                var cLight := Gfx.mix(Color(F.light), Color(F.light), 1.0)
                # گرادیان افقی مهتاب (چپ روشن → راست تیره) با سه باند رنگ
                var n_bands := 4
                for bnd in range(n_bands):
                        var t0 := float(bnd) / float(n_bands)
                        var t1 := float(bnd + 1) / float(n_bands)
                        var c0 := Gfx.mix(Gfx.mix(cLight, Color(F.base), t0), Color(F.dark), t0)
                        var c1 := Gfx.mix(Gfx.mix(cLight, Color(F.base), t1), Color(F.dark), t1)
                        c0.a *= fa
                        c1.a *= fa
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
                draw_multiline(tex_pts, Color(0, 0, 0, 0.15 * fa), 1.0, true)
                # لبهٔ طبقه + سایهٔ جداکننده
                Gfx.rr_stroke(self, cx - hw + 1, yT + 1, hw * 2 - 2, TFTD.TOWER_FLOOR_H - 2, 1, Color(Color(F.edge).r, Color(F.edge).g, Color(F.edge).b, fa), 2)
                draw_rect(Rect2(cx - hw, yB - 4, hw * 2, 4), Color(0, 0, 0, 0.28 * fa))
                # کورنیس برآمده بالای طبقه‌های ۱ و ۲
                if i < 2:
                        draw_rect(Rect2(cx - hw - 4, yT - 5, hw * 2 + 8, 6), Color(Color(F.edge).r, Color(F.edge).g, Color(F.edge).b, fa))
                        draw_rect(Rect2(cx - hw - 4, yT - 5, hw * 2 + 8, 1.6), Color(1, 1, 1, 0.13 * fa))
                draw_set_transform_matrix(Transform2D())

        # ---- در قوس‌دار چوبی + قاب سنگی (طبقهٔ ۰) ----
        var f0d: Dictionary = cine_floors[0]
        if float(f0d.a) > 0.02:
                draw_set_transform_matrix(_floor_xf(0, GY - TFTD.TOWER_FLOOR_H, GY))
                var frameC := Gfx.mix(Color(SK.doorFrame[0]), Color(SK.doorFrame[1]), d)
                frameC.a *= float(f0d.a)
                _draw_door_arch(cx, GY - 2, 17.0, GY - 24.0, 3.5, frameC)
                draw_colored_polygon(_arch_pts(cx, GY - 3, 13.0, GY - 22.0), Color(0.141, 0.102, 0.071, float(f0d.a)))
                var planks := PackedVector2Array()
                for dx in [-6.0, 0.0, 6.0]:
                        var topY: float = GY - 22.0 - sqrt(maxf(0.0, 169.0 - dx * dx)) + 1
                        planks.append(Vector2(cx + dx, GY - 4))
                        planks.append(Vector2(cx + dx, topY))
                draw_multiline(planks, Color(0, 0, 0, 0.4 * float(f0d.a)), 1.2, true)
                draw_set_transform_matrix(Transform2D())

        # ---- بنر دیواری طبقهٔ دوم (طبقهٔ ۱) ----
        var f1d: Dictionary = cine_floors[1]
        if float(f1d.a) > 0.02:
                draw_set_transform_matrix(_floor_xf(1, GY - 2.0 * TFTD.TOWER_FLOOR_H, GY - TFTD.TOWER_FLOOR_H))
                var by := GY - 122.0
                var banner := Gfx.mix(Color(SK.banner[0]), Color(SK.banner[1]), 0.35 + 0.3 * d)
                banner.a *= float(f1d.a)
                var bpts := PackedVector2Array([Vector2(cx - 11, by), Vector2(cx + 11, by), Vector2(cx + 11, by + 25), Vector2(cx, by + 33), Vector2(cx - 11, by + 25)])
                draw_colored_polygon(bpts, banner)
                draw_polyline(bpts + PackedVector2Array([Vector2(cx - 11, by)]), Color(0, 0, 0, 0.35 * float(f1d.a)), 1.2, true)
                draw_circle(Vector2(cx, by + 12), 4.2, Color(0.969, 0.788, 0.282, float(f1d.a)))
                draw_circle(Vector2(cx, by + 12), 1.8, Color(SK.bannerMark))
                draw_rect(Rect2(cx - 12, by - 2, 24, 2.5), Color(Gfx.mix(Color(SK.pole[0]), Color(SK.pole[1]), d).r, Gfx.mix(Color(SK.pole[0]), Color(SK.pole[1]), d).g, Gfx.mix(Color(SK.pole[0]), Color(SK.pole[1]), d).b, float(f1d.a)))
                draw_set_transform_matrix(Transform2D())

        # ---- میلهٔ پرچم + گوی + کنگره‌های بام (طبقهٔ ۲ = بام) ----
        var f2d: Dictionary = cine_floors[2]
        if float(f2d.a) > 0.02:
                draw_set_transform_matrix(_floor_xf(2, GY - 3.0 * TFTD.TOWER_FLOOR_H, GY - 2.0 * TFTD.TOWER_FLOOR_H))
                var fa2 := float(f2d.a)
                draw_rect(Rect2(cx - 1.5, TOP - 38, 3, 38), Color(Gfx.mix(Color(SK.pole[0]), Color(SK.pole[1]), d).r, Gfx.mix(Color(SK.pole[0]), Color(SK.pole[1]), d).g, Gfx.mix(Color(SK.pole[0]), Color(SK.pole[1]), d).b, fa2))
                draw_circle(Vector2(cx, TOP - 39), 2.2, Color(0.969, 0.788, 0.282, fa2))
                var topW: float = widths[2] / 2.0
                draw_rect(Rect2(cx - topW - 5, TOP - 6, topW * 2 + 10, 6), Color(Color(SK.floors[2].edge).r, Color(SK.floors[2].edge).g, Color(SK.floors[2].edge).b, fa2))
                draw_rect(Rect2(cx - topW - 5, TOP - 6, topW * 2 + 10, 1.5), Color(1, 1, 1, 0.12 * fa2))
                var batt := Gfx.mix(Color(SK.batt[0]), Color(SK.batt[1]), d)
                batt.a *= fa2
                for k in range(6):
                        draw_rect(Rect2(cx - topW + 2 + k * 19, TOP - 9, 12, 9), batt)
                        draw_rect(Rect2(cx - topW + 2 + k * 19 + 10, TOP - 9, 2, 9), Color(0, 0, 0, 0.25 * fa2))
                # پرچم دوبخشی موج‌دار (با بام فرو می‌آید)
                var wv := sin(anim_time * 4)
                var wv2 := sin(anim_time * 4 - 1.3)
                var pf0 := Vector2(cx + 2, TOP - 36)
                var pf1 := Vector2(cx + 13 + wv * 2, TOP - 34.5)
                var pf2 := Vector2(cx + 21 + wv * 3, TOP - 32.5 + wv2)
                var pf3 := Vector2(cx + 27 + wv * 3, TOP - 29.5)
                var pf4 := Vector2(cx + 27 + wv * 3, TOP - 20.5)
                var pf5 := Vector2(cx + 19 + wv * 2, TOP - 22.5)
                var pf6 := Vector2(cx + 10, TOP - 23.5)
                var pf7 := Vector2(cx + 2, TOP - 21)
                var flag_pts := Gfx.cpts(pf0, pf1, pf2, pf3, 10)
                flag_pts.append_array(Gfx.cpts(pf4, pf5, pf6, pf7, 10))
                var flagC := Color(SK.flag)
                flagC.a *= fa2
                draw_colored_polygon(flag_pts, flagC)
                draw_circle(Vector2(cx + 15 + wv * 2, TOP - 26), 2, Color(Color(SK.flagMark).r, Color(SK.flagMark).g, Color(SK.flagMark).b, fa2))
                draw_set_transform_matrix(Transform2D())

        # ---- ترک‌ها: کات‌سین یا آسیب عادی ----
        var crack := Color(0.078, 0.055, 0.031, 0.8)
        var show_crack1 := cine_cracks > 0.12 if cine_cracks >= 0.0 else ratio < 0.55
        var show_crack2 := cine_cracks > 0.75 if cine_cracks >= 0.0 else ratio < 0.28
        if show_crack1:
                draw_polyline(PackedVector2Array([
                        Vector2(cx - 40, GY - 14), Vector2(cx - 33, GY - 30), Vector2(cx - 41, GY - 44),
                        Vector2(cx + 44, GY - 80), Vector2(cx + 37, GY - 96)]), crack, 2.0, true)
        if show_crack2:
                draw_polyline(PackedVector2Array([
                        Vector2(cx + 20, GY - 100), Vector2(cx + 13, GY - 118), Vector2(cx + 21, GY - 132),
                        Vector2(cx - 14, GY - 150), Vector2(cx - 7, GY - 166)]), crack, 2.0, true)
                var rub := Gfx.mix(Color(0.365, 0.298, 0.224), Color(0.58, 0.51, 0.408), d)
                draw_rect(Rect2(cx - 74, GY - 8, 10, 6), rub)
                draw_rect(Rect2(cx - 68, GY - 4, 7, 4), rub)
                draw_rect(Rect2(cx + 62, GY - 7, 11, 6), rub)
                draw_rect(Rect2(cx + 70, GY - 3, 6, 4), rub)

        # ---- تودهٔ آوار کات‌سین (رشد با cine_rubble) ----
        if cine_rubble > 0.0:
                var rb := clampf(cine_rubble, 0.0, 1.0)
                var rubC := Gfx.mix(Color(0.42, 0.35, 0.27), Color(0.55, 0.47, 0.37), d)
                var n_p := int(rb * 22.0)
                for k2 in range(n_p):
                        var px := cx + sin(float(k2) * 12.9898) * 78.0
                        var w_r := 8.0 + (float(k2 % 5) * 3.4)
                        var h_r := 5.0 + (float(k2 % 3) * 2.6)
                        var py := GY + 2.0 - (float(k2 % 4) + 1.0) * h_r * rb
                        Gfx.rr_fill(self, px - w_r / 2.0, py - h_r / 2.0, w_r, h_r, 2.0, rubC.darkened(0.12 * (k2 % 3)))

        # ---- جزئیات زنده: نور در + پنجره‌ها + پرچم (خط ۳۴۵۹) ----
        if d < 0.6:
                var doorGlow := 0.5 + 0.2 * sin(anim_time * 2.1)
                Gfx.glow(self, Vector2(cx, GY - 10), 24.0, Color(1.0, 0.72, 0.35), (1.0 - d) * doorGlow * 0.30)
        # پنجره‌های قوس‌دار نورانی — هر پنجره با طبقهٔ خودش فرو می‌آید
        var wins := [
                [-36.0, GY - 46.0, 0], [36.0, GY - 46.0, 0],
                [-38.0, GY - 108.0, 1], [38.0, GY - 108.0, 1],
                [-28.0, GY - 176.0, 2], [28.0, GY - 176.0, 2],
        ]
        for i in range(wins.size()):
                var w2: Array = wins[i]
                var wi: int = int(w2[2])
                if float(cine_floors[wi].a) <= 0.02:
                        continue
                var a := 0.66 + 0.25 * sin(anim_time * 2.1 + i * 1.9)
                if ratio < 0.5 and randf() < 0.05:
                        a *= 0.2
                draw_set_transform_matrix(_floor_xf(wi, GY - float(wi + 1) * TFTD.TOWER_FLOOR_H, GY - float(wi) * TFTD.TOWER_FLOOR_H))
                _draw_window(cx + float(w2[0]), float(w2[1]), a)
                draw_set_transform_matrix(Transform2D())

func reset_cine() -> void:
        cine_floors = [{"a": 1.0, "dy": 0.0, "rot": 0.0}, {"a": 1.0, "dy": 0.0, "rot": 0.0}, {"a": 1.0, "dy": 0.0, "rot": 0.0}]
        cine_cracks = -1.0
        cine_rubble = -1.0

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
