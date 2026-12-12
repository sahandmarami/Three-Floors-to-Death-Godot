class_name TowerTrap
extends Node2D
## تلهٔ پایهٔ برج — خارهای برقی کنار پایه؛ آسیب خودکار به زامبی‌های نزدیک.
## هم‌ارز تلهٔ مرجع (UPGRADES.trap — dps ۱۰ + ۸ در هر سطح، شعاع ۹۵ — خط ۱۰۶ و ۱۲۱۰).

var world: Node = null
var spark_t := 0.0

func _init() -> void:
        position = Vector2(TFTD.TOWER_X, TFTD.GROUND_Y + 0.2)

func dps() -> float:
        if world == null:
                return 0.0
        var lvl := int(world.economy.upgrades.trap)
        if lvl <= 0:
                return 0.0
        return float(TFTD.UPGRADES.trap.dps) + float(TFTD.UPGRADES.trap.dpsPerLvl) * float(lvl - 1)

func tick(dt: float, zombies: Array) -> void:
        var total := dps()
        if total <= 0.0:
                return
        spark_t -= dt
        var R := float(TFTD.UPGRADES.trap.radius)
        var any_hit := false
        for z in zombies:
                if z.dead:
                        continue
                var dv := Vector2(z.position.x - position.x, (z.position.y - 14.0) - (position.y - 10.0))
                if dv.length() <= R + z.radius * 0.5:
                        any_hit = true
                        z.hp -= total * dt
                        z.hit_flash = maxf(z.hit_flash, 0.06)
                        if z.hp <= 0:
                                z.killed_by = "trap"
                                world.kill_zombie(z)
        if any_hit and spark_t <= 0.0:
                spark_t = 0.16
                var a := randf_range(0, TAU)
                world.spawn_particles(
                        position.x + cos(a) * randf_range(20, 60),
                        position.y - randf_range(2, 14),
                        2, Color("#7ce0ff"), {"speed": 60, "life": 0.18, "size": 1.8, "grav": 240})
        queue_redraw()

func _draw() -> void:
        if world == null or int(world.economy.upgrades.trap) <= 0:
                return
        var lvl := int(world.economy.upgrades.trap)
        # صفحات خار روی زمین دو طرف پایهٔ برج
        # v0.3.6 §4 — ریشهٔ «دیده‌نشدن تلهٔ پایه زیر ساختمان»: _draw() در مختصات
        # «محلی» نسبت به مرکز نود ترسیم می‌شود؛ افزودن position.x (TFTD.TOWER_X=۱۲۰۰)
        # یعنی جابه‌جایی دوباره به راستِ دور — صفحات خار ۱۲۰۰px بیرون از صحنه رسم
        # می‌شدند (گزارش کاربر). حالا فقط آفست نسبت به مرکز نود (۰،۰):
        # v0.3.7 §3 — بازطراحی ظریف: هم‌سطح آسفالت، با سایهٔ نرم + نورِ لبهٔ بالا،
        # خارهای ریزِ مثلثی و خط انرژی کم‌رنگ — بدون خطوط خام و زمخت قبلی.
        var t := Time.get_ticks_msec() / 1000.0
        for side: int in [-1, 1]:
                var x0: float = float(side) * (TFTD.TOWER_BASE_HALF - 6.0)
                var x1: float = x0 + float(side) * (24.0 + 5.0 * float(lvl))
                var pl := minf(x0, x1)
                var pw := absf(x1 - x0)
                var cx := pl + pw * 0.5
                # سایهٔ تماس نرم زیر صفحه (تعقیب نور از بالا)
                Gfx.ellipse_fill(self, cx, 1.6, pw * 0.5 + 3.0, 2.6, Color(0, 0, 0, 0.30))
                # بدنهٔ فرورفتهٔ هم‌سطح آسفالت — فولاد تیرهٔ مات با گوشه‌های گرد
                Gfx.rr_fill(self, pl, -4.6, pw, 5.6, 2.4, Color(0.10, 0.115, 0.14, 0.92))
                # نورِ لبهٔ بالا (نور محیطی روی لبهٔ فلز) + سایهٔ لبهٔ پایین
                Gfx.rr_fill(self, pl + 1.5, -4.6, pw - 3.0, 1.1, 0.8, Color(0.58, 0.65, 0.74, 0.38))
                Gfx.rr_fill(self, pl + 1.5, -0.6, pw - 3.0, 0.9, 0.7, Color(0, 0, 0, 0.42))
                # دندانه‌ها — خارهای ریزِ مثلثیِ فلزی (جای خطوط شکستهٔ خام قبلی)
                var n := 4 + lvl
                var step := (pw - 6.0) / float(n)
                for i in range(n):
                        var bx: float = pl + 3.0 + float(i) * step + step * 0.5
                        var tip := Vector2(bx + float(side) * 1.4, -11.2)
                        var b_l := Vector2(bx - 2.1, -4.2)
                        var b_r := Vector2(bx + 2.1, -4.2)
                        draw_colored_polygon(PackedVector2Array([b_l, tip, b_r]),
                                        Color(0.50, 0.57, 0.66, 0.88))
                        # لبهٔ روشن سمت نور (سمت بالا/جلو) — حجم فلزی
                        draw_line(b_l.lerp(tip, 0.55), tip, Color(0.78, 0.85, 0.95, 0.5), 1.0, true)
                # خط انرژی کم‌رنگ روی صفحه — فقط وقتی تله زنده است
                var ea := 0.14 + 0.08 * sin(t * 6.0 + float(side))
                Gfx.rr_fill(self, pl + 2.0, -3.2, pw - 4.0, 1.2, 0.6, Color(0.45, 0.85, 1.0, ea))
        # جرقهٔ زندهٔ تله — هالهٔ ملایم + هستهٔ کوچک (جای دایرهٔ درشت قبلی)
        var a2 := 0.30 + 0.20 * sin(t * 7.0)
        draw_circle(Vector2(0, -4), 4.4, Color(0.42, 0.88, 1.0, a2 * 0.5))
        draw_circle(Vector2(0, -4), 1.8, Color(0.80, 0.96, 1.0, a2))
