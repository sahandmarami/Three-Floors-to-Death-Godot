class_name DefeatCine
extends Node2D
## کات‌سین باخت «سقوط برج» — بازسازی وفادار بخش ۱۲ مرجع (خط ۱۷۶۹۰..۱۷۹۹۰):
##   ۱) زامبی‌های نزدیک از دیوار برج بالا می‌آیند (حداکثر ۶ — طبقه ۰/۱/۲)
##   ۲) ترک‌ها کامل می‌شوند، لرزش، خوردن پایه‌ها
##   ۳) طبقهٔ ۱ فرو می‌ریزد → طبقهٔ ۲ → بام می‌لغزد، کج می‌شود و کوبیده می‌شود
##   ۴) آرش همراه بام می‌افتد و روی زمین می‌غلتد
##   ۵) زامبی‌ها روی آوار هجوم می‌آورند؛ غبار می‌نشیند
##   ۶) محو تیره → صفحهٔ باخت
## v0.2.3 بخش ۴ — زامبی‌های این سکانس دقیقاً همان «زامبی‌های واقعی بازی» هستند
##   (همان کلاس Zombie و همان ترسیم برداری: اندازه/نسبت بدن/رنگ‌بندی/سبک هنری
##   یکسان — هیچ شکل جایگزین یا موقتی وجود ندارد و هیچ دارایی جدیدی تولید نشده؛
##   بالا-رفتن و دویدن با همان اسپرایت برداری و انیمیشن مناسب انجام می‌شود)
## زمان‌بندی DF_T مرجع (~۲۰٪ فشرده) و زیرنویس‌های DF_CAPS عیناً همان‌ها.

const DF_T := {
        "climbEnd": 1.35, "biteEnd": 2.0,
        "col1": 2.0, "col1Dur": 0.45,
        "col2": 2.65, "col2Dur": 0.45,
        "roofStart": 3.3, "roofDur": 0.7,
        "playerDrop": 3.7, "playerDur": 0.65,
        "swarm": 4.25, "fadeStart": 4.6, "fadeDur": 0.8, "end": 5.6,
}

const DF_CAPS := [
        [0.4, 1.5, "زامبی‌ها دارن بالا می‌آن...!"],
        [1.75, 2.0, "پایه‌ها داره می‌شکنه..."],
        [2.0, 2.35, "طبقهٔ اول فرو ریخت!"],
        [2.65, 3.0, "طبقهٔ دوم هم...!"],
        [3.3, 3.95, "بام می‌لغزه...!"],
        [4.25, 4.6, "برج... از بین رفت."],
]

var view_origin := Vector2.ZERO   # v0.3.0 — مبدأ قاب دوربین برای اورلی تمام‌صفحه
var world: Node = null
var t := 0.0
var ended := false
var climbers: Array = []           # [{zombie, side, hw, yTop, falling, vy}]
var swarmers: Array = []           # [{zombie, from_x, to_x, delay}]
var _boom: Array = [false, false, false, false]  # انفجار طبقهٔ ۰/۱ (دو مرحله)
var _roof_hit := false
var _landed := false
var _cap_idx := -1
# ---- v0.3.1 بخش ۱۷.۵-الف — حالت واقعی آرش لحظهٔ باخت (بدون تلپورت) ----
var _p_on_roof := false
var _p_start := Vector2.ZERO
var _arshan_hidden := false
var _arshan_back := false

func setup(w: Node) -> void:
        world = w
        z_index = 60                     # بالای همهٔ موجودیت‌ها، زیر HUD
        # v0.3.1 — جای واقعی آرش ثبت می‌شود: سینما هرگز آرش را تلپورت نمی‌کند؛
        # اگر روی بام بود همان سکانس مرجع (افتادن با بام) اجرا می‌شود، وگرنه
        # آرش همان‌جا که هست (جلوی در/خیابان) می‌ماند و هنگام سقوط بام زمین‌خوردن
        # واقعی و دیده‌شدنی دارد.
        _p_on_roof = bool(w.player.on_roof)
        _p_start = Vector2(w.player.position)
        w.player.rotation = 0.0
        w.player.control_lock = true
        var alive: Array = w.zombies.filter(func(z) -> bool: return not z.dead)
        alive.sort_custom(func(a, b) -> bool: return absf(TFTD.TOWER_X - a.position.x) < absf(TFTD.TOWER_X - b.position.x))
        var floors_of := [0, 0, 1, 1, 2, 2]
        for i in range(mini(6, alive.size())):
                var src = alive[i]
                climbers.append(_make_cine_zombie(str(src.type), int(floors_of[i]),
                        -1 if src.position.x < TFTD.TOWER_X else 1))
        # اگر زامبی زنده نبود، همان زامبی‌های واقعی بازی از نوع normal
        if climbers.is_empty():
                for i in range(3):
                        climbers.append(_make_cine_zombie("normal", i % 3, -1 if i % 2 == 0 else 1))
        # هجوم روی آوار — ۸ زامبی واقعی از دو طرف میدان می‌دوند
        for i in range(8):
                var ztype := "fast" if i % 3 == 2 else "normal"
                var cz := _make_cine_zombie(ztype, 0, 1)
                var from_x := -40.0 + i * 130.0
                var to_x := TFTD.TOWER_X + (float(i % 2) * 30.0 - 15.0) + (24.0 if i % 3 == 0 else -26.0)
                swarmers.append({"zombie": cz.zombie, "from_x": from_x, "to_x": to_x,
                        "delay": float(i) * 0.37, "dir": 1 if to_x > from_x else -1})
        t = 0.0
        ended = false
        _cap_idx = -1
        if world.tower_view != null:
                world.tower_view.reset_cine()
                world.tower_view.cine_cracks = 0.0
        if world.audio != null:
                world.audio.cs_rumble()

## ساخت یک زامبی «واقعیِ بازی» برای سکانس — همان کلاس/ترسیم گیم‌پلی؛
## به لیست zombies دنیا اضافه نمی‌شود (هوش مصنوعیِ موج خاموش است، حرکت دستی کنترل می‌شود)
func _make_cine_zombie(ztype: String, floor_i: int, side: int) -> Dictionary:
        var z := Zombie.make(ztype, maxi(1, world.wave), TFTD.CHAPTER_1, null)
        z.world = null                     # بدون ذرات/آسیب تُرک در سکانس
        z.position = Vector2(TFTD.TOWER_X, TFTD.GROUND_Y)
        z.dir = -side                      # رو به برج
        z.walk_phase = randf() * PI * 2.0
        add_child(z)
        var hw := 56.0 if floor_i == 0 else (50.0 if floor_i == 1 else 44.0)
        return {"zombie": z, "side": side, "hw": hw, "floor": floor_i,
                "falling": false, "vy": 0.0}

func finish() -> void:
        if ended:
                return
        ended = true
        queue_free()

func _process(dt: float) -> void:
        if ended or world == null:
                return
        t += dt
        var D = world.tower_view
        var FL := TFTD.TOWER_FLOOR_H
        if D != null:
                D.cine_cracks = clampf(t / float(DF_T.biteEnd), 0.0, 1.0)
        # لرزش مثل مرجع
        if t < float(DF_T.biteEnd):
                world.shake = minf(8.0, 1.5 + t * 3.2)
        elif t < float(DF_T.roofStart) + float(DF_T.roofDur):
                world.shake = 11.0
        else:
                world.shake = maxf(0.0, 11.0 - (t - float(DF_T.roofStart) - float(DF_T.roofDur)) * 6.0)
        if t < float(DF_T.col1) and randf() < dt * 2.4 and world.audio != null:
                world.audio.cs_rumble()

        ## ۱) بالا آمدن زامبی‌های واقعی دیوار (پیشرفت تا climbEnd)
        ## v0.3.1 بخش ۱۷.۵-ب: وقتی طبقه‌ای فرو می‌ریزد (شفاف‌شدن اسپرایت)، زامبی‌های
        # روی همان طبقه دیگر «معلق» نمی‌مانند — با گرانش واقعی روی زمین می‌افتند
        # و روی آوار فرود می‌آیند.
        var climb_k := clampf(t / float(DF_T.climbEnd), 0.0, 1.0)
        for c in climbers:
                var z: Zombie = c.zombie
                var fl: int = c.floor
                var side: int = c.side
                if bool(c.get("falling", false)):
                        # سقوط آزاد تا زمین + فرود روی آوار
                        c.vy = float(c.get("vy", 0.0)) + 620.0 * dt
                        z.position.y = minf(TFTD.GROUND_Y, z.position.y + float(c.vy) * dt)
                        z.rotation = minf(1.2, z.rotation + dt * 2.0)
                        z.walk_phase += dt * 2.0
                        continue
                var floor_alpha := float(D.cine_floors[fl].a) if D != null else 1.0
                if t >= float(DF_T.col1) and floor_alpha < 0.55:
                        c.falling = true
                        c.vy = 40.0
                        continue
                var yBase := TFTD.GROUND_Y - fl * TFTD.TOWER_FLOOR_H
                var yTop := yBase - TFTD.TOWER_FLOOR_H
                var yy := lerpf(TFTD.GROUND_Y, yTop + 6.0, climb_k)
                var xx := TFTD.TOWER_X + side * (float(c.hw) + 3.0)
                var wob := sin(t * 9.0 + float(fl) * 2.1) * 2.0
                z.position = Vector2(xx + wob, yy)
                z.dir = -side                      # رو به دیوار برج
                z.walk_phase += dt * 4.2           # انیمیشن بالا-رفتن با همان اسپرایت

        ## ۳) فروریختن طبقه‌ها (collapse مرجع)
        _collapse_floor(0, float(DF_T.col1), float(DF_T.col1Dur), 0.45)
        _collapse_floor(1, float(DF_T.col2), float(DF_T.col2Dur), 0.75)

        ## ۴) بام: لغزیدن + کج‌شدن + کوبیدن
        if t >= float(DF_T.roofStart) and D != null:
                var k := clampf((t - float(DF_T.roofStart)) / float(DF_T.roofDur), 0.0, 1.0)
                var f2: Dictionary = D.cine_floors[2]
                f2.rot = k * 0.52
                f2.dy = k * k * FL * 2.05
                if k >= 1.0 and not _roof_hit:
                        _roof_hit = true
                        _brick_burst(2, 4)
                        _brick_burst(2, 5)
                        if world.audio != null:
                                world.audio.play("csBoom")
                                world.audio.cs_land()
                        world.shake = 20.0
                        # ابر غبار بزرگ فرود (مرجع)
                        for i in range(10):
                                world.spawn_particles(TFTD.TOWER_X + randf_range(-70, 70),
                                        TFTD.GROUND_Y - randf_range(2, 26), 1,
                                        Color(0.659, 0.58, 0.463, 0.34),
                                        {"vxf": randf_range(-60, 60), "vyf": randf_range(-90, -30),
                                        "life": randf_range(1.2, 1.9), "size": randf_range(12, 22), "grav": -12})
                        D.cine_rubble = 1.0
                if k >= 1.0:
                        f2.a = maxf(0.0, 1.0 - clampf((t - float(DF_T.roofStart) - float(DF_T.roofDur)) / 0.4, 0.0, 1.0))

        ## ۵) بازیکن — v0.3.1 بخش ۱۷.۵-الف: هیچ تلپورتی وجود ندارد.
        ## · آرش روی بام بود → سکانس مرجع: همراه بام می‌لغزد، می‌افتد و می‌غلتد
        ## · آرش روی زمین بود (حالت واقعی بازی v0.3.0) → همان‌جا می‌ماند؛ هنگام
        ##   کوبیده‌شدن بام زمین‌خوردن واقعی و دیده‌شدنی کنار آوار دارد
        var P = world.player
        if P != null:
                var roof_dy := float(D.cine_floors[2].dy) if D != null else 0.0
                var roof_rot := float(D.cine_floors[2].rot) if D != null else 0.0
                if _p_on_roof:
                        if t < float(DF_T.roofStart):
                                P.position = Vector2(TFTD.TOWER_X, TFTD.TOWER_TOP_Y + roof_dy)
                                P.rotation = roof_rot * 0.7
                        elif t < float(DF_T.playerDrop):
                                P.position = Vector2(TFTD.TOWER_X, TFTD.TOWER_TOP_Y + roof_dy)
                                P.rotation = roof_rot
                        else:
                                var k2 := clampf((t - float(DF_T.playerDrop)) / float(DF_T.playerDur), 0.0, 1.0)
                                var py := (TFTD.TOWER_TOP_Y + FL * 2.05) + (TFTD.GROUND_Y - TFTD.TOWER_TOP_Y - FL * 2.05) * (k2 * k2)
                                P.position = Vector2(TFTD.TOWER_X + k2 * 74.0, py)
                                P.rotation = k2 * 1.45
                                if k2 >= 1.0 and not _landed:
                                        _landed = true
                                        if world.audio != null:
                                                world.audio.cs_land()
                                        world.spawn_particles(P.position.x, TFTD.GROUND_Y - 4, 12,
                                                Color(0.541, 0.435, 0.322), {"speed": 130, "life": 0.6, "size": 3, "grav": 420})
                else:
                        # حالت زمین: تا لحظهٔ کوبش بام سر جای خودش (بدون جابه‌جایی)؛
                        # سپس زمین‌خوردن کوتاه به سمت بیرون برج — کاملاً دیده‌شدنی
                        var hit_t := float(DF_T.roofStart) + float(DF_T.roofDur)
                        if t < hit_t:
                                P.position = _p_start
                                P.rotation = 0.0
                                P.visible = true
                                P.modulate.a = 1.0
                        else:
                                var k4 := clampf((t - hit_t) / 0.5, 0.0, 1.0)
                                var away := 1.0 if _p_start.x >= TFTD.TOWER_X else -1.0
                                P.position = Vector2(_p_start.x + away * 26.0 * sin(k4 * PI * 0.5),
                                        _p_start.y - 14.0 * sin(k4 * PI))
                                P.rotation = away * 1.15 * k4
                                if k4 >= 1.0 and not _landed:
                                        _landed = true
                                        P.position = Vector2(_p_start.x + away * 26.0, _p_start.y)
                                        P.rotation = away * 1.15
                                        if world.audio != null:
                                                world.audio.cs_land()
                                        world.spawn_particles(P.position.x, TFTD.GROUND_Y - 4, 12,
                                                Color(0.541, 0.435, 0.322), {"speed": 120, "life": 0.6, "size": 3, "grav": 420})

        ## ۵-ب) ارشان — v0.3.1 بخش ۱۷.۵: با بام جابه‌جا می‌شود (بدون معلق‌ماندن روی
        ## هیچ)؛ هنگام کوبش بام پنهان می‌شود («من میرم پایین» قبلاً گفته) و سپس
        ## کنار آرش روی زمین/آوار ظاهر می‌شود — بدون شناور ماندن در هوا
        var A = world.arshan
        if A != null and D != null:
                var f2b: Dictionary = D.cine_floors[2]
                if t < float(DF_T.roofStart):
                        A.position = Vector2(TFTD.TOWER_X + TFTD.ARSHAN_ROOF_DX,
                                TFTD.TOWER_TOP_Y + float(f2b.dy))
                        A.rotation = float(f2b.rot)
                elif not _arshan_hidden:
                        _arshan_hidden = true
                        A.visible = false
                if _arshan_hidden and not _arshan_back and t >= float(DF_T.swarm):
                        _arshan_back = true
                        A.visible = true
                        A.rotation = 0.0
                        A.position = Vector2(TFTD.TOWER_X - 74.0, TFTD.GROUND_Y)

        ## زیرنویس‌های مرحله‌ای (DF_CAPS — از سیستم یکپارچهٔ زیرنویس)
        for i in range(DF_CAPS.size()):
                if t >= float(DF_CAPS[i][0]) and t <= float(DF_CAPS[i][1]) and _cap_idx < i:
                        _cap_idx = i
                        if world.subs != null:
                                world.subs.say(str(DF_CAPS[i][2]), "n", "", false,
                                        float(DF_CAPS[i][1]) - float(DF_CAPS[i][0]))

        ## ۵-b) هجوم زامبی‌های واقعی روی آوار
        if t >= float(DF_T.swarm):
                for s in swarmers:
                    if t < float(DF_T.swarm) + float(s.delay):
                            continue
                    var z2: Zombie = s.zombie
                    var k3 := clampf((t - float(DF_T.swarm) - float(s.delay)) * 1.2, 0.0, 1.0)
                    var xx2: float = lerpf(float(s.from_x), float(s.to_x), k3)
                    var bob := sin(t * 7.0 + float(s.from_x)) * 1.6
                    z2.position = Vector2(xx2, TFTD.GROUND_Y + 6.0 - k3 * 6.0 + bob)
                    z2.dir = 1 if int(s.to_x) >= int(s.from_x) else -1
                    z2.walk_phase += dt * 5.4

        queue_redraw()
        if t >= float(DF_T.end):
                finish()
                world._finish_defeat_cine()

## فروریختن یک طبقه — همان collapse مرجع (خط ۱۷۸۵۵)
func _collapse_floor(i: int, t0: float, dur: float, rubble_target: float) -> void:
        if t < t0:
                return
        var D = world.tower_view
        if D == null:
                return
        var k := clampf((t - t0) / dur, 0.0, 1.0)
        D.cine_floors[i].a = 1.0 - k
        if k > 0.0 and not _boom[i]:
                _boom[i] = true
                _brick_burst(i, 1)
                _brick_burst(i, 2)
                if world.audio != null:
                        world.audio.play("csBoom")
                world.shake = maxf(world.shake, 14.0)
        if k > 0.45 and (_boom.size() > i + 2 and not _boom[i + 2]):
                _boom[i + 2] = true
                _brick_burst(i, 3)
        for j in range(i + 1, 3):
                D.cine_floors[j].dy = maxf(float(D.cine_floors[j].dy), k * TFTD.TOWER_FLOOR_H * 0.6)
        D.cine_rubble = maxf(D.cine_rubble, k * rubble_target)

## موج انفجار آجر — csBrickBurst مرجع (خط ۶۵۱۲)
func _brick_burst(i: int, n: int) -> void:
        var fy := TFTD.GROUND_Y - randf_range(10, 55) if i == 0 else TFTD.GROUND_Y - randf_range(60, 120)
        var cols := [Color("#a58a68"), Color("#7d6a4f"), Color("#c46a54"), Color("#5d4c39"), Color("#d9c49b")]
        for p in range(26):
                world.spawn_particles(TFTD.TOWER_X + randf_range(-58, 58), fy, 1,
                        cols[randi_range(0, 4)], {"speed": randf_range(180, 320), "life": randf_range(0.8, 1.2),
                        "size": randf_range(4, 6.5), "grav": 600})
        # جرقه‌های درخشان
        for k in range(7):
                var a := randf_range(0, TAU)
                var sp := randf_range(140, 330)
                world.particles.append({
                        "x": TFTD.TOWER_X + randf_range(-56, 56), "y": fy,
                        "vx": cos(a) * sp, "vy": sin(a) * sp - 80,
                        "age": 0.0, "life": randf_range(0.5, 0.9), "size": randf_range(1.6, 2.6),
                        "color": Color("#ffca6e") if randf() < 0.5 else Color("#ff9a4d"), "grav": 560.0, "glow": true,
                })
        # ابر غبار نرم
        for k in range(5):
                world.particles.append({
                        "x": TFTD.TOWER_X + randf_range(-64, 64), "y": fy - randf_range(4, 34),
                        "vx": randf_range(-46, 46), "vy": randf_range(-75, -22),
                        "age": 0.0, "life": randf_range(0.9, 1.5), "size": randf_range(9, 17),
                        "color": Color(0.675, 0.596, 0.478, 0.30), "grav": -10.0,
                })
        if world.audio != null:
                world.audio.cs_crack()

# ---------------- رندر overlay: نوار سینما + محو پایانی ----------------
func _draw() -> void:
        # v0.3.0 — نوارها/محو روی «قاب فعلی دوربین» می‌نشینند (view_origin از World)
        var vo: Vector2 = view_origin
        # نوارهای سینمایی مرجع (۴۲px بالا/پایین)
        draw_rect(Rect2(vo.x, vo.y, TFTD.W, 42), Color(0, 0, 0, 0.92))
        draw_rect(Rect2(vo.x, vo.y + TFTD.H - 42, TFTD.W, 42), Color(0, 0, 0, 0.92))
        # محو تیرهٔ پایان
        var fade := clampf((t - float(DF_T.fadeStart)) / float(DF_T.fadeDur), 0.0, 1.0)
        if fade > 0.0:
                draw_rect(Rect2(vo.x, vo.y, TFTD.W, TFTD.H), Color(0.031, 0.008, 0.016, fade))
