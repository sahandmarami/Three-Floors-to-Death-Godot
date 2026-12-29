extends Node
## شات چیدمان v0.4.4 — نوار دیالوگ با کارت گوینده · نوار بالا (سکه بدون بیضی +
## تک‌دکمهٔ ساخت زیر نوار) · پنل بدون سربرگ متنی + سه آیکون برجک کلاسیک تازه ·
## پیل دستفروش پرکنندهٔ مربع · قیمت پویای پنجرهٔ دستفروش · برجک‌های AnimatedSprite2D
## اجرا: xvfb-run -a godot --path . --rendering-method gl_compatibility res://tests/v044_shot.tscn

func _ready() -> void:
        var out := OS.get_environment("TFTD_PROBE_DIR")
        if out == "":
                out = "/tmp/probe44"
        DirAccess.make_dir_recursive_absolute(out)
        var scene: PackedScene = load("res://scenes/main.tscn")
        var world = scene.instantiate()
        add_child(world)
        world.story.suppress = false          # دیالوگ واقعی دیده شود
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
        world.mode = "intermission"
        world.paused = false
        await get_tree().process_frame
        # صحنهٔ ۰۱ خودش با پایان اینترنو شروع می‌شود — تا نمایان شدن نوار صبر
        guard = 0
        while not world.hud.dialogue_bar_visible() and guard < 240:
                await get_tree().process_frame
                guard += 1
        await get_tree().create_timer(0.4).timeout
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png(out + "/v044_dialogue_bar.png")
        print("[V044Shot] dialogue bar shot — busy=", world.story.busy(),
                " line=", world.story._line.get("n", -1))

        # نوار بالا: سه عضو + سکه بدون بیضی + دکمهٔ ساخت زیر نوار
        world.story.reset_queue()
        world.intro_active = false
        world.mode = "day"
        world.paused = false
        await get_tree().process_frame
        await get_tree().create_timer(0.3).timeout
        await RenderingServer.frame_post_draw
        img = get_viewport().get_texture().get_image()
        img.save_png(out + "/v044_topbar.png")

        # پنل ساخت‌وساز بدون سربرگ متنی + تب برجک‌ها با سه آیکون کلاسیک تازه
        world.coins = 600
        world.economy.coins = 600
        world._update_hud()
        world.shop.open_panel("tur")
        await get_tree().create_timer(0.3).timeout
        await RenderingServer.frame_post_draw
        img = get_viewport().get_texture().get_image()
        img.save_png(out + "/v044_build_panel_turrets.png")
        world.shop._on_close()

        # برجک‌های انیمیشنی (AnimatedSprite2D) دور برج
        world._add_turret("flame", TFTD.TOWER_X - 200.0)
        world._add_turret("missile", TFTD.TOWER_X - 330.0)
        world._add_turret("tesla", TFTD.TOWER_X - 90.0)
        world._add_turret("tesla", TFTD.TOWER_X + 150.0)
        world._add_turret("missile", TFTD.TOWER_X + 290.0)
        world._add_turret("flame", TFTD.TOWER_X + 420.0)
        world._add_turret("gatling", TFTD.TOWER_X - 430.0)
        world._add_turret("sniper", TFTD.TOWER_X - 300.0)
        world._add_turret("frost", TFTD.TOWER_X - 470.0)
        await get_tree().create_timer(0.5).timeout
        await RenderingServer.frame_post_draw
        img = get_viewport().get_texture().get_image()
        img.save_png(out + "/v044_turret_lineup.png")

        # پیل سبز دستفروش (پرکنندهٔ مربع ۵۲×۵۲) + قیمت پویا در پنجرهٔ دستفروش
        world.coins = 340
        world.economy.coins = 340
        world._update_hud()
        world.peddler_stock = [{"id": "vest", "bought": false}, {"id": "airstrike", "bought": false}]
        world._apply_dynamic_prices()
        world.shop.ped_reopen.visible = true
        world.shop.open_ped_dialog()
        await get_tree().create_timer(0.3).timeout
        await RenderingServer.frame_post_draw
        img = get_viewport().get_texture().get_image()
        img.save_png(out + "/v044_peddler_dynamic_prices.png")
        print("[V044Shot] prices=", JSON.stringify(world.peddler_stock))

        print("[V044Shot] DONE → ", out)
        get_tree().quit(0)
