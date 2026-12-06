extends Node
## ضبط تصاویر اثباتی v0.2.8 — فقط با متغیر محیطی TFTD_SHOT_DIR (تحت xvfb-run)
## حالت‌ها: منو | روز ویدیویی | شب ویدیویی | کراس‌فید | سه برجک جدید در نبرد |
## سه افکت شلیک آرش | نمای برج در شب (نور پنجره‌ها) | سنجش FPS واقعی
## اجرا: xvfb-run godot --path . res://tests/v028_shot.tscn

var world: World
var out_dir := "/tmp/v028_shots"

func _ready() -> void:
        process_mode = Node.PROCESS_MODE_ALWAYS
        var d := OS.get_environment("TFTD_SHOT_DIR")
        if d != "":
                out_dir = d
        DirAccess.make_dir_recursive_absolute(out_dir)
        print("[V028Shot] خروجی: ", out_dir)
        var scene: PackedScene = load("res://scenes/main.tscn")
        world = scene.instantiate()
        add_child(world)
        await get_tree().process_frame
        await get_tree().process_frame
        Economy.delete_save()
        for i in range(8):
                await get_tree().process_frame
        await _run()

func _snap(nm: String) -> void:
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png("%s/%s.png" % [out_dir, nm])
        print("[V028Shot] ذخیره: ", nm)

func _wait(sec: float) -> void:
        await get_tree().create_timer(sec, true).timeout

func _run() -> void:
        # ---------- ۱) منو ----------
        await _snap("v028_01_menu")

        # ---------- ۲) روز ویدیویی ----------
        world.start_game()
        world.video_player.teardown()
        world._on_intro_finished()
        world.intro_active = false
        world.mode = "day"
        world.dayness = 1.0
        world.day_target = 1.0
        world.intermission = 9999.0
        world.economy.coins = 300
        world.coins = 300
        world._update_hud()
        for i in range(30):
                await get_tree().process_frame
        await _wait(0.6)   # چند فریم ویدیو پخش شود
        await _snap("v028_02_day_video_bg")

        # ---------- ۳) کراس‌فید و شب ویدیویی ----------
        world.dayness = 0.55
        world.day_target = 0.55
        await _wait(0.3)
        await _snap("v028_03_crossfade")
        world.dayness = 0.0
        world.day_target = 0.0
        await _wait(0.8)
        await _snap("v028_04_night_video_bg")

        # ---------- ۴) سه برجک جدید در نبرد واقعی ----------
        world.mode = "playing"
        world.start_wave(1)
        var tg: Turret = world.turrets[0]              # مسلسل (پیش‌فرض چپ)
        var ts: Turret = world._add_turret("sniper", TFTD.TOWER_X + 235.0)
        var tf: Turret = world._add_turret("frost", TFTD.TOWER_X - 120.0)
        for k in range(4):
                var z := world.spawn_zombie("normal" if k % 2 == 0 else "fast")
                z.position = Vector2(TFTD.TOWER_X + 330.0 + k * 40.0, TFTD.GROUND_Y)
                z.dir = -1
        var zl := world.spawn_zombie("normal")
        zl.position = Vector2(TFTD.TOWER_X - 330.0, TFTD.GROUND_Y)
        zl.dir = 1
        await _wait(2.2)   # برجک‌ها هدف بگیرند و شلیک کنند
        await _snap("v028_05_turrets_combat")

        # ---------- ۵) سه افکت شلیک آرش (فریم شعلهٔ دهانه) ----------
        var p := world.player
        # کلت
        world.mouse = Vector2(TFTD.TOWER_X + 240, TFTD.GROUND_Y - 40)
        world.fire_timer = 0.0
        world.try_shoot()
        await get_tree().process_frame
        await get_tree().process_frame
        await _snap("v028_06_arash_pistol_fx")
        # شاتگان
        world.economy.weapon_owned["shotgun"] = true
        world.economy.current_weapon = "shotgun"
        world.mouse = Vector2(TFTD.TOWER_X - 250, TFTD.GROUND_Y - 60)
        world.fire_timer = 0.0
        world.try_shoot()
        await get_tree().process_frame
        await get_tree().process_frame
        await _snap("v028_07_arash_shotgun_fx")
        # مسلسل
        world.economy.weapon_owned["mg"] = true
        world.economy.current_weapon = "mg"
        world.mouse = Vector2(TFTD.TOWER_X + 260, TFTD.GROUND_Y - 30)
        world.fire_timer = 0.0
        world.try_shoot()
        await get_tree().process_frame
        await get_tree().process_frame
        await _snap("v028_08_arash_mg_fx")
        world.mouse_down = false

        # ---------- ۶) نمای برج در شب — نور پنجره‌ها ----------
        world.dayness = 0.0
        world.day_target = 0.0
        await _wait(0.5)
        await _snap("v028_09_facade_night_windows")

        # ---------- ۷) سنجش FPS واقعی (۵ ثانیه نبرد کامل) ----------
        var frames := 0
        var t0 := Time.get_ticks_msec()
        var t_end := t0 + 5000
        while Time.get_ticks_msec() < t_end:
                await get_tree().process_frame
                frames += 1
        var fps := frames / 5.0
        print("[V028Shot] FPS (5s combat, headless-xvfb): ", "%.1f" % fps)
        var f := FileAccess.open(out_dir + "/fps.txt", FileAccess.WRITE)
        if f != null:
                f.store_string("%.1f\n" % fps)
                f.close()
        print("[V028Shot] تمام شد")
        get_tree().quit(0)
