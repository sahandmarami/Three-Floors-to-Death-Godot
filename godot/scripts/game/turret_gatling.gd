class_name TurretGatling
extends Node2D
## برجک مسلسل — بازسازی خط خطی از drawTurret/شاخهٔ gatling مرجع (خطوط ۳۰۶۱..۳۰۹۷)
## + رفتار هدف‌گیری/شلیک updateTurrets/turretFire (خطوط ۱۳۲۲، ۱۴۱۸).
## فاز ۱: همین یک برجک از پیش نصب‌شده روی زمین.

var aim := 0.0
var cd := 0.0
var flash := 0.0
var recoil := 0.0
var spin := 0.0
var world: Node = null
var anim_time := 0.0

const DEF := {
	"range": 230.0, "rate": 0.34, "spd": 640.0, "len": 17.0, "h": 16.0, "knock": 1.2, "dmg": 1.6,
}

func _init(x: float) -> void:
	position = Vector2(x, TFTD.GROUND_Y + 0.1)

func tick(dt: float, zombies: Array) -> void:
	cd = maxf(0.0, cd - dt)
	flash = maxf(0.0, flash - dt)
	recoil = maxf(0.0, recoil - dt * 5)
	# نزدیک‌ترین زامبی زنده در برد (خط ۱۳۳۱)
	var best: Zombie = null
	var bd := INF
	for z in zombies:
		if z.dead:
			continue
		var d: float = absf(z.position.x - position.x)
		if d <= DEF.range and d < bd:
			bd = d
			best = z
	if best != null:
		var s: float = (best.radius / 15.0) * best.depth
		var want := atan2((best.position.y - 20.0 * s) - (position.y - DEF.h), best.position.x - position.x)
		var diff := want - aim
		while diff > PI:
			diff -= TAU
		while diff < -PI:
			diff += TAU
		aim += diff * minf(1.0, dt * 8)
		if cd <= 0.0 and absf(diff) < 0.35:
			_fire(best)
	spin += dt * (16.0 if best != null else 3.0)

func _fire(z: Zombie) -> void:
	if world == null:
		return
	var dmg := roundf(DEF.dmg)   # سطح ارتقا ۰ در فاز ۱ → ۲
	var mx := position.x + cos(aim) * (DEF.len + 4)
	var my := position.y - DEF.h + sin(aim) * (DEF.len + 4)
	world.bullets.append({
		"x": mx, "y": my,
		"vx": cos(aim + randf_range(-0.03, 0.03)) * DEF.spd,
		"vy": sin(aim + randf_range(-0.03, 0.03)) * DEF.spd,
		"dmg": dmg, "r": 2.8, "life": 1.1, "knock": DEF.knock, "dead": false,
		"pellet": true, "tur": "gatling",
	})
	cd = DEF.rate
	flash = 0.07
	recoil = 1.0
	world.spawn_particles(mx, my, 2, Color("#ffd88a"), {"speed": 70, "life": 0.12, "size": 1.6, "grav": 0, "dir": aim, "spread": 0.6})

func _draw() -> void:
	var OUT := Color(0, 0, 0, 0.35)
	# سایه روی زمین
	Gfx.ellipse_fill(self, 0, 2, 15, 4.5, Color(0, 0, 0, 0.35))
	# کیسه‌های شن دو طرف
	Gfx.rr_fill(self, -17, -7, 14, 8, 3, Color("#6e6146"))
	Gfx.rr_fill(self, 4, -7, 14, 8, 3, Color("#6e6146"))
	draw_rect(Rect2(-17, -7, 14, 8), OUT, false, 1.0)
	draw_rect(Rect2(4, -7, 14, 8), OUT, false, 1.0)
	# بدنه + جعبهٔ مهمات
	Gfx.rr_fill(self, -8, -17, 16, 12, 3, Color("#3a4150"))
	Gfx.rr_fill(self, 9, -13, 8, 6, 1.5, Color("#8a6f3a"))
	# نوار مهمات خط‌چین از جعبه تا سر لوله‌ها
	Gfx.dashed_line(self, Vector2(9, -12), Vector2(1, -16.5), Color("#c9a35a"), 1.6, 2.5, 2.0)
	# سر چرخان با سه لوله
	var M := Gfx.mtx(Vector2(0, -DEF.h), 0) * Gfx.mtx(Vector2.ZERO, aim) * Gfx.mtx(Vector2(-recoil * 2, 0), 0)
	draw_set_transform_matrix(M)
	draw_circle(Vector2.ZERO, 6.5, Color("#2b2f38"))
	for k in range(3):
		var off := sin(spin + k * 2.094) * 3.2
		draw_line(Vector2(2, off), Vector2(DEF.len, off), Color("#5d6575"), 3.0, true)
	for k in range(3):
		var off2 := sin(spin + k * 2.094) * 3.2
		draw_circle(Vector2(DEF.len, off2), 1.5, Color("#8b93a3"))
	if flash > 0:
		var a := flash / 0.07
		draw_circle(Vector2(DEF.len + 3, 0), 5 * a + 2, Color(1, 0.863, 0.549, a))
	draw_set_transform_matrix(Transform2D())
