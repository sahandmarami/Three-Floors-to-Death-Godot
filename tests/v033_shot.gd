extends Node
## v0.3.3 — پروب صوتی: شلیک «هر تفنگ» با صدای اختصاصی واقعی + ضبط Movie Maker
## ترتیب: کلت → شاتگان → مسلسل (۳ گلوله) → اهرمی آرشان → برجک مسلسل → برجک تک‌تیرانداز
## اجرا: TFTD_FORCE_TOUCH=1 godot --path . --write-movie /tmp/v033_movie.avi --fixed-fps 30 res://tests/v033_shot.tscn
## خروجی: /tmp/v033_movie.avi (ویدیو+صدا) + لاگ دقیق زمان هر شلیک (t محلی = زمان فیلم)

var world: World
var t := 0.0
var step := 0
var events := {}           # نام رویداد → زمان محلی (ثانیه) — برای تحلیل صدای ضبط‌شده

func _ready() -> void:
        print("[V033] audio probe started | touch=", OS.get_environment("TFTD_FORCE_TOUCH"))
        # موسیقی پس‌زمینه بی‌صدا — گذرای شلیک تمیز شنیده و اندازه‌گیری شود
        var mus := AudioServer.get_bus_index("Music")
        if mus != -1:
                AudioServer.set_bus_mute(mus, true)
        world = load("res://scenes/main.tscn").instantiate()
        add_child(world)

func _mark(ev: String) -> void:
        events[ev] = t
        print("[V033] event %s at t=%.2fs" % [ev, t])

func _process(dt: float) -> void:
        t += dt
        match step:
                0:
                        if t > 0.8:
                                GameConfig.night_hint_shown = true
                                world.start_game()
                                step = 1; t = 0.0
                1:
                        if t > 1.2 and world.mode == "intro":
                                var ev := InputEventKey.new()
                                ev.keycode = KEY_ESCAPE
                                Input.parse_input_event(ev)
                                step = 2; t = 0.0
                2:
                        if world.mode == "intermission" or world.mode == "day":
                                world.start_night()
                                step = 3; t = 0.0
                3: # آماده‌سازی: خرید اسلحه‌ها + هدف سمت راست + جلوگیری از مزاحمت زامبی‌های موج
                        if t > 0.6:
                                world.coins = maxi(world.coins, 600)
                                world.economy.coins = world.coins
                                world.economy.weapon_owned["shotgun"] = true
                                world.economy.weapon_owned["mg"] = true
                                world.zombies = []
                                world.player.position = Vector2(TFTD.TOWER_X - 260.0, TFTD.GROUND_Y)
                                var zr := world.spawn_zombie("normal")
                                zr.position = Vector2(world.player.position.x + 320.0, TFTD.GROUND_Y)
                                world.mouse = world.player.position + Vector2(220.0, -60.0)
                                world.update_aim()
                                step = 4; t = 0.0
                4: # ۱) کلت — M1911
                        if t > 0.4:
                                world.select_weapon("pistol")
                                world.fire_timer = 0.0
                                world.try_shoot()
                                _mark("pistol")
                                step = 5; t = 0.0
                5: # ۲) شاتگان — Model 12
                        if t > 1.2:
                                world.select_weapon("shotgun")
                                world.mouse = world.player.position + Vector2(240.0, -50.0)
                                world.update_aim()
                                world.fire_timer = 0.0
                                world.try_shoot()
                                _mark("shotgun")
                                step = 6; t = 0.0
                6: # ۳) مسلسل — AK-47 (سه گلوله با فاصلهٔ نرخ خودکار)
                        if t > 1.4:
                                world.select_weapon("mg")
                                world.mouse = world.player.position + Vector2(220.0, -60.0)
                                world.update_aim()
                                world.fire_timer = 0.0
                                world.try_shoot()
                                _mark("mg1")
                                step = 7; t = 0.0
                7:
                        if t > 0.24:
                                world.fire_timer = 0.0
                                world.try_shoot()
                                _mark("mg2")
                                step = 8; t = 0.0
                8:
                        if t > 0.24:
                                world.fire_timer = 0.0
                                world.try_shoot()
                                _mark("mg3")
                                step = 9; t = 0.0
                9: # ۴) اهرمی آرشان — S&W 642 (گین ۰٫۷؛ همیشه کم‌صداتر از آرش)
                        if t > 1.2:
                                var zb := world.spawn_zombie("normal")
                                zb.position = Vector2(world.arshan.position.x - 240.0, TFTD.GROUND_Y)
                                world.arshan.aim_angle = PI   # شلیک به چپ
                                world.arshan.play_shot()
                                _mark("arshan")
                                step = 10; t = 0.0
                10: # ۵) برجک مسلسل — PPSh-41
                        if t > 1.6:
                                world.coins = maxi(world.coins, 600)
                                world.economy.coins = world.coins
                                world.start_placement("gatling")
                                step = 11; t = 0.0
                11:
                        if t > 0.4:
                                world.placing.pos = Vector2(TFTD.TOWER_X + 150.0, TFTD.GROUND_Y - 8.0)
                                world._update_placement_state()
                                world.confirm_placement()
                                var zg := world.spawn_zombie("normal")
                                zg.position = Vector2(TFTD.TOWER_X + 290.0, TFTD.GROUND_Y)
                                _mark("gatling_placed")
                                step = 12; t = 0.0
                12: # صبر برای چند رگبار برجک مسلسل
                        if t > 2.2:
                                _mark("gatling_fired_window")
                                step = 13; t = 0.0
                13: # ۶) برجک تک‌تیرانداز — Mosin Nagant
                        if t > 0.4:
                                world.start_placement("sniper")
                                step = 14; t = 0.0
                14:
                        if t > 0.4:
                                world.placing.pos = Vector2(TFTD.TOWER_X - 210.0, TFTD.GROUND_Y - 8.0)
                                world._update_placement_state()
                                world.confirm_placement()
                                var zs := world.spawn_zombie("normal")
                                zs.position = Vector2(TFTD.TOWER_X - 390.0, TFTD.GROUND_Y)
                                _mark("sniper_placed")
                                step = 15; t = 0.0
                15: # صبر برای شلیک اسنایپر (نرخ ۲٫۱۵ ثانیه) + ثبت پایان
                        if t > 4.5:
                                _mark("end")
                                var played := []
                                for p in world.audio._pool:
                                        if p.stream != null:
                                                var sname := ""
                                                for k in world.audio.GUN_SFX:
                                                        if world.audio.GUN_SFX[k] == p.stream.resource_path:
                                                                sname = k
                                                played.append(sname if sname != "" else p.stream.resource_path.get_file())
                                print("[V033] pool streams used: ", played)
                                print("[V033] events: ", JSON.stringify(events))
                                print("[V033] done ✓")
                                get_tree().quit()
