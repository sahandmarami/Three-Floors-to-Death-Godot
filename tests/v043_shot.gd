extends Node
## شات چیدمان v0.4.3 — شش برجک دور برج (سه تازه: تسلا/موشک/شعله + سه اصلی)
## + پیل سبز بازگشایی دستفروش با آیکون تازه — برای راستی‌آزمایی تصویری لنگرها
## اجرا: DISPLAY=:77 godot --path . --rendering-method gl_compatibility res://tests/v043_shot.tscn

func _ready() -> void:
        var out := OS.get_environment("TFTD_PROBE_DIR")
        if out == "":
                out = "/tmp/probe43"
        DirAccess.make_dir_recursive_absolute(out)
        var scene: PackedScene = load("res://scenes/main.tscn")
        var world = scene.instantiate()
        add_child(world)
        await get_tree().process_frame
        GameConfig.night_hint_shown = true
        world.start_game()
        var guard := 0
        while world.mode != "intro" and guard < 90:
                await get_tree().process_frame
                guard += 1
        await get_tree().create_timer(0.4).timeout
        var sk := InputEventKey.new()
        sk.keycode = KEY_ESCAPE
        sk.pressed = true
        Input.parse_input_event(sk)
        Input.flush_buffered_events()
        guard = 0
        while world.mode == "intro" and guard < 120:
                await get_tree().process_frame
                guard += 1
        world.intro_active = false
        world.mode = "playing"
        world.paused = false
        await get_tree().process_frame

        # شش برجک: چپ برج (رو به راست) و راست برج (رو به چپ — فلیپ)
        world._add_turret("gatling", TFTD.TOWER_X - 430.0)
        world._add_turret("sniper", TFTD.TOWER_X - 300.0)
        world._add_turret("frost", TFTD.TOWER_X - 470.0)
        world._add_turret("flame", TFTD.TOWER_X - 200.0)
        world._add_turret("missile", TFTD.TOWER_X - 330.0)
        world._add_turret("tesla", TFTD.TOWER_X - 90.0)
        world._add_turret("tesla", TFTD.TOWER_X + 150.0)
        world._add_turret("missile", TFTD.TOWER_X + 290.0)
        world._add_turret("flame", TFTD.TOWER_X + 420.0)
        await get_tree().create_timer(0.5).timeout
        var vt: Transform2D = get_viewport().get_final_transform()
        for t in world.turrets:
                var p: Vector2 = vt * (t.get_global_transform_with_canvas().origin)
                print("[V043Shot] turret ", t.type, " world=", t.position, " pixel=", p)
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png(out + "/v043_turret_lineup.png")

        # پیل سبز دستفروش — فقط در حالت «روز» نمایان می‌شود؛ شرایط را شبیه‌سازی می‌کنیم
        world.mode = "day"
        world.economy.peddler.here = true
        if world.peddler != null:
                world.peddler.phase = "stay"
        await get_tree().create_timer(0.35).timeout
        await RenderingServer.frame_post_draw
        img = get_viewport().get_texture().get_image()
        img.save_png(out + "/v043_ped_reopen2.png")
        print("[V043Shot] saved lineup + ped_reopen to ", out)
        get_tree().quit(0)
