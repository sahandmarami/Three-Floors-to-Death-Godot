class_name Zombie
extends Node2D
## زامبی — بازسازی ظاهر و رفتار از کد اصلی مرجع (خطوط ۸۴۸، ۱۰۴۸، ۳۷۶۰، ۳۸۹۳، ۴۱۷۴)
## بدنه کاملاً برداری (پایهٔ Canvas) با همان آناتومی مفصلی: ران/ساق/زانو، بازوی دوبندی،
## فک، حفرهٔ چشم، پیراهن پاره با دنده، کلاه‌خود تانک، موهاک سریع‌ها.
## boss در فاز ۱ تولید نمی‌شود ولی مسیر رسمش حفظ شده (قرارداد کاربر: باس بعداً).

var type := "normal"
var dir := 1
var hp := 10.0
var max_hp := 10.0
var speed := 20.0
var radius := 15.0
var bite_int := 1.0
var bite_timer := 0.5
var dmg := 5
var walk_phase := 0.0
var attack_anim := 0.0
var attacking := false
var attack_side := 0
var lane := 0
var depth := 1.0
var stagger := 0.0
var chill := 0.0
var burn := 0.0                   # ثانیهٔ باقی‌ماندهٔ آتش‌گیرندگی شعله‌افکن (خط ۲۰٫۰)
var hit_flash := 0.0
var dead := false
var death_t := 0.0
var killed_by := ""
var y_jit := 0.0
var listen_t := 0.0                # مکثِ گله (شب ۲ مرجع) — ایستادن و گوش‌سپردن

var world: Node = null          # صاحب بازی — برای آسیب برج/ذرات
var dayness := 0.0              # برای برق مهتاب
var freeze_active := false      # قدرت انجماد فعال؟
var target_player := false      # هدف فعلی: بازیکن؟ (وگرنه ساختمان — فقط با اسلات)
var target_cd := 0.0            # v0.3.2 بخش ۶ — ضد تغییر هدف هر فریم (هیسترزیس زمانی)
var shot_aggro := 0.0           # v0.3.2 بخش ۶ — ثانیه‌های اعتبار «تازه به او شلیک شده»

static var _pal := {}

# ---------- ساخت ----------
static func make(ztype: String, wave: int, ch: Dictionary, w: Node) -> Zombie:
        var T: Dictionary = TFTD.ZTYPES[ztype]
        var wv := world_wv_eff(wave, ch)
        var z := Zombie.new()
        z.type = ztype
        var side := -1 if randf() < 0.5 else 1
        # v0.3.0 — ورود از دو سر دنیای کشیده (خارج از قاب دوربین؛ دوربین با آرش حرکت می‌کند)
        z.position = Vector2(-30.0 if side < 0 else TFTD.WORLD_W + 30.0, TFTD.GROUND_Y + randf_range(-3, 3))
        z.y_jit = randf_range(-3, 3)
        z.dir = 1 if side < 0 else -1
        var hpv := maxf(1.0, roundf((T.hpBase + T.hpWave * wv) * (1.0 if ztype == "boss" else ch.mulHp)))
        z.hp = hpv
        z.max_hp = hpv
        z.speed = (T.spdBase + T.spdWave * wv) * ch.mulSpd * randf_range(0.85, 1.15)
        # v0.3.1 بخش ۵ — اندازهٔ ظاهری/برخورد زامبی +۱۵٪ (ضریب بالانس متمرکز)
        # شعاع هم مقیاس رسم است و هم محدودهٔ برخورد → هر دو هم‌زمان درست می‌شوند؛
        # مبدأ بدن روی «کف پا» است → پاها روی زمین می‌مانند (بدون فرو رفتن/سر خوردن)
        z.radius = float(T.r) * float(TFTD.BALANCE.zombie_scale)
        z.bite_int = T.bite
        z.bite_timer = randf_range(0.2, 0.6)
        z.dmg = T.dmg
        z.walk_phase = randf() * PI * 2
        z.world = w
        return z

## مقیاس سختی ۱..۸ درون فصل (خط ۶۳۶۲)
static func world_wv_eff(w: int, ch_def: Dictionary) -> float:
        var ch := wave_chapter(w)
        var wv := wave_in_chapter(w)
        var n := int(TFTD.WAVES_CH[clampi(ch, 1, 4) - 1])
        return 1.0 if n <= 1 else 1.0 + (wv - 1) * 7.0 / (n - 1)

static func wave_chapter(w: int) -> int:
        var acc := 0
        for c in range(4):
                acc += int(TFTD.WAVES_CH[c])
                if w <= acc:
                        return c + 1
        return 4

static func wave_in_chapter(w: int) -> int:
        var acc := 0
        for c in range(4):
                var n := int(TFTD.WAVES_CH[c])
                if w <= acc + n:
                        return w - acc
                acc += n
        return 1

# ---------- رفتار (هم‌ارز بدنهٔ حلقهٔ updateZombies — خط ۱۰۵۹) ----------
func tick(dt: float, tower_x: float, base_half: float, rank_side: int) -> void:
        if dead:
                death_t += dt
                return
        hit_flash = maxf(0.0, hit_flash - dt)
        stagger = maxf(0.0, stagger - dt)
        chill = maxf(0.0, chill - dt)

        # مکثِ گله (شب ۲ مرجع) — می‌ایستد، سر می‌چرخد؛ نه راه می‌رود نه گاز می‌گیرد
        if listen_t > 0.0:
                listen_t -= dt
                walk_phase += dt * 0.55                      # تکانِ خیلی ملایم در جا
                var y_t0 := TFTD.GROUND_Y - lane * 9 + y_jit
                position.y += (y_t0 - position.y) * minf(1.0, dt * 6)
                return

        # آتش‌گیرندگی برجک شعله‌افکن: دمیج پیوسته + شعله روی بدن (خط ۱۰۶۶)
        if burn > 0.0:
                burn -= dt
                hp -= float(TFTD.TURRETS.flame.burnDps) * dt
                if world != null and randf() < dt * 14.0:
                        world.spawn_particles(
                                position.x + randf_range(-8, 8), position.y - randf_range(10, 38),
                                1, Color(1, 0.588, 0.235, 0.9) if randf() < 0.5 else Color(1, 0.353, 0.157, 0.8),
                                {"speed": 12, "life": randf_range(0.3, 0.55), "size": randf_range(1.8, 3.0),
                                        "grav": -60, "glow": true, "vxf": randf_range(-7, 7), "vyf": -randf_range(26, 44)})
                if hp <= 0:
                        if world != null:
                                world.kill_zombie(self)
                        return

        var side := -1 if position.x < tower_x else 1
        var ln := lane if attacking else mini(rank_side, 4)
        var stop := base_half + radius * 0.55 + ln * 15.0

        var slow := 0.32 if freeze_active else 1.0
        var spd := speed * slow * (0.55 if chill > 0 else 1.0) * (0.25 if stagger > 0 else 1.0)

        # ---- v0.3.2 بخش ۶ — هدف‌گذاری سه‌حالته: پیش‌فرض = ساختمان ----
        # حالت ۱: به‌صورت پیش‌فرض همه زامبی‌ها ساختمان را هدف می‌گیرند و به آن آسیب می‌زنند
        # حالت ۲: فقط اگر آرش نزدیک باشد/به آن شلیک کرده باشد و «اسلات تعقیب» آزاد باشد،
        #          موقتاً هدفش به آرش تغییر می‌کند — سقف هم‌زمان: BALANCE.zombie_chase_max
        # حالت ۳: خروج آرش از محدودهٔ رهاکردن = بازگشت به ساختمان
        # تغییر هدف فقط با فاصلهٔ زمانی zombie_target_cd — هیچ هدفی هر فریم عوض نمی‌شود
        target_cd = maxf(0.0, target_cd - dt)
        shot_aggro = maxf(0.0, shot_aggro - dt)
        var px := INF
        var p_alive := false
        # v0.3.4 §3 — آرش داخل پناهگاه امن برای زامبی‌ها «نامرئی» است:
        # همه به ساختمان حمله می‌کنند؛ فقط پس از خروج (یا نقض امنیت) دیده می‌شود
        var sheltered: bool = world != null and world.shelter_state == "in" and world.shelter_safe()
        if world != null and world.player != null and world.can_play() \
                        and not world.player.on_roof and not world.player.downed and not sheltered:
                px = world.player.position.x
                p_alive = float(world.player_hp) > 0.0
        if p_alive:
                var pd := absf(px - position.x)
                var aggro := float(TFTD.BALANCE.zombie_aggro)
                var drop := float(TFTD.BALANCE.zombie_aggro_drop)
                if target_player:
                        # صاحب اسلات — تا وقتی آرش از محدودهٔ رهاکردن خارج نشده پایدار می‌ماند
                        if pd > drop:
                                target_player = false
                                world.chase_release(self)
                                target_cd = float(TFTD.BALANCE.zombie_target_cd)
                elif target_cd <= 0.0:
                        # درخواست اسلات: آرش در شعاع نزدیکی، یا تازه به این زامبی شلیک شده
                        if world.chase_request(self, pd, shot_aggro > 0.0):
                                target_player = true
                # اگر اسلات رد شد → مأموریت ساختمان ادامه دارد (رفتار پیش‌فرض)
        elif target_player:
                # آرش روی بام/ازپاافتاده/ناموجود → همه به ساختمان برمی‌گردند
                target_player = false
                world.chase_release(self)
                target_cd = float(TFTD.BALANCE.zombie_target_cd)

        var tx2 := tower_x if not target_player else px
        var stop2 := stop if not target_player else radius + float(TFTD.BALANCE.player_bite_range)
        var dx2 := tx2 - position.x
        if absf(dx2) > stop2:
                attacking = false
                lane = mini(rank_side, 4)
                position.x += signf(dx2) * spd * dt
                walk_phase += dt * (4.0 + spd * 0.06)
                # غبار گام‌ها (خط ۱۱۱۳)
                if world != null and randf() < dt * 2.2:
                        world.spawn_particles(position.x - dir * 7, position.y + 1, 1, Color(0.376, 0.329, 0.227, 0.45),
                                {"speed": 12, "life": 0.34, "size": 1.6, "grav": 60, "vxf": -dir * randf_range(5, 15), "vyf": randf_range(-20, -7)})
        else:
                attacking = true
                dir = 1 if dx2 >= 0.0 else -1     # رو به هدف واقعی (برج یا آرش)
                attack_side = -1 if position.x < tower_x else 1
                attack_anim += dt * 5
                bite_timer -= dt
                if bite_timer <= 0.0:
                        bite_timer = bite_int
                        if world != null:
                                if target_player:
                                        world.damage_player(dmg, position.x)
                                else:
                                        world.damage_tower(dmg, position.x)

        var y_target := TFTD.GROUND_Y - lane * 9 + y_jit
        position.y += (y_target - position.y) * minf(1.0, dt * 6)
        depth = 1.0 - lane * 0.07

func hp_ratio() -> float:
        return clampf(hp / max_hp, 0, 1)

# ---------- پالت (خط ۳۸۵۸) ----------
static func pal(ztype: String, flash: bool) -> Dictionary:
        var key := ztype + ("F" if flash else "N")
        if _pal.has(key):
                return _pal[key]
        var p := {}
        if flash:
                p = {
                        "skin": Color("#e9f7d8"), "skinD": Color("#cfe6b8"), "skinL": Color("#ffffff"),
                        "shirt": Color("#b9cbe0"), "shirtD": Color("#9db4cc"), "shirtL": Color("#eef4fb"),
                        "pants": Color("#7d8aa3"), "pantsD": Color("#5d6a80"),
                        "gore": Color("#e5b0a8"), "goreD": Color("#c98a80"), "hair": Color("#93a89e"),
                }
        else:
                var T: Dictionary = TFTD.ZTYPES[ztype]
                var skin := Color(T.skin)
                var shirt := Color(T.shirt)
                var pants := Color(T.pants)
                p = {
                        "skin": skin, "skinD": Gfx.shade(skin, 0.58), "skinL": Gfx.shade(skin, 1.34),
                        "shirt": shirt, "shirtD": Gfx.shade(shirt, 0.58), "shirtL": Gfx.shade(shirt, 1.38),
                        "pants": pants, "pantsD": Gfx.shade(pants, 0.55),
                        "gore": Color("#5e1420") if ztype == "boss" else Color("#6e1616"),
                        "goreD": Color("#400a0a"),
                        "hair": Color("#2e2312") if ztype == "fast" else Color("#232b1a"),
                }
        _pal[key] = p
        return p

## کجی/خیز مشترک بدنه (خط ۳۸۸۶)
func z_lean() -> float:
        if dead:
                return 0.0
        var a := -0.15 if type == "fast" else (0.02 if type == "tank" else (0.05 if type == "boss" else 0.045))
        if attacking:
                a += 0.09 + sin(attack_anim) * 0.05
        return a

# ---------- رسم ----------
func _draw() -> void:
        var s := (radius / 15.0) * depth
        var flash := hit_flash > 0.0
        var P := pal(type, flash)
        var OUT := Color(0.031, 0.047, 0.078, 0.5)

        # سایه روی زمین (خط ۳۷۶۸)
        var sh_w := (17.0 if type == "boss" else (15.0 if type == "tank" else 12.5)) * s
        Gfx.ellipse_fill(self, 0, 2, sh_w, 4.0 * s, Color(0, 0, 0, 0.35))

        # زنجیرهٔ تبدیل: جابه‌جا + شیرجهٔ حمله + مرگ + آینه/مقیاس + خیز
        # (نود در مختصات صحنه قرار دارد؛ بدنه در مختصات لوکال رسم می‌شود)
        var lunge := sin(attack_anim) * 3.5 if attacking else 0.0
        var M := Gfx.mtx(Vector2(dir * lunge, 0), 0, 1, 1)
        if dead:
                # v0.3.2 بخش ۸ — افکت مرگ کوتاه: سقوط + محو با نرخ BALANCE.corpse_fade؛
                # بعد از آن نمونه کامل حذف می‌شود (بدون جسد نیمه‌شفافِ معلق روی زمین)
                var t := clampf(death_t / float(TFTD.BALANCE.corpse_fade), 0, 1)
                modulate = Color(1, 1, 1, 1.0 - t)
                M = M * Gfx.mtx(Vector2.ZERO, -dir * t * 1.5) * Gfx.mtx(Vector2(0, t * 7), 0)
        else:
                modulate = Color(1, 1, 1, 1)
        M = M * Gfx.mtx(Vector2.ZERO, 0, dir * s, s)
        var lean := z_lean()
        M = M * Gfx.mtx(Vector2.ZERO, lean)
        draw_set_transform_matrix(M)

        var bulk := 1.5 if type == "boss" else (1.28 if type == "tank" else (0.88 if type == "fast" else 1.0))
        var thick := 1.26 if bulk > 1.15 else 1.0
        var atk := attacking
        var walk := sin(walk_phase)
        var bob := sin(attack_anim) * 1.5 if atk else absf(walk) * 1.2

        _draw_body(P, OUT, bulk, thick, atk, walk, bob)
        _draw_fx(P, bulk, thick, atk, bob)

        draw_set_transform_matrix(Transform2D())

        # لایهٔ یخ (خط ۳۸۲۲ و ۳۸۳۰)
        if not dead and freeze_active:
                draw_circle(Vector2(0, -50.0 * 0.45 * s), 14.0 * s + 3, Color(0.647, 0.847, 1.0, 0.28))
        if not dead and chill > 0:
                draw_circle(Vector2(0, -50.0 * 0.45 * s), 14.0 * s + 3, Color(0.647, 0.847, 1.0, minf(0.30, 0.12 + chill * 0.09)))

        # نوار جون (خط ۳۸۴۰) — باس مستثنی
        if not dead and type != "boss" and hp < max_hp - 0.001:
                var w2 := maxf(26.0, 30.0 * s)
                var by := -50.0 * s - 8
                var r2 := hp_ratio()
                Gfx.rr_fill(self, -w2 / 2, by, w2, 4.5, 2, Color(0, 0, 0, 0.55))
                var fill := Color(0.435, 0.808, 0.384) if r2 > 0.5 else (Color(0.906, 0.71, 0.227) if r2 > 0.25 else Color(0.878, 0.294, 0.227))
                draw_rect(Rect2(-w2 / 2 + 0.75, by + 0.75, (w2 - 1.5) * r2, 3), fill)

func _segment_poly(center: Vector2, r: float, a0: float, a1: float, n := 12) -> PackedVector2Array:
        var pts := PackedVector2Array()
        for i in range(n + 1):
                var a := a0 + (a1 - a0) * float(i) / float(n)
                pts.append(center + Vector2(cos(a), sin(a)) * r)
        return pts

func _draw_body(P: Dictionary, OUT: Color, bulk: float, thick: float, atk: bool, walk: float, bob: float) -> void:
        # خط‌های سرعت پشت سریع‌ها (خط ۳۹۰۹)
        if type == "fast" and not dead:
                var sl := PackedVector2Array()
                for i in range(3):
                        var yy := -23.0 + i * 6.0
                        var xx := -11.0 - i * 3.0
                        sl.append(Vector2(xx, yy))
                        sl.append(Vector2(xx - 8, yy))
                draw_multiline(sl, Color(0.863, 0.745, 0.471, 0.34), 1.4, true)

        # شنل پادشاه (خط ۳۹۲۰)
        if type == "boss":
                var flap := sin(walk_phase) * 2.6
                var cape := Color("#8d2740") if hit_flash > 0 else Color("#41101c")
                var cp := PackedVector2Array()
                cp.append(Vector2(-5, -29 + bob * 0.4))
                cp.append_array(Gfx.qpts(Vector2(-5, -29 + bob * 0.4), Vector2(-13 - flap, -21), Vector2(-11.5 - flap * 1.5, -5 + bob * 0.3), 8))
                cp.append_array(Gfx.qpts(Vector2(-11.5 - flap * 1.5, -5 + bob * 0.3), Vector2(-6.5 - flap * 0.5, -9), Vector2(-1.5, -13), 8))
                draw_colored_polygon(cp, cape)
                draw_polyline(cp + PackedVector2Array([cp[0]]), OUT, 1.0, true)

        # ---- پاها (خط ۳۹۳۱) ----
        var stride := 8.5 if type == "fast" else 6.2
        for side: int in [-1, 1]:
                var ph := walk_phase + (PI if side < 0 else 0.0)
                var sw := 0.5 if atk else sin(ph)
                var lift := 0.0 if atk else maxf(0.0, cos(ph)) * 2.7
                var hx := side * (2.3 * bulk + (1.3 if bulk > 1.15 else 0.0))
                var hy := -13.5
                var fx := hx + sw * stride * (0.85 if side < 0 else 1.0) + (2.5 if atk else 0.0)
                var fy := -1.7 - lift
                var kx := (hx + fx) / 2.0 + 1.7 * bulk
                var ky := (hy + fy) / 2.0 - 0.7
                var wT := 4.6 * thick * (0.92 if side < 0 else 1.0)
                var wS := 3.5 * thick * (0.86 if side < 0 else 1.0)
                draw_polyline(PackedVector2Array([Vector2(hx, hy), Vector2(kx, ky), Vector2(fx, fy - 1.2)]), OUT, wT + 1.7, true)
                draw_polyline(PackedVector2Array([Vector2(hx, hy), Vector2(kx, ky)]), P.pantsD if side < 0 else P.pants, wT, true)
                draw_polyline(PackedVector2Array([Vector2(kx, ky), Vector2(fx, fy)]), P.pantsD, wS, true)
                Gfx.rr_fill(self, fx - 1.6, fy - 1.7, 6.2 * thick, 3, 1.4, P.pantsD)
                Gfx.rr_stroke(self, fx - 1.6, fy - 1.7, 6.2 * thick, 3, 1.4, OUT, 0.8)

        # ---- بازوی دور (خط ۳۹۵۴) ----
        var swF := sin(attack_anim) * 3.0 if atk else sin(walk_phase * 0.5) * 1.8
        var asx := -5.5 * bulk
        var asy := -26.0 + bob * 0.4
        var aex := -1.5
        var aey := -21.0 + swF * 0.5 + bob * 0.4
        var awx := 6.5
        var awy := -19.2 + swF + bob * 0.4
        draw_polyline(PackedVector2Array([Vector2(asx, asy), Vector2(aex, aey), Vector2(awx, awy)]), OUT, 4.3 * thick + 1.6, true)
        draw_polyline(PackedVector2Array([Vector2(asx, asy), Vector2(aex, aey)]), P.skinD, 4.3 * thick, true)
        draw_polyline(PackedVector2Array([Vector2(aex, aey), Vector2(awx, awy)]), P.skinD, 3.5 * thick, true)
        draw_circle(Vector2(awx, awy), 2.6, P.skinD)

        # ---- تنه (خط ۳۹۶۹) ----
        var tw := 9.0 * bulk
        var ty := -31.0 + bob * 0.4
        Gfx.rr_fill(self, -tw, ty, tw * 2, 19.5, 4.5, P.shirt)
        # سایه‌روشن دو نیمه (جایگزین گرادیان)
        draw_rect(Rect2(-tw + 1, ty + 1, tw - 1, 19.5 - 2), Color(1, 1, 1, 0.10))
        draw_rect(Rect2(tw * 0.35, ty + 1, tw * 0.62, 19.5 - 2), Color(0, 0, 0, 0.30))
        Gfx.rr_stroke(self, -tw, ty, tw * 2, 19.5, 4.5, OUT, 1.1)
        # برق سرد لبهٔ شونه
        var shine := Gfx.qpts(Vector2(-tw + 2, ty + 1.6), Vector2(0, ty - 0.6), Vector2(tw - 2, ty + 1.6), 8)
        draw_polyline(shine, Color(0.647, 0.784, 1.0, 0.16), 1.2, true)
        # کمربند + سگک
        draw_rect(Rect2(-tw + 0.5, ty + 16.6, tw * 2 - 1, 2.6), P.pantsD)
        draw_rect(Rect2(-1.5, ty + 16.6, 3, 2.6), P.shirtL)
        # پارگی سینه + دنده‌ها
        Gfx.ellipse_fill(self, tw * 0.45, ty + 7.5, tw * 0.42, 4.4, Color(0.039, 0.039, 0.031, 0.55), -0.08)
        for i in range(3):
                var ry := ty + 4.9 + i * 2.5
                var rib := Gfx.qpts(Vector2(tw * 0.2, ry), Vector2(tw * 0.55, ry - 0.5), Vector2(tw * 0.78, ry + 1.1), 6)
                draw_polyline(rib, P.skin, 1.4, true)
        # لبهٔ پارهٔ دامن پیراهن — دندانه‌های یک‌طرفه (چپ→راست) تا چندضلعی خودمتقاطع نشود
        var hem := PackedVector2Array()
        var teeth := 8
        for i in range(teeth):
                var hx := -tw + 1.0 + (tw * 2 - 2.0) * float(i) / float(teeth - 1)
                hem.append(Vector2(hx, ty + 19.5 if i % 2 == 0 else ty + 16.8))
        hem.append(Vector2(tw - 1, ty + 19.5))
        draw_colored_polygon(hem, P.shirtD)
        # زخم لای بدن
        Gfx.ellipse_fill(self, -tw * 0.45, ty + 8.5, 2.5, 1.8, P.gore, 0.4)
        draw_circle(Vector2(-tw * 0.45, ty + 8.5), 1, P.goreD)

        # ---- زرهٔ شونه: تانک/پادشاه (خط ۴۰۱۱) ----
        if type == "tank" or type == "boss":
                for side: int in [-1, 1]:
                        var ax := side * (tw - 1.2)
                        var ay := ty + 2
                        Gfx.rr_fill(self, ax - 4.6, ay - 2.6, 9.2, 7, 2, Color("#3f151d") if type == "boss" else Color("#39364a"))
                        Gfx.rr_stroke(self, ax - 4.6, ay - 2.6, 9.2, 7, 2, OUT, 0.9)
                        draw_rect(Rect2(ax - 3.6, ay - 1.9, 7.2, 1.1), Color(1, 1, 1, 0.24))
                        if type == "boss":
                                draw_colored_polygon(PackedVector2Array([
                                        Vector2(ax - 2.4, ay - 2.6), Vector2(ax + side * 2.2, ay - 8.6), Vector2(ax + 2.4, ay - 2.6)]),
                                        Color("#e3a8f2") if hit_flash > 0 else Color("#c44dff"))
                        else:
                                draw_circle(Vector2(ax - 2.4, ay + 1.3), 0.6, Color(0.902, 0.922, 0.98, 0.55))
                                draw_circle(Vector2(ax + 2.4, ay + 1.3), 0.6, Color(0.902, 0.922, 0.98, 0.55))

        # ---- بازوی نزدیک (خط ۴۰۳۳) ----
        var armSw := sin(attack_anim) * 4.5 if atk else sin(walk_phase * 0.5) * 2.0
        var nsx := 5.5 * bulk
        var nsy := -27.0 + bob * 0.4
        var nex := 9.5 + bulk * 1.4
        var ney := -24.0 + armSw * 0.6 + bob * 0.4
        var nwx := 14.5 + (sin(attack_anim) * 2.0 if atk else 0.0)
        var nwy := -22.6 + armSw + bob * 0.4
        draw_polyline(PackedVector2Array([Vector2(nsx, nsy - 1.2), Vector2((nsx + nex) / 2, (nsy + ney) / 2)]), OUT, 6.6 * thick, true)
        draw_polyline(PackedVector2Array([Vector2(nsx, nsy - 1.2), Vector2((nsx + nex) / 2, (nsy + ney) / 2)]), P.shirt, 5.0 * thick, true)
        draw_polyline(PackedVector2Array([Vector2(nex, ney), Vector2(nwx, nwy)]), OUT, 4.2 * thick + 1.5, true)
        draw_polyline(PackedVector2Array([Vector2(nex, ney), Vector2(nwx, nwy)]), P.skin, 3.7 * thick, true)
        draw_circle(Vector2(nwx, nwy), 2.9, P.skin)
        draw_arc(Vector2(nwx, nwy), 2.9, 0, TAU, 16, OUT, 0.8, true)
        var claws := PackedVector2Array([
                Vector2(nwx + 1.4, nwy - 1.9), Vector2(nwx + 4, nwy - 2.7),
                Vector2(nwx + 2.2, nwy - 0.2), Vector2(nwx + 4.9, nwy - 0.5),
                Vector2(nwx + 1.4, nwy + 1.6), Vector2(nwx + 3.8, nwy + 2.2)])
        draw_multiline(claws, P.skinD, 1.2, true)

        # ---- سر و صورت (خط ۴۰۶۰) — مرکز (۳، -۳۶) ----
        var hy := -36.0 + bob * 0.5
        draw_rect(Rect2(0.8, hy + 5.4, 4.6, 4.2), P.skinD)
        # مو
        if type != "tank":
                var seg := _segment_poly(Vector2(3, hy), 7.1, PI * 0.62, PI * 1.78, 14)
                draw_colored_polygon(seg, P.hair)
                var spikes := []
                if type == "fast":
                        spikes = [[205, 6.5, 13], [240, 6.6, 14.5], [275, 6.6, 14.5], [310, 6.5, 12.5]]
                elif type == "boss":
                        spikes = [[125, 6.5, 11], [160, 6.6, 14], [200, 6.6, 13.5], [240, 6.5, 12], [280, 6.4, 11], [315, 6, 9]]
                else:
                        spikes = [[130, 6.3, 10], [172, 6.5, 11.3], [218, 6.5, 11.5], [262, 6.4, 11.8], [304, 6.2, 9.6]]
                for sp in spikes:
                        var A: float = deg_to_rad(sp[0])
                        var rb: float = sp[1]
                        var rt: float = sp[2]
                        draw_colored_polygon(PackedVector2Array([
                                Vector2(3, hy) + Vector2(cos(A - 0.17), sin(A - 0.17)) * rb,
                                Vector2(3, hy) + Vector2(cos(A), sin(A)) * rt,
                                Vector2(3, hy) + Vector2(cos(A + 0.17), sin(A + 0.17)) * rb]), P.hair)
        # جمجمه + سایه‌روشن حجمی (جایگزین گرادیان شعاعی)
        draw_circle(Vector2(3, hy), 7, P.skin)
        draw_circle(Vector2(1.6, hy - 1.6), 4.2, Color(P.skinL.r, P.skinL.g, P.skinL.b, 0.4))
        draw_arc(Vector2(3, hy), 6.4, 0.1, PI * 0.9, 14, Color(P.skinD.r, P.skinD.g, P.skinD.b, 0.45), 2.2, true)
        draw_arc(Vector2(3, hy), 7, 0, TAU, 20, OUT, 1.1, true)
        draw_arc(Vector2(3, hy), 7.9, PI * 1.04, PI * 1.6, 12, Color(0.647, 0.784, 1.0, 0.18), 1.3, true)
        # فک + سایهٔ زیرش
        Gfx.rr_fill(self, 1.2, hy + 3.1, 7.4, 4.6, 2.2, P.skin)
        Gfx.rr_fill(self, 1.2, hy + 5.6, 7.4, 2.1, 1.8, Color(0, 0, 0, 0.22))
        # دهان
        if atk or type == "boss":
                Gfx.ellipse_fill(self, 4.9, hy + 4.6, 2.7, 2.0, Color(0.11, 0.059, 0.051))
                draw_rect(Rect2(3.6, hy + 3.1, 1.1, 1.5), Color(0.925, 0.91, 0.831))
                draw_rect(Rect2(5.6, hy + 3.3, 1, 1.4), Color(0.925, 0.91, 0.831))
                draw_rect(Rect2(4.6, hy + 5.4, 0.9, 1.2), Color(0.925, 0.91, 0.831))
        else:
                var mouth := Gfx.qpts(Vector2(3.2, hy + 4.9), Vector2(5.4, hy + 5.6), Vector2(7.4, hy + 4.7), 6)
                draw_polyline(mouth, Color(0.078, 0.055, 0.039, 0.7), 1.0, true)
                draw_rect(Rect2(4.1, hy + 4.55, 0.9, 1.1), Color(0.91, 0.894, 0.816, 0.85))
                draw_rect(Rect2(5.9, hy + 4.75, 0.8, 1), Color(0.91, 0.894, 0.816, 0.85))
        # حفره‌های چشم
        Gfx.ellipse_fill(self, 5.5, hy - 1, 2.3, 1.9, Color(0.047, 0.063, 0.039, 0.85))
        Gfx.ellipse_fill(self, 8.8, hy - 1.5, 2.3, 1.9, Color(0.047, 0.063, 0.039, 0.85))
        # ابروها
        draw_multiline(PackedVector2Array([
                Vector2(3.9, hy - 3.3), Vector2(6.9, hy - 2.9),
                Vector2(7.4, hy - 3.8), Vector2(10, hy - 3.4)]), P.hair, 1.2, true)
        # گوش
        draw_circle(Vector2(0.6, hy - 0.4), 1.7, P.skinD)
        # زخم پیشانی
        draw_line(Vector2(1.4, hy - 4.6), Vector2(3.4, hy - 3.2), P.gore, 1.1, true)
        # کلاه‌خود تانک (خط ۴۱۳۱)
        if type == "tank":
                Gfx.rr_fill(self, -4.9, hy - 9, 15.2, 5.4, 2.4, Color("#5c5f74"))
                draw_rect(Rect2(-4.9, hy - 9, 15.2, 2.7), Color(1, 1, 1, 0.3))
                draw_rect(Rect2(-4.9, hy - 6.3, 15.2, 2.7), Color(0, 0, 0, 0.35))
                Gfx.rr_stroke(self, -4.9, hy - 9, 15.2, 5.4, 2.4, OUT, 1)
                for rv in [Vector2(-2.6, hy - 6.4), Vector2(1.5, hy - 7.2), Vector2(5.8, hy - 7.2)]:
                        draw_circle(rv, 0.6, Color(0.902, 0.922, 0.98, 0.6))
                draw_line(Vector2(-2.6, hy - 3.8), Vector2(0.8, hy + 0.6), Color(0.031, 0.047, 0.078, 0.6), 1.0, true)
        # تاج پادشاه (خط ۴۱۴۷)
        if type == "boss":
                Gfx.rr_fill(self, -3.2, hy - 9.6, 12.8, 3.2, 1.4, Color(0.969, 0.788, 0.282))
                Gfx.rr_stroke(self, -3.2, hy - 9.6, 12.8, 3.2, 1.4, OUT, 0.9)
                draw_colored_polygon(PackedVector2Array([
                        Vector2(-3, hy - 9.6), Vector2(-3, hy - 13.4), Vector2(0.2, hy - 10.6),
                        Vector2(3.4, hy - 14.2), Vector2(6.4, hy - 10.6), Vector2(9.6, hy - 13.4),
                        Vector2(9.6, hy - 9.6)]), Color(0.969, 0.788, 0.282))
                var jc := Color("#e3a8f2") if hit_flash > 0 else Color("#c44dff")
                draw_circle(Vector2(-0.8, hy - 8), 0.9, jc)
                draw_circle(Vector2(3.4, hy - 8), 1.1, jc)
                draw_circle(Vector2(7.4, hy - 8), 0.9, jc)

func _draw_fx(P: Dictionary, _bulk: float, _thick: float, _atk: bool, bob: float) -> void:
        # برق مهتاب روی سر (خط ۴۱۸۷) — فقط شب
        if dayness < 0.55 and not dead:
                draw_arc(Vector2(3, -36 + bob * 0.5), 7, PI * 1.05, PI * 1.62, 10,
                        Color(0.765, 0.863, 1.0, 0.38 * (1.0 - dayness)), 1.3, true)
        # چشم‌های درخشان (خط ۴۱۹۵)
        if not dead:
                var e_col := Color("#c44dff") if type == "boss" else Color("#ff4b3e")
                var ha := Color(e_col.r, e_col.g, e_col.b, 0.3)
                draw_circle(Vector2(5.5, -37 + bob * 0.5), 3.1, ha)
                draw_circle(Vector2(8.8, -37.5 + bob * 0.5), 3.1, ha)
                var core := Color(1, 1, 1) if hit_flash > 0 else e_col
                draw_circle(Vector2(5.5, -37 + bob * 0.5), 1.6, core)
                draw_circle(Vector2(8.8, -37.5 + bob * 0.5), 1.6, core)
        # لکهٔ خون گوشهٔ دهان (خط ۴۲۰۷)
        if not dead:
                draw_circle(Vector2(7.5, -33.4 + bob * 0.5), 1.4, Color(0.431, 0.086, 0.086, 0.85))
                draw_rect(Rect2(6.9, -33.0 + bob * 0.5, 1.1, 2.1), Color(0.431, 0.086, 0.086, 0.85))
        # هالهٔ پادشاه (خط ۴۲۱۴)
        if type == "boss" and not dead:
                draw_arc(Vector2(4, -22), 30, 0, TAU, 32,
                        Color(0.769, 0.302, 0.953, 0.22 + 0.12 * sin(world.anim_time * 3 if world != null else 0.0)), 2.5, true)
