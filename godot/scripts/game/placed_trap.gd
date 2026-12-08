class_name PlacedTrap
extends Node2D
## v0.3.4 §5 — مین و تیغ خاردارِ نصب‌شدنی واقعی (دستور بخش ۵)
## ------------------------------------------------------------------
## مین: روی زمین دیده می‌شود؛ ورود زامبی به محدودهٔ فعال‌سازی = انفجارِ
##      غیرگرافیکی (گردوغبار + حلقهٔ موج) با آسیب محدوده‌ای؛ سپس حذف می‌شود.
## تیغ: روی زمین دیده می‌شود؛ عبور زامبی از رویش = آسیب مداوم؛ بعد از
##      تعداد مشخصی برخورد (dur) از بین می‌رود.
## هیچ تصویر جدیدی ساخته/ادعا نمی‌شود — رسم برداری هم‌سبک بقیهٔ صحنه
## (زامبی‌ها/برجک‌های برداری)؛ در صورت رسیدن هنر کاربر جایگزین می‌شود.
## زامبیِ آرش را گاز نمی‌گیرند/نمی‌زنند — فقط دشمن؛ Collision لازم ندارد
## (بررسی فاصله در tick، هم‌سبک برجک‌ها).

var ttype := "mine"                 # "mine" | "blade"
var dur := 6                        # تیغ: برخورد باقی‌مانده
var world: Node = null
var armed := true                   # مین فعال
var _blink := 0.0
var _tick := 0.0
var _dead := false
var _fade := 1.0                    # محو تیغ فرسوده
var anim_time := 0.0

func _init(t: String, x: float, d: int = 6) -> void:
	ttype = t
	position = Vector2(x, TFTD.GROUND_Y)
	dur = d

func def() -> Dictionary:
	return TFTD.BALANCE

## احیای وضعیت پس از Load (تیغِ نیمه‌فرسوده)
func restore(d: int) -> void:
	dur = maxi(1, d)

func tick(dt: float, zombies: Array) -> void:
	anim_time += dt
	if _dead:
		_fade = maxf(0.0, _fade - dt * 2.0)
		if _fade <= 0.0:
			queue_free()
		return
	_blink += dt
	if ttype == "mine":
		_tick_mine(zombies)
	else:
		_tick_blade(dt, zombies)
	queue_redraw()

# ---------- مین ----------
func _tick_mine(zombies: Array) -> void:
	var R := float(TFTD.BALANCE.mine_radius)
	for z in zombies:
		if z.dead:
			continue
		if absf(z.position.x - position.x) <= R and absf(z.position.y - position.y) <= 30.0:
			_explode(zombies)
			return

func _explode(zombies: Array) -> void:
	if not armed:
		return
	armed = false
	_dead = true
	var R := float(TFTD.BALANCE.mine_radius)
	var dmg := float(TFTD.BALANCE.mine_dmg)
	if world != null and world.audio != null:
		world.audio.mine_boom()
		world.shake = maxf(world.shake, 5.0)
	# افکت انفجار غیرگرافیکی: گردوغبار + جرقه + حلقهٔ موج
	world.spawn_particles(position.x, position.y - 4, 16, Color(0.545, 0.475, 0.365, 0.85),
			{"speed": 210, "life": 0.55, "size": 3.2, "grav": 260, "spread": PI})
	world.spawn_particles(position.x, position.y - 6, 8, Color(1.0, 0.878, 0.42, 0.9),
			{"speed": 160, "life": 0.3, "size": 2.4, "grav": 90, "spread": PI, "glow": true})
	world.zaps.append({"pts": [position], "age": 0.0, "life": 0.3, "ring": true, "rr": R})
	# آسیب محدوده‌ای با افت — فقط دشمن
	for z in zombies:
		if z.dead:
			continue
		var d := Vector2(z.position.x - position.x, (z.position.y - 20.0) - (position.y - 6.0)).length()
		if d < R:
			var f := 1.0 - d / R * 0.45
			world.hit_zombie(z, maxi(2, roundi(dmg * f)), position.x, position.y - 6.0,
					1 if z.position.x >= position.x else -1, false, 4.0, "mine")

# ---------- تیغ خاردار ----------
func _tick_blade(dt: float, zombies: Array) -> void:
	var hw := float(TFTD.BALANCE.blade_half_w)
	var dps := float(TFTD.BALANCE.blade_dps)
	_tick += dt
	if _tick < 0.45:
		return
	_tick = 0.0
	var hit_any := false
	for z in zombies:
		if z.dead:
			continue
		# زامبی که از روی تیغ عبور می‌کند (پای زامبی نزدیک سطح تیغ)
		if absf(z.position.x - position.x) <= hw and absf(z.position.y - (position.y - 6.0)) <= 16.0:
			world.hit_zombie(z, maxi(1, roundi(dps * 0.45)), z.position.x, position.y - 8.0,
					1 if z.position.x >= position.x else -1, false, 0.6, "blade")
			if world.audio != null:
				world.audio.blade_hit()
			hit_any = true
	if hit_any:
		dur -= 1
		if dur <= 0:
			# فرسودگی تیغ — محو کوتاه و حذف (بدون جسد/دکور اضافه)
			_dead = true

# ---------- رسم برداری هم‌سبک صحنه ----------
func _draw() -> void:
	if _dead:
		modulate.a = _fade
	var alpha := _fade
	if ttype == "mine":
		# بدنهٔ مین — دیسک تیره با لبهٔ فلزی + چراغ چشمک‌زن قرمز
		Gfx.ellipse_fill(self, 0, 0, 11.0, 4.6, Color(0.086, 0.09, 0.11, 0.85 * alpha))
		draw_arc(Vector2(0, 0), 10.0, 0, TAU, 20, Color(0.42, 0.46, 0.52, 0.9 * alpha), 1.6, true)
		draw_line(Vector2(-7, -2), Vector2(7, -2), Color(0.3, 0.34, 0.4, 0.8 * alpha), 2.0, true)
		var on := fmod(_blink, 1.0) < 0.55
		draw_circle(Vector2(0, -5), 2.4, Color(0.878, 0.294, 0.227, (0.95 if on else 0.25) * alpha))
		if on:
			draw_circle(Vector2(0, -5), 4.6, Color(1.0, 0.35, 0.25, 0.22 * alpha))
	else:
		# تیغ خاردار — ردیف خار فلزی روی پایهٔ کج
		var base := Color(0.35, 0.38, 0.44, 0.9 * alpha)
		var spike := Color(0.62, 0.66, 0.72, 0.95 * alpha)
		Gfx.ellipse_fill(self, 0, 1, float(TFTD.BALANCE.blade_half_w) + 4.0, 4.0, Color(0, 0, 0, 0.25 * alpha))
		for k in range(6):
			var xk := -float(TFTD.BALANCE.blade_half_w) + float(k) * (2.0 * float(TFTD.BALANCE.blade_half_w) / 5.0)
			draw_line(Vector2(xk - 3.5, 0), Vector2(xk + 3.5, 0), base, 2.6, true)
			draw_line(Vector2(xk - 1.5, -1), Vector2(xk + 2.0, -8.0 - 2.0 * float(k % 2)), spike, 2.0, true)
		draw_line(Vector2(-float(TFTD.BALANCE.blade_half_w) - 4, 1), Vector2(float(TFTD.BALANCE.blade_half_w) + 4, 1),
				Color(0.28, 0.31, 0.36, 0.85 * alpha), 1.4, true)
