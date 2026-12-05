class_name Turret
extends Node2D
## برجک‌های دفاعی خودکار — بازسازی کامل drawTurret/updateTurrets/turretFire مرجع
## (خطوط ۳۰۵۷..۳۲۲۸، ۱۳۲۲..۱۴۲۰ و ۱۶۸۰..۱۷۳۵) برای هر شش نوع:
## gatling مسلسل | sniper تک‌تیرانداز | frost یخ‌زن | tesla تسلا | missile موشک‌انداز | flame شعله‌افکن

var type := "gatling"
var aim := 0.0
var cd := 0.0
var flash := 0.0
var recoil := 0.0
var spin := 0.0
var bob := 0.0
var world: Node = null
var anim_time := 0.0

func _init(ttype: String, x: float, y: float = -1.0) -> void:
        type = ttype
        position = Vector2(x, TFTD.GROUND_Y + 0.1 if y < 0.0 else y)

func def() -> Dictionary:
        return TFTD.TURRETS[type]

func setup_after_add() -> void:
        # اول رو به برج (مثل مرجع: خط ۱۲۹۲)
        aim = 0.0 if position.x < TFTD.TOWER_X else PI
        bob = randf_range(0.0, TAU)
        cd = 0.45

func tick(dt: float, zombies: Array) -> void:
        anim_time += dt
        cd = maxf(0.0, cd - dt)
        flash = maxf(0.0, flash - dt)
        recoil = maxf(0.0, recoil - dt * 5)
        var d := def()
        # نزدیک‌ترین زامبی زنده در برد (خط ۱۳۳۱)
        var best: Zombie = null
        var bd := INF
        for z in zombies:
                if z.dead:
                        continue
                var dist: float = absf(z.position.x - position.x)
                if dist <= float(d.range) and dist < bd:
                        bd = dist
                        best = z
        if best != null:
                var s: float = (best.radius / 15.0) * best.depth
                var want := atan2((best.position.y - 20.0 * s) - (position.y - float(d.h)), best.position.x - position.x)
                var diff := want - aim
                while diff > PI:
                        diff -= TAU
                while diff < -PI:
                        diff += TAU
                aim += diff * minf(1.0, dt * 8)
                # تسلا: تخلیهٔ فوریِ زنجیره‌ای؛ بقیه: شلیک گلوله (خط ۱۳۴۸)
                if type == "tesla":
                        if cd <= 0.0:
                                _tesla_discharge(zombies)
                elif cd <= 0.0 and absf(diff) < 0.35:
                        _fire(best)
        if type == "gatling":
                spin += dt * (16.0 if best != null else 3.0)
        queue_redraw()

# ---------- شلیک‌ها ----------
func _fire(z: Zombie) -> void:
        if world == null:
                return
        var d := def()
        var dmg: int = world.economy.turret_dmg(type)
        var rate: float = world.economy.turret_rate(type)
        var mx := position.x + cos(aim) * (float(d.len) + 4)
        var my := position.y - float(d.h) + sin(aim) * (float(d.len) + 4)
        if type == "flame":
                # رگبار شعله: دو گلولهٔ آتشین با پراکندگی زیاد (خط ۱۳۲۸)
                if world.audio != null:
                        world.audio.flame_shot()
                for k in range(2):
                        var a := aim + randf_range(-0.16, 0.16)
                        world.bullets.append({
                                "x": mx, "y": my,
                                "vx": cos(a) * float(d.spd), "vy": sin(a) * float(d.spd),
                                "dmg": dmg, "r": 5.5, "life": float(d.range) / float(d.spd) + 0.12,
                                "knock": float(d.knock), "dead": false,
                                "pellet": true, "tur": type, "flame": true,
                        })
                cd = rate
                flash = 0.06
                recoil = 0.5
                return
        var a2 := aim + randf_range(-0.03, 0.03)
        if world.audio != null:
                if type == "gatling":
                        world.audio.tur_shot()
                elif type == "sniper":
                        world.audio.sniper_shot()
                elif type == "missile":
                        world.audio.missile_shot()
                elif type == "frost":
                        world.audio.frost_shot()
        world.bullets.append({
                "x": mx, "y": my,
                "vx": cos(a2) * float(d.spd), "vy": sin(a2) * float(d.spd),
                "dmg": dmg,
                "r": 4.0 if type == "sniper" else (6.0 if type == "missile" else (4.5 if type == "frost" else 2.8)),
                "life": 1.4 if type == "sniper" else (2.2 if type == "missile" else 1.1),
                "knock": float(d.knock), "dead": false,
                "pellet": type == "gatling",
                "tur": type,
                "frost": type == "frost",
                "missile": type == "missile",
                "tracer": type == "sniper",
                "crit": type == "sniper" and randf() < float(d.get("crit", 0.0)),
        })
        cd = rate
        flash = 0.09 if type == "sniper" else (0.14 if type == "missile" else 0.07)
        recoil = 1.0
        if type == "gatling":
                world.spawn_particles(mx, my, 2, Color("#ffd88a"), {"speed": 70, "life": 0.12, "size": 1.6, "grav": 0, "dir": aim, "spread": 0.6})
        elif type == "sniper":
                world.shake = minf(5.0, world.shake + 1.2)
                world.spawn_particles(mx, my, 5, Color("#fff3c4"), {"speed": 160, "life": 0.22, "size": 2.2, "grav": 0, "dir": aim, "spread": 0.9})
        elif type == "missile":
                world.spawn_particles(mx, my, 8, Color("#ffb26e"), {"speed": 130, "life": 0.35, "size": 2.6, "grav": 0, "dir": aim, "spread": 0.8})
        elif type == "frost":
                world.spawn_particles(mx, my, 4, Color("#bfe6ff"), {"speed": 60, "life": 0.4, "size": 1.8, "grav": 60, "dir": aim, "spread": 1.2})

## تسلا: آذرخش زنجیره‌ای به chain هدف (خط ۱۶۸۴)
func _tesla_discharge(zombies: Array) -> void:
        if world == null:
                return
        var d := def()
        var dmg: int = world.economy.turret_dmg("tesla")
        var rate: float = world.economy.turret_rate("tesla")
        var px := position.x
        var py := position.y - float(d.h)
        var hit_set: Array = []
        var n := 0
        for link in range(int(d.chain)):
                var best: Zombie = null
                var bd := INF
                for z in zombies:
                        if z.dead or z in hit_set:
                                continue
                        var dist := Vector2(z.position.x - px, (z.position.y - 20.0) - py).length()
                        if dist < (float(d.range) if link == 0 else 190.0) and dist < bd:
                                bd = dist
                                best = z
                if best == null:
                        break
                hit_set.append(best)
                var ty := best.position.y - 22.0
                world.add_tesla_arc(px, py, best.position.x, ty)
                world.hit_zombie(best, dmg, best.position.x, ty, 1 if best.position.x >= position.x else -1, false, float(d.knock), "tesla")
                px = best.position.x
                py = ty
                n += 1
        if n > 0:
                cd = rate
                flash = 0.12
                recoil = 1.0
                world.shake = maxf(world.shake, 2.0)
                if world.audio != null:
                        world.audio.zap()

# ---------- رسم (پورت خطوط ۳۰۵۷..۳۲۲۸) ----------
func _draw() -> void:
        var d := def()
        var OUT := Color(0, 0, 0, 0.35)
        Gfx.ellipse_fill(self, 0, 2, 15, 4.5, Color(0, 0, 0, 0.35))
        if type == "gatling":
                _draw_gatling(d, OUT)
        elif type == "sniper":
                _draw_sniper(d)
        elif type == "tesla":
                _draw_tesla(d, OUT)
        elif type == "missile":
                _draw_missile(d)
        elif type == "flame":
                _draw_flame(d)
        else:
                _draw_frost(d, OUT)
        # پین‌های سطح ارتقای برجک‌ها (خط ۳۲۱۶)
        var lvl := 0
        if world != null:
                lvl = int(world.economy.upgrades.turretUp)
        for i in range(lvl):
                draw_colored_polygon(PackedVector2Array([
                        Vector2(-10 + i * 6, -30), Vector2(-7 + i * 6, -34), Vector2(-4 + i * 6, -30)]),
                        Color("#ffd873"))

func _draw_gatling(d: Dictionary, OUT: Color) -> void:
        Gfx.rr_fill(self, -17, -7, 14, 8, 3, Color("#6e6146"))
        Gfx.rr_fill(self, 4, -7, 14, 8, 3, Color("#6e6146"))
        draw_rect(Rect2(-17, -7, 14, 8), OUT, false, 1.0)
        draw_rect(Rect2(4, -7, 14, 8), OUT, false, 1.0)
        Gfx.rr_fill(self, -8, -17, 16, 12, 3, Color("#3a4150"))
        Gfx.rr_fill(self, 9, -13, 8, 6, 1.5, Color("#8a6f3a"))
        Gfx.dashed_line(self, Vector2(9, -12), Vector2(1, -16.5), Color("#c9a35a"), 1.6, 2.5, 2.0)
        var M := Gfx.mtx(Vector2(0, -float(d.h)), 0) * Gfx.mtx(Vector2.ZERO, aim) * Gfx.mtx(Vector2(-recoil * 2, 0), 0)
        draw_set_transform_matrix(M)
        draw_circle(Vector2.ZERO, 6.5, Color("#2b2f38"))
        for k in range(3):
                var off := sin(spin + k * 2.094) * 3.2
                draw_line(Vector2(2, off), Vector2(float(d.len), off), Color("#5d6575"), 3.0, true)
        for k in range(3):
                var off2 := sin(spin + k * 2.094) * 3.2
                draw_circle(Vector2(float(d.len), off2), 1.5, Color("#8b93a3"))
        if flash > 0:
                var a := flash / 0.07
                draw_circle(Vector2(float(d.len) + 3, 0), 5 * a + 2, Color(1, 0.863, 0.549, a))
        draw_set_transform_matrix(Transform2D())

func _draw_sniper(d: Dictionary) -> void:
        draw_line(Vector2(-4, -12), Vector2(-12, 0), Color("#4a3b28"), 3.0, true)
        draw_line(Vector2(4, -12), Vector2(12, 0), Color("#4a3b28"), 3.0, true)
        draw_line(Vector2(0, -13), Vector2(0, 1), Color("#4a3b28"), 3.0, true)
        var M := Gfx.mtx(Vector2(0, -float(d.h)), 0) * Gfx.mtx(Vector2.ZERO, aim) * Gfx.mtx(Vector2(-recoil * 4, 0), 0)
        draw_set_transform_matrix(M)
        Gfx.rr_fill(self, -7, -3.5, 14, 7, 2.5, Color("#334632"))
        draw_rect(Rect2(6, -1.6, float(d.len), 3.2), Color("#20262b"))
        draw_rect(Rect2(6 + float(d.len) - 4, -2.4, 4, 4.8), Color("#454b57"))
        Gfx.rr_fill(self, 0, -6.5, 7, 4, 1.5, Color("#141a20"))
        draw_circle(Vector2(3.5, -4.5), 1.3, Color(0.549, 0.863, 1.0, 0.75))
        if flash > 0:
                var a := flash / 0.09
                draw_circle(Vector2(float(d.len) + 8, 0), 8 * a + 3, Color(1, 0.922, 0.667, a))
        draw_set_transform_matrix(Transform2D())

func _draw_tesla(d: Dictionary, OUT: Color) -> void:
        Gfx.rr_fill(self, -11, -12, 22, 13, 3, Color("#2c3440"))
        draw_rect(Rect2(-11, -12, 22, 13), OUT, false, 1.0)
        for k in range(5):
                draw_line(Vector2(-8, -14 - k * 3.4), Vector2(8, -14 - k * 3.4), Color("#b0793c"), 2.6, true)
        var bob2 := sin(anim_time * 3.2 + bob) * 2.4
        draw_set_transform_matrix(Gfx.mtx(Vector2(0, -float(d.h) - 4 + bob2), 0))
        var glow_a := 0.6 if flash <= 0 else 0.9
        draw_circle(Vector2.ZERO, 17, Color(0.753, 0.302, 1.0, glow_a * 0.35))
        draw_circle(Vector2.ZERO, 10, Color(0.753, 0.302, 1.0, glow_a * 0.22))
        draw_circle(Vector2.ZERO, 6.4, Color("#f3d9ff") if flash > 0 else Color("#b46ae8"))
        draw_circle(Vector2.ZERO, 2.8, Color("#e8c3ff"))
        draw_set_transform_matrix(Transform2D())
        draw_line(Vector2(-10, -12), Vector2(-13, -float(d.h) - 8), Color("#5d6a7a"), 2.0, true)
        draw_line(Vector2(10, -12), Vector2(13, -float(d.h) - 8), Color("#5d6a7a"), 2.0, true)

func _draw_missile(d: Dictionary) -> void:
        Gfx.rr_fill(self, -13, -16, 26, 15, 4, Color("#3a4150"))
        Gfx.rr_fill(self, -13, -16, 26, 5, 3, Color("#565f6e"))
        draw_rect(Rect2(-13, -8, 26, 3), Color("#e8b54a"))
        var M := Gfx.mtx(Vector2(0, -float(d.h) - 2), 0) * Gfx.mtx(Vector2.ZERO, aim) * Gfx.mtx(Vector2(-recoil * 3, 0), 0)
        draw_set_transform_matrix(M)
        Gfx.rr_fill(self, -4, -8.5, 22, 7.5, 3, Color("#2b2f38"))
        Gfx.rr_fill(self, -4, 1, 22, 7.5, 3, Color("#2b2f38"))
        Gfx.rr_fill(self, 12, -7.4, 10, 5.2, 2, Color("#c9542e"))
        draw_circle(Vector2(21, -4.8), 1.8, Color("#ffd873"))
        if flash > 0:
                var a := flash / 0.14
                draw_circle(Vector2(float(d.len) + 8, -4.8), 9 * a + 3, Color(1, 0.667, 0.353, a))
                draw_circle(Vector2(float(d.len) + 8, 4.8), 7 * a + 2, Color(1, 0.667, 0.353, a * 0.8))
        draw_set_transform_matrix(Transform2D())

func _draw_flame(d: Dictionary) -> void:
        Gfx.rr_fill(self, -10, -14, 20, 12, 5, Color("#6e2a22"))
        Gfx.rr_fill(self, -10, -14, 20, 4, 3, Color("#8a3a2c"))
        Gfx.rr_stroke(self, -10, -14, 20, 12, 5, Color("#e8b54a"), 1.4)
        var M := Gfx.mtx(Vector2(0, -float(d.h)), 0) * Gfx.mtx(Vector2.ZERO, aim) * Gfx.mtx(Vector2(-recoil * 1.4, 0), 0)
        draw_set_transform_matrix(M)
        draw_line(Vector2(2, 0), Vector2(float(d.len), 0), Color("#4a4436"), 5.0, true)
        draw_circle(Vector2(float(d.len), 0), 3.4, Color("#2c2620"))
        var fp := 0.6 + 0.4 * sin(anim_time * 12)
        draw_circle(Vector2(float(d.len) + 2.6, 0), 2.6 * fp + 1, Color(1, 0.667, 0.275, fp))
        if flash > 0:
                var a := flash / 0.06
                draw_circle(Vector2(float(d.len) + 4, 0), 16, Color(1, 0.784, 0.353, 0.8 * a))
                draw_circle(Vector2(float(d.len) + 4, 0), 9, Color(1, 0.55, 0.25, 0.5 * a))
        draw_set_transform_matrix(Transform2D())

func _draw_frost(d: Dictionary, OUT: Color) -> void:
        Gfx.rr_fill(self, -11, -10, 22, 11, 3, Color("#3f4a5e"))
        draw_rect(Rect2(-11, -10, 22, 11), OUT, false, 1.0)
        Gfx.rr_fill(self, -11, -10, 22, 3, 2, Color(0.627, 0.784, 0.941, 0.25))
        var bob2 := sin(anim_time * 2.6 + bob) * 2.2
        draw_set_transform_matrix(Gfx.mtx(Vector2(0, -float(d.h) + bob2), 0))
        draw_circle(Vector2.ZERO, 16, Color(0.549, 0.843, 1.0, 0.28))
        draw_circle(Vector2.ZERO, 10, Color(0.549, 0.843, 1.0, 0.16))
        var crystal := Color("#eaf8ff") if flash > 0 else Color("#9fdcff")
        draw_colored_polygon(PackedVector2Array([
                Vector2(0, -9), Vector2(6, 0), Vector2(0, 9), Vector2(-6, 0)]), crystal)
        var pts := PackedVector2Array([Vector2(0, -9), Vector2(6, 0), Vector2(0, 9), Vector2(-6, 0), Vector2(0, -9)])
        draw_polyline(pts, Color(0.235, 0.471, 0.667, 0.8), 1.2, true)
        draw_set_transform_matrix(Transform2D())
