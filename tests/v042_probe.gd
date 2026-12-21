extends Node
## اندازه‌گیری واقعی دکمه‌های بالا-چپ نوار HUD (برای هم‌اندازه‌سازی ۵۲×۵۲)
## اجرا: DISPLAY=:42 godot --path . --rendering-method gl_compatibility res://tests/v042_probe.gd

func _ready() -> void:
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
        await get_tree().process_frame
        await get_tree().process_frame
        var hud = world.hud
        var names := {
                "BackpackBtn": hud.backpack_btn,
                "MuteBtn": hud.mute_btn,
                "PauseTopBtn": hud.pause_tex_btn,
                "ShopTopBtn": hud.shop_top_btn,
                "NightBtn": hud.night_btn,
        }
        for k in names:
                var c: Control = names[k]
                if c == null:
                        print("[V042Size] ", k, " = NULL")
                else:
                        var r: Rect2 = c.get_global_rect()
                        print("[V042Size] ", k, " pos=", r.position, " size=", r.size,
                                " min=", c.custom_minimum_size, " vis=", c.visible)
        # فاصله‌ها
        var bp: Control = names["BackpackBtn"]
        var mu: Control = names["MuteBtn"]
        var pa: Control = names["PauseTopBtn"]
        print("[V042Size] gap backpack->mute = ", mu.get_global_rect().position.x - (bp.get_global_rect().position.x + bp.get_global_rect().size.x))
        print("[V042Size] gap mute->pause = ", pa.get_global_rect().position.x - (mu.get_global_rect().position.x + mu.get_global_rect().size.x))
        # دکمهٔ شب (BpNight) — v0.4.2 §2: عضو چهارم گروه بالا-چپ (باید day=false
        # باشد چون mode=playing است و فقط در day نمایان می‌شود)
        if hud.night_btn != null:
                var nr: Rect2 = hud.night_btn.get_global_rect()
                print("[V042Size] NightBtn rect-check pos=", nr.position, " size=", nr.size)

        # ---------- شات‌های راستی‌آزمایی تصویری ----------
        world.paused = false
        var out := OS.get_environment("TFTD_PROBE_DIR")
        if out == "":
                out = "/tmp/probe42"
        DirAccess.make_dir_recursive_absolute(out)
        # شات ۱: حالت روز — دکمهٔ شب باید عضو پنجم... چهارمِ گروه بالا-چپ باشد
        world.mode = "day"
        world.going_night = false
        world.hud.night_hint_overlay.visible = false
        await get_tree().process_frame
        await get_tree().process_frame
        print("[V042Size] day-mode night_btn visible = ", hud.night_btn.visible)
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png(out + "/v042_topbar_day.png")
        # شات ۲: حالت شب — دکمهٔ شب باید مخفی باشد
        world.start_night()
        await get_tree().process_frame
        print("[V042Size] night-mode night_btn visible = ", hud.night_btn.visible)
        await RenderingServer.frame_post_draw
        img = get_viewport().get_texture().get_image()
        img.save_png(out + "/v042_topbar_night.png")
        print("[V042Size] saved to ", out)
        get_tree().quit(0)
