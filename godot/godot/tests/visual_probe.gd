extends Node
## پروب بصری — صحنهٔ کنترل‌شده برای بازبینی جزئیات رندر:
## روز کامل، زامبی‌های هر سه نوع کنار برج، برجک در حال شلیک، آرش با شعلهٔ دهانه.
## اجرا:  Xvfb + TFTD_PROBE_DIR=/tmp/probe godot --path . res://tests/visual_probe.tscn

var world: World

func _ready() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	world = scene.instantiate()
	add_child(world)
	await get_tree().process_frame
	world.start_game()
	world.mode = "playing"
	world.intermission = 0.0
	# روز کامل برای دید واضح
	world.dayness = 1.0
	world.day_target = 1.0
	# زامبی‌های سه نوع روی زمین در حالت حمله
	var z1 := world.spawn_zombie("normal")
	z1.position = Vector2(430, TFTD.GROUND_Y - 9)
	z1.attacking = true
	z1.attack_anim = 0.8
	z1.hp = z1.max_hp * 0.6
	var z2 := world.spawn_zombie("fast")
	z2.position = Vector2(610, TFTD.GROUND_Y - 18)
	z2.lane = 1
	z2.position.y = TFTD.GROUND_Y - 9
	var z3 := world.spawn_zombie("tank")
	z3.position = Vector2(300, TFTD.GROUND_Y)
	z3.hp = z3.max_hp * 0.35
	# برجک با هدف در برد
	var zt := world.spawn_zombie("normal")
	zt.position = Vector2(world.turrets[0].position.x - 150, TFTD.GROUND_Y)
	world.turrets[0].cd = 0.0
	# آرش رو به راست + لحظهٔ شلیک (mouse پایین‌راست تا update_aim زاویه را خراب نکند)
	world.player.position.x = TFTD.TOWER_X
	world.mouse = Vector2(720, 380)
	world.update_aim()
	world.fire_flash = 0.07
	world.recoil = 1.0
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out := OS.get_environment("TFTD_PROBE_DIR")
	if out == "":
		out = "/tmp/probe"
	DirAccess.make_dir_recursive_absolute(out)
	var img := get_viewport().get_texture().get_image()
	img.save_png(out + "/probe_day.png")
	# نسخهٔ شب هم برای کنترل مهتاب/چشم‌ها
	world.dayness = 0.0
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	img = get_viewport().get_texture().get_image()
	img.save_png(out + "/probe_night.png")
	print("[VisualProbe] saved to ", out)
	get_tree().quit(0)
