extends Node
## درایور ضبط تصویر — فقط وقتی متغیر محیطی TFTD_SHOT_DIR تنظیم شده باشد فعال می‌شود.
## بازی را خودکار شروع می‌کند، هدف‌گیری/شلیک/حرکت را شبیه‌سازی می‌کند و
## هر TFTD_SHOT_INTERVAL ثانیه یک اسکرین‌شات واقعی از رندر ذخیره می‌کند.
## برای ساخت ویدئو: تصاویر با ffmpeg کنار هم می‌شوند (خارج از این فایل).

var world: World
var out_dir := "/tmp/shots"
var interval := 0.45
var max_shots := 70
var t := 0.0
var shot_idx := 0
var acc := 0.0
var phase_t := 0.0
var dir := 1

func _ready() -> void:
	print("[ShotDriver] فعال شد → ", out_dir)
	DirAccess.make_dir_recursive_absolute(out_dir)
	world.start_game()

func _process(delta: float) -> void:
	t += delta
	acc += delta
	phase_t += delta
	if phase_t > 2.2:
		phase_t = 0.0
		dir = -dir
	# v0.2.9 — رد کردن واقعی اینترو با مسیر خود بازی (ESC → دکمهٔ رد کردن)
	# تا ضبط تصاویر، گیم‌پلی واقعی را نشان دهد نه ویدیوی افتتاحیه
	if t > 1.2 and world.mode == "intro":
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = true
		Input.parse_input_event(ev)
	# شبیه‌سازی بازیکن
	world.move_dir = dir
	world.mouse = Vector2(480 + sin(t * 0.9) * 330, 300 + cos(t * 1.3) * 150)
	world.update_aim()
	if t > 1.0 and world.can_play():
		world.mouse_down = true
	if world.mode == "day" and t > 28.0:
		world.start_night()
	# v0.2.9 — نمایش واقعی رابط نصب برجک: سکهٔ آزمایشی → شروع نصب → جاروب نقاط
	# مجاز/غیرمجاز → لغو؛ سپس پایان موج برای نمای روز + فروشگاه
	if t > 13.5 and t < 13.55:
		world.coins = 600
		world.economy.coins = 600
		world._update_hud()
	if t > 14.0 and t < 14.05 and world.placing.is_empty() and world.can_play():
		world.start_placement("sniper")
	if not world.placing.is_empty():
		# جاروب: زمین مجاز → روی برج (غیرمجاز) → نزدیک برجک موجود (جایگاه پر)
		if t < 16.0:
			world.mouse = Vector2(300.0 + (t - 14.0) * 60.0, TFTD.GROUND_Y + 4.0)
		elif t < 17.5:
			world.mouse = Vector2(TFTD.TOWER_X, TFTD.GROUND_Y)
		elif t < 19.0:
			world.mouse = Vector2(TFTD.TOWER_X - 190.0 + (t - 17.5) * 30.0, TFTD.GROUND_Y + 2.0)
		if t > 19.5 and t < 19.55:
			world.cancel_placement(true)
	# پایان موج آزمایشی → روز واقعی برای ضبط پس‌زمینهٔ روز + فروشگاه
	if t > 20.0 and t < 20.05 and world.mode == "playing":
		world._clear_zombies()
		world.bullets = []
	if t > 22.0 and t < 22.05 and world.mode == "day":
		world.shop.toggle_panel()
	if t > 25.0 and t < 25.05 and world.shop.panel_open():
		world.shop._on_close()
	if acc >= interval and shot_idx < max_shots:
		acc = 0.0
		shot_idx += 1
		_capture("%s/shot_%02d.png" % [out_dir, shot_idx])
	if t > float(max_shots) * interval + 2.0:
		get_tree().quit(0)

func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
