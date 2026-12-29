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
# ---- v0.2.8 بند ۲: اسپرایت‌های جدید برجک‌ها (دارایی کاربر) ----
# سه برجک اصلی (مسلسل/تک‌تیرانداز/یخ‌زن) با فریم‌های کاربر رسم می‌شوند؛
# تسلا/موشک‌انداز/شعله‌افکن مثل قبل برداری. عملکرد (برد/دمیج/نرخ/گلوله/پارتیکل)
# دست‌نخورده؛ فقط نقطهٔ خروج گلوله به نوک لولهٔ واقعی اسپرایت می‌رود و
# جهت اسپرایت با فلیپِ افقی به سمت هدف می‌چرخد (بدون کج‌شدن پایه).
var spr: Sprite2D = null
var sframes: Array[Texture2D] = []
var sdef: Dictionary = {}                # خالی = رسم برداری قبلی
var sdir := 1                            # جهت اسپرایت (۱ = راست، مثل خود تصویر)
var anim_f := 0.0
var base_off := Vector2.ZERO
var pins: PinLayer = null
# v0.4.4 §4 — سه برجک ویژه با AnimatedSprite2D/SpriteFrames (دستور: جایگزین حالت
# قبلی) — حلقهٔ مدارِ لنگر کف پایه همان off جدول است و muzzle نقطهٔ خروج شلیک/آذرخش/شعله
var asp: AnimatedSprite2D = null
const ANIM_TYPES := ["tesla", "missile", "flame"]

class PinLayer extends Node2D:
        var owner_t: Turret = null
        func _draw() -> void:
                if owner_t == null or owner_t.sdef.is_empty():
                        return
                var lvl := 0
                if owner_t.world != null:
                        lvl = int(owner_t.world.economy.upgrades.turretUp)
                # پین‌های ارتقا بالای سر برجک اسپرایتی (ارتفاع ۴۰px) — زیر اسپرایت دفن نشود
                for i in range(lvl):
                        draw_colored_polygon(PackedVector2Array([
                                        Vector2(-10 + i * 6, -46), Vector2(-7 + i * 6, -50), Vector2(-4 + i * 6, -46)]),
                                        Color("#ffd873"))

func _init(ttype: String, x: float, y: float = -1.0) -> void:
        type = ttype
        position = Vector2(x, TFTD.GROUND_Y + 0.1 if y < 0.0 else y)

func def() -> Dictionary:
        return TFTD.TURRETS[type]

func setup_after_add() -> void:
        # اول رو به برج (مثل مرجع: خط ۱۲۹۲) — هم جهت چرخش، هم جهت اسپرایت
        aim = 0.0 if position.x < TFTD.TOWER_X else PI
        sdir = 1 if position.x < TFTD.TOWER_X else -1
        bob = randf_range(0.0, TAU)
        cd = 0.45

func _ready() -> void:
        if TFTD.TURRET_SPRITES.has(type):
                var sd: Dictionary = TFTD.TURRET_SPRITES[type]
                # v0.4.3 §6 — نام فریم با padding سه‌رقمی (sprite_001..sprite_015):
                # الگوی قبلی «sprite_00%d» برای فریم ۱۰ به بعد «sprite_0010» می‌ساخت
                # و ست‌های ۱۳/۱۵ فریمی موشک‌انداز/شعله‌افکن هرگز کامل بار نمی‌شدند؛
                # برای ست‌های ۸ فریمی همان نام‌های قبلی تولید می‌شود (بی‌اثر بر قدیمی‌ها)
                for i in range(int(sd.frames)):
                        var tex: Texture2D = load("%s/sprite_%03d.png" % [str(sd.dir), i + 1])
                        if tex == null:
                                push_warning("[Turret] فریم اسپرایت نیست: " + str(sd.dir) + " #" + str(i + 1))
                                return
                        sframes.append(tex)
                if sframes.size() == int(sd.frames):
                        sdef = sd
                        base_off = sd.off
                        # v0.4.4 §4 — برجک‌های ویژه: AnimatedSprite2D + SpriteFrames (حلقه‌ای)
                        if type in ANIM_TYPES:
                                var sf := SpriteFrames.new()
                                sf.add_animation("loop")
                                sf.set_animation_speed("loop", 10.0)
                                sf.set_animation_loop("loop", true)
                                for tex in sframes:
                                        sf.add_frame("loop", tex)
                                asp = AnimatedSprite2D.new()
                                asp.sprite_frames = sf
                                asp.animation = "loop"
                                asp.offset = base_off               # لنگر = کف هنر؛ پایه دقیقاً روی زمین می‌نشیند
                                asp.scale = Vector2(float(sd.scale), float(sd.scale))
                                add_child(asp)
                                asp.play("loop")
                        else:
                                spr = Sprite2D.new()
                                spr.texture = sframes[0]
                                spr.offset = base_off
                                spr.scale = Vector2(float(sd.scale), float(sd.scale))
                                add_child(spr)
                        pins = PinLayer.new()
                        pins.owner_t = self
                        add_child(pins)

## نوک لولهٔ اسپرایت در مختصات جهانی — نقطهٔ خروج گلوله
## v0.3.6 §1 — جابه‌جایی لگد (recoil) هم لحاظ می‌شود: اسپرایت هنگام شلیک با
## «offset − recoil×۱۶» به عقب می‌پرد؛ اگر نوک لوله ثابت می‌ماند، گلوله/جرقه در
## حالت رگبار ~۲px جلوتر از نوکِ دیده‌شده بیرون می‌آمد («با فاصله از لوله» — گزارش کاربر)
func _muzzle_world() -> Vector2:
        var rec: float = float(recoil) * 16.0
        return position + Vector2((float(sdef.muzzle.x) - rec) * float(sdef.scale) * float(sdir),
                        float(sdef.muzzle.y) * float(sdef.scale))

## ارتفاع چرخش لوله (لنگر هدف‌گیری) — اسپرایتی: نوک لوله؛ برداری: h جدول
func _pivot_h(d: Dictionary) -> float:
        if sdef.is_empty():
                return float(d.h)
        return -float(sdef.muzzle.y) * float(sdef.scale)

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
                var piv_h := _pivot_h(d)
                var want := atan2((best.position.y - 20.0 * s) - (position.y - piv_h), best.position.x - position.x)
                # جهت اسپرایت به سمت هدف (ضد لرزش در نزدیکی مرکز)
                if not sdef.is_empty() and absf(best.position.x - position.x) > 14.0:
                        sdir = 1 if best.position.x >= position.x else -1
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
        # انیمیشن اسپرایتی: بی‌کار آرام، هنگام درگیری سریع — هم‌گام با وضعیت واقعی هدف‌گیری
        if asp != null:
                # v0.4.4 §4 — AnimatedSprite2D: حلقهٔ پایه ۱۰fps؛ درگیری ×۱٫۴ / بی‌کاری ×۰٫۳
                asp.speed_scale = 1.4 if best != null else 0.3
                # فلیپ با scale.x منفی حول مبدأ (= کف پایه) — پایه نمی‌پرد (درس v0.2.9)
                asp.scale = Vector2(float(sdef.scale) * float(sdir), float(sdef.scale))
                # لگد شلیک در فضای بافت به عقب (هنر رو به راست است؛ فلیپ آن را درست می‌کند)
                asp.offset = Vector2(base_off.x - recoil * 16.0, base_off.y)
                # تینت مهتابی خیلی ملایم در شب (بدون تغییر فایل‌ها)
                var night_a := 1.0 - clampf(world.dayness if world != null else 0.0, 0.0, 1.0)
                asp.modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.12, 1.16, 1.3), night_a * 0.6)
        elif spr != null:
                anim_f += dt * (14.0 if best != null else 3.0)
                spr.texture = sframes[int(anim_f) % sframes.size()]
                # v0.2.9 — فلیپ با scale.x منفی: آینه حول مبدأ (= مرکز نوار تماس پایه)
                # پایهٔ برجک با تغییر جهت سر جایش می‌ماند؛ flip_h قدیمی حول مرکز بافت
                # آینه می‌کرد و پایه را ~۵px می‌پراند و دهانهٔ گلوله را ناهم‌دید می‌کرد.
                spr.scale = Vector2(float(sdef.scale) * float(sdir), float(sdef.scale))
                # لگد شلیک در فضای بافت به عقب (هنر رو به راست است؛ فلیپ آن را درست می‌کند)
                spr.offset = Vector2(base_off.x - recoil * 16.0, base_off.y)
                # v0.2.9 — تینت مهتابی خیلی ملایم در شب (بدون تغییر فایل‌ها)
                var night := 1.0 - clampf(world.dayness if world != null else 0.0, 0.0, 1.0)
                spr.modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.12, 1.16, 1.3), night * 0.6)
        if pins != null:
                pins.queue_redraw()
        queue_redraw()

# ---------- شلیک‌ها ----------
func _fire(z: Zombie) -> void:
        if world == null:
                return
        var d := def()
        var dmg: int = world.economy.turret_dmg(type)
        var rate: float = world.economy.turret_rate(type)
        var mx: float
        var my: float
        if sdef.is_empty():
                mx = position.x + cos(aim) * (float(d.len) + 4)
                my = position.y - float(d.h) + sin(aim) * (float(d.len) + 4)
        else:
                # خروج گلوله از نوک لولهٔ واقعی اسپرایت (سمت درست با فلیپ)
                var mzl := _muzzle_world()
                mx = mzl.x
                my = mzl.y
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
        # v0.4.3 §6 — آذرخش از «گوی جلویی» اسپرایت جدید تسلا خارج می‌شود
        # (نه نقطهٔ برداری وسط برجک) — muzzle در defs روی گوی نورانی جلو نشسته است
        if not sdef.is_empty():
                var mzl := _muzzle_world()
                px = mzl.x
                py = mzl.y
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
        # سایهٔ زیر پایه — متناسب با پهنای واقعی پایهٔ هر برجک (v0.2.9)
        var sh: Vector2 = sdef.get("shadow", Vector2(15.0, 4.5)) if not sdef.is_empty() else Vector2(15.0, 4.5)
        Gfx.ellipse_fill(self, 0, 2, float(sh.x), float(sh.y), Color(0, 0, 0, 0.35))
        if not sdef.is_empty():
                # v0.2.9 — خوانایی شب: هالهٔ ملایم زیر برجک (روشنایی صحنه، بدون تغییر هنر)
                var night := 1.0 - clampf(world.dayness if world != null else 0.0, 0.0, 1.0)
                if night > 0.25:
                        Gfx.glow(self, Vector2(0, -16), 26.0, Color(1.0, 0.86, 0.6), 0.16 * night)
                # برجک اسپرایتی — بدنه با فریم‌های کاربر (فرزند Sprite2D)؛ فقط سایه این‌جا
                # v0.3.4 §2 — افکت خروج گلوله «قابل مشاهده»: فلش دهانهٔ واقعی روی نوک لوله
                # (قبلاً در حالت اسپرایتی فلش رسم نمی‌شد و شلیک بی‌بازخورد تصویری بود)
                if flash > 0.0:
                        var mz: Vector2 = _muzzle_world()
                        var fl_a: float = flash / (0.09 if type == "sniper" else 0.07)
                        var fl_r: float = (11.0 if type == "sniper" else 7.5) * fl_a
                        draw_circle(mz, fl_r, Color(1.0, 0.92, 0.62, 0.75 * fl_a))
                        draw_circle(mz, fl_r * 0.55, Color(1.0, 0.98, 0.85, 0.9 * fl_a))
                        draw_circle(mz, fl_r * 1.9, Color(1.0, 0.85, 0.5, 0.18 * fl_a))
                return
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
        # پین‌های سطح ارتقای برجک‌ها (خط ۳۲۱۶) — فقط در رسم برداری؛
        # در حالت اسپرایتی، PinLayer (فرزند) پین‌ها را بالای اسپرایت می‌کشد
        if not sdef.is_empty():
                return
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
