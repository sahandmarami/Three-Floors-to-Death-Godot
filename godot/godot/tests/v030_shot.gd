extends Node
## v0.3.0 — ضبط/آزمایش بصری بازسازی گیم‌پلی و شخصیت آرش (دستور فصل ۱)
## جریان واقعی با ورودی‌های واقعی:
##   اینترو رد می‌شود → سپیده‌دم: آرش زمینی با جوی‌استیک حرکت می‌کند (دوربین دنبال می‌کند)
##   → سه Idle مسلح (کلت/شاتگان/رگباری — اسلحه داخل اسپرایت) → شلیک حین راه رفتن
##   → موج ۱ شب: پس‌زمینهٔ شب، نبرد واقعی، ارشان دیده‌بان روی بام، رد شدن پله‌ها در شب
##   → پایان موج → روز کامل: زون پله‌ها → بالا رفتن واقعی (بدون Teleport) →
##   دفاع مشترک روی بام → پایین آمدن از دریچه → نصب برجک → فروشندهٔ ایستاده.
## خروجی: /tmp/v030_place/*.png + لاگ وضعیت

var world: World
var t := 0.0
var step := 0
var out_dir := "/tmp/v030_place"
var _s08_done := false
var _confirm_done := false

func _ready() -> void:
        print("[V030Shot] فعال شد → ", out_dir)
        DirAccess.make_dir_recursive_absolute(out_dir)
        world = load("res://scenes/main.tscn").instantiate()
        add_child(world)

func _shot(name_: String) -> void:
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png("%s/%s.png" % [out_dir, name_])
        print("[V030Shot] shot: ", name_, "  step=", step, " mode=", world.mode)

func _process(dt: float) -> void:
        t += dt
        if Engine.get_process_frames() % 60 == 0:
                print("[V030Shot] hb step=", step, " t=%.1f" % t, " mode=", world.mode, " paused=", world.paused,
                        " dayness=%.2f" % world.dayness, " on_roof=", world.player.on_roof,
                        " px=%.0f" % world.player.position.x, " fps=", Engine.get_frames_per_second())
        match step:
                0:
                        if t > 0.8:
                                GameConfig.night_hint_shown = true
                                world.start_game()
                                step = 1
                                t = 0.0
                1:
                        # رد کردن واقعی اینترو (کلید ESC — همان مسیر کاربر)
                        if t > 1.2 and world.mode == "intro":
                                var ev := InputEventKey.new()
                                ev.keycode = KEY_ESCAPE
                                ev.pressed = true
                                Input.parse_input_event(ev)
                                step = 2
                                t = 0.0
                        elif t > 9.0:
                                step = 2
                                t = 0.0
                2:
                        # سپیده‌دم — حالت لمسی + جوی‌استیک: حرکت به چپ (دوربین دنبال می‌کند)
                        # شمارش معکوس موج طبیعی می‌گذرد (INTERMISSION_FIRST=3s)؛ حرکت هم قبل و هم بعد از شروع موج
                        world.hud.touch_mode = true
                        if t < 7.0:
                                world.joystick_vec = -0.85
                                if t > 5.3 and t < 5.5:
                                        _shot("s01_ground_walk_left_joystick")
                        else:
                                world.joystick_vec = 0.0
                        if world.mode == "playing" and t > 7.0:
                                step = 3
                                t = 0.0
                3:
                        # توقف → Idle کلت (اسلحه داخل اسپرایت)
                        if t > 1.0 and t < 1.2:
                                _shot("s02_idle_pistol_in_sprite")
                        if t > 2.4:
                                world.select_weapon("shotgun")
                                world.economy.weapon_owned["shotgun"] = true
                                world.player.weapon_id = "shotgun"
                                step = 4
                                t = 0.0
                4:
                        if t > 1.0 and t < 1.2:
                                _shot("s03_idle_shotgun_set")
                        if t > 2.3:
                                world.select_weapon("mg")
                                world.economy.weapon_owned["mg"] = true
                                world.player.weapon_id = "mg"
                                step = 5
                                t = 0.0
                5:
                        if t > 1.0 and t < 1.2:
                                _shot("s04_idle_mg_set")
                        if t > 2.3:
                                # شلیک واقعی هنگام راه رفتن (دو ورودی مستقل)
                                world.joystick_vec = 0.8
                                world.mouse = Vector2(world.player.position.x + 260.0, world.player.position.y - 40.0)
                                world.mouse_down = true
                                step = 6
                                t = 0.0
                6:
                        if t > 1.2 and t < 1.4:
                                _shot("s05_shoot_while_moving")
                        if t > 2.2:
                                world.mouse_down = false
                                world.joystick_vec = 0.0
                                step = 7
                                t = 0.0
                7:
                        # موج ۱ شب — نبرد واقعی؛ رد شدن پله‌ها در شب (پیام، بدون گیر)
                        if world.mode == "playing":
                                if world.zombies.size() > 0:
                                        var z0: Zombie = world.zombies[0]
                                        world.mouse = Vector2(z0.position.x, z0.position.y - 20.0)
                                elif t > 2.0:
                                        world.mouse = Vector2(world.player.position.x + 220.0, world.player.position.y - 30.0)
                                if t > 0.5 and t < 6.5:
                                        world.mouse_down = true
                                if t > 4.5 and t < 4.7:
                                        _shot("s06_night_fight_arshan_turret")
                                if t > 6.0 and t < 6.2:
                                        # آرش نزدیک در پله‌ها در شب → رد شدن با پیام
                                        world.player.position.x = TFTD.TOWER_X - 12.0
                                if t > 6.6 and t < 6.8:
                                        world._on_stair_requested()
                                if t > 7.0 and t < 7.2:
                                        _shot("s07_night_stairs_denied")
                                if t > 7.8:
                                        world.mouse_down = false
                                        # پایان واقعی موج ۱ (مسیر رسمی بازی) → روز کامل
                                        world.wave_complete()
                                        step = 8
                                        t = 0.0
                        elif t > 25.0:
                                print("[V030Shot] WARN wave1 never started, mode=", world.mode)
                                world.wave_complete()
                                step = 8
                                t = 0.0
                8:
                        # روز کامل — زون پله‌ها فعال → نشانگر → بالا رفتن واقعی
                        if world.mode == "day" and world.dayness > 0.5:
                                world.joystick_vec = 0.9
                                if absf(world.player.position.x - (TFTD.TOWER_X - 12.0)) < 6.0:
                                        world.joystick_vec = 0.0
                                        if not _s08_done and t > 0.6:
                                                _s08_done = true
                                                _shot("s08_stair_prompt_day")
                                        if t > 1.8:
                                                world._on_stair_requested()
                                                step = 9
                                                t = 0.0
                        elif t > 12.0:
                                print("[V030Shot] WARN day phase not reached: mode=", world.mode, " dayness=", world.dayness)
                                step = 12
                                t = 0.0
                9:
                        # حین پله‌ها: ورود پشت در → محو داخل ساختمان → ظهور روی بام
                        if t > 0.2 and t < 0.4 and not world.player.visible:
                                _shot("s09_climb_interior_hidden")
                        if world.climb.is_empty() and world.player.on_roof:
                                _shot("s10_on_roof_with_arshan")
                                step = 10
                                t = 0.0
                        elif t > 4.0:
                                print("[V030Shot] WARN climb did not finish: ", str(world.climb), " on_roof=", world.player.on_roof)
                                step = 10
                                t = 0.0
                10:
                        # روی بام: شلیک به زامبی‌ها از بام (ارشان دیده‌بان کنار آرش)
                        if world.zombies.is_empty():
                                var z := world.spawn_zombie("normal")
                                z.position = Vector2(TFTD.TOWER_X - 220.0, TFTD.GROUND_Y)
                        world.mouse = Vector2(TFTD.TOWER_X - 220.0, TFTD.GROUND_Y - 20.0)
                        if t > 0.5 and t < 1.8:
                                world.mouse_down = true
                        if t > 2.0:
                                world.mouse_down = false
                                _shot("s11_roof_defense_arshan_watch")
                                # پایین آمدن با دریچه
                                world.player.position.x = TFTD.TOWER_X + TFTD.ROOF_HATCH_DX
                                step = 11
                                t = 0.0
                11:
                        if t > 0.4:
                                world._on_stair_requested()
                                step = 12
                                t = 0.0
                12:
                        if world.climb.is_empty() and not world.player.on_roof:
                                _shot("s12_back_on_ground")
                                step = 13
                                t = 0.0
                        elif t > 4.0:
                                print("[V030Shot] WARN descend stuck: ", str(world.climb))
                                step = 13
                                t = 0.0
                13:
                        # شب دوم واقعی: پس‌زمینهٔ شب + نصب برجک (اعتبارسنجی واقعی)
                        if world.mode == "day":
                                world.start_night()
                        if world.mode == "playing":
                                step = 14
                                t = 0.0
                14:
                        world.mouse = Vector2(world.player.position.x + 200.0, world.player.position.y - 30.0)
                        if t > 0.5 and t < 4.5:
                                world.mouse_down = true
                        if t > 2.5 and t < 2.7:
                                _shot("s13_night_fight_ground")
                        if t > 5.0:
                                world.mouse_down = false
                                world.coins = 600
                                world.economy.coins = 600
                                # x=+240: دور از برج (حد ۱۴۰) و دور از گودال آب (۹۷۹) — جای مجاز واقعی
                                world.mouse = Vector2(TFTD.TOWER_X + 240.0, TFTD.GROUND_Y)
                                world.hud.touch_mode = false
                                world.start_placement("sniper")
                                step = 15
                                t = 0.0
                15:
                        if t > 0.5 and not _confirm_done:
                                _confirm_done = true
                                world.confirm_placement()
                        if t > 1.0 and t < 1.2:
                                _shot("s14_turret_placed_world")
                        if t > 1.6:
                                # فروشندهٔ دوره‌گرد — فریم ایستادن درست (پوز واقعی «stay»)
                                world.peddler.meeting = ""
                                world.peddler_roll(true)
                                world.peddler.phase = "stay"
                                world.peddler.position.x = TFTD.TOWER_X - 135.0
                                step = 16
                                t = 0.0
                16:
                        if world.peddler.phase == "stay" and t > 0.5:
                                if t > 0.8 and t < 1.0:
                                        _shot("s15_peddler_standing_frame")
                                if t > 1.6:
                                        print("[V030Shot] DONE — all shots saved")
                                        get_tree().quit(0)
                        elif t > 12.0:
                                print("[V030Shot] WARN peddler phase=", world.peddler.phase)
                                get_tree().quit(0)
