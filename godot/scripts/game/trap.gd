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
        for side: int in [-1, 1]:
                var x0: float = float(side) * (TFTD.TOWER_BASE_HALF - 6.0)
                var x1: float = x0 + float(side) * (26.0 + 6.0 * float(lvl))
                Gfx.rr_fill(self, minf(x0, x1), -6.0, absf(x1 - x0), 7.0, 2.0, Color(0.12, 0.16, 0.2, 0.9))
                # دندانه‌ها
                var n := 4 + lvl
                var i := 0
                var xx: float = x0 + float(side) * 4.0
                while i < n:
                        var tip: float = xx + float(side) * 2.0
                        draw_line(Vector2(tip, -5.0), Vector2(tip + float(side) * 1.6, -12.0), Color("#5d6a7a"), 1.6, true)
                        draw_line(Vector2(tip + float(side) * 1.6, -12.0), Vector2(tip + float(side) * 3.2, -5.0), Color("#5d6a7a"), 1.6, true)
                        xx += float(side) * (absf(x1 - x0) - 4.0) / float(n)
                        i += 1
        # جرقهٔ زندهٔ تله
        var t := Time.get_ticks_msec() / 1000.0
        var a2 := 0.35 + 0.25 * sin(t * 7.0)
        draw_circle(Vector2(0, -4), 5, Color(0.42, 0.88, 1.0, a2))
