extends Node
## درایور ضبط تصویر — فقط وقتی متغیر محیطی TFTD_SHOT_DIR تنظیم شده باشد فعال می‌شود.
## بازی را خودکار شروع می‌کند، هدف‌گیری/شلیک/حرکت را شبیه‌سازی می‌کند و
## هر TFTD_SHOT_INTERVAL ثانیه یک اسکرین‌شات واقعی از رندر ذخیره می‌کند.
## برای ساخت ویدئو: تصاویر با ffmpeg کنار هم می‌شوند (خارج از این فایل).

var world: World
var out_dir := "/tmp/shots"
var interval := 0.45
var max_shots := 45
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
	# شبیه‌سازی بازیکن
	world.move_dir = dir
	world.mouse = Vector2(480 + sin(t * 0.9) * 330, 300 + cos(t * 1.3) * 150)
	world.update_aim()
	if t > 1.0 and world.can_play():
		world.mouse_down = true
	if world.mode == "day":
		world.start_night()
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
