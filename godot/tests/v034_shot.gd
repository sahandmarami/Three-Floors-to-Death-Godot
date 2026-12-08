extends Node
## v0.3.4 — پروب صوتی/گیم‌پلی برای ویدیوی ریلیز: صدای همهٔ سلاح‌ها + تجهیزات + پناهگاه
## اجرا: godot --path . --write-movie /tmp/v034_movie.avi --fixed-fps 30 res://tests/v034_shot.tscn
## ترتیب: کلت → شاتگان → مسلسل(۳ گلوله) → اهرمی آرشان → برجک مسلسل → برجک تک‌تیرانداز
##        → برجک یخ‌زن → برجک تسلا → برجک موشک → برجک شعله → مین (انفجار) → تیغ (اصابت)
##        → ورود/خروج پناهگاه → رگبار نهایی زامبی‌ها

var world: World
var t := 0.0
var step := 0
var events := {}

func _ready() -> void:
        print("[V034S] audio/gameplay shot started")
        var mus := AudioServer.get_bus_index("Music")
        if mus != -1:
                AudioServer.set_bus_mute(mus, true)
        GameConfig.night_hint_shown = true
        world = load("res://scenes/main.tscn").instantiate()
        add_child(world)

func _mark(ev: String) -> void:
        events[ev] = t
        print("[V034S] event %s at t=%.2fs" % [ev, t])

func _prep_night() -> void:
        world.coins = 900
        world.economy.coins = 900
        world.economy.weapon_owned["shotgun"] = true
        world.economy.weapon_owned["mg"] = true
        world.economy.bps["tesla"] = true
        world.economy.bps["missile"] = true
        world.economy.bps["flame"] = true
        world.zombies = []
        world._clear_zombies()
        world.spawn_queue = []
        world.player.position = Vector2(TFTD.TOWER_X - 240.0, TFTD.GROUND_Y)
        world.mouse = world.player.position + Vector2(220.0, -60.0)
        world.update_aim()

func _place(kind: String, x: float, y: float) -> void:
        world.placing = {}
        world.start_placement(kind)
        world.mouse = Vector2(x, y)
        world.placing.pos = world.mouse
        world._update_placement_state()
        world.confirm_placement()

func _process(dt: float) -> void:
        t += dt
        match step:
                0:
                        if t > 0.8:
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
                3:
                        if world.mode == "playing" and t > 0.5:
                                _prep_night()
                                step = 4; t = 0.0
                4: # کلت — M1911
                        if t > 0.4:
                                world.select_weapon("pistol")
                                world.fire_timer = 0.0
                                world.try_shoot()
                                _mark("pistol")
                                step = 5; t = 0.0
                5: # شاتگان — Model 12
                        if t > 1.2:
                                world.select_weapon("shotgun")
                                world.mouse = world.player.position + Vector2(240.0, -50.0)
                                world.update_aim()
                                world.fire_timer = 0.0
                                world.try_shoot()
                                _mark("shotgun")
                                step = 6; t = 0.0
                6: # مسلسل — AK-47 × ۳
                        if t > 1.4:
                                world.select_weapon("mg")
                                world.mouse = world.player.position + Vector2(220.0, -60.0)
                                world.update_aim()
                                world.fire_timer = 0.0
                                world.try_shoot()
                                _mark("mg1")
                                step = 7; t = 0.0
                7:
                        if t > 0.14:
                                world.fire_timer = 0.0
                                world.try_shoot()
                                _mark("mg2")
                                step = 8; t = 0.0
                8:
                        if t > 0.14:
                                world.fire_timer = 0.0
                                world.try_shoot()
                                _mark("mg3")
                                step = 9; t = 0.0
                9: # اهرمی آرشان
                        if t > 0.6:
                                world.arshan.position = Vector2(TFTD.TOWER_X + TFTD.ARSHAN_ROOF_DX, TFTD.TOWER_TOP_Y)
                                world.arshan.play_shot()
                                _mark("arshan")
                                step = 10; t = 0.0
                10: # برجک مسلسل — رگبار
                        if t > 1.0:
                                _place("gatling", TFTD.TOWER_X - 210.0, TFTD.GROUND_Y + 8.0)
                                var zg := world.spawn_zombie("normal")
                                zg.position = Vector2(TFTD.TOWER_X - 400.0, TFTD.GROUND_Y)
                                zg.hp = 30.0
                                _mark("gatling_barrage")
                                step = 11; t = 0.0
                11:
                        if t > 2.2:
                                _prep_night()
                                _mark("gatling_done")
                                step = 12; t = 0.0
                12: # برجک تک‌تیرانداز — تک‌ضرب سنگین
                        if t > 0.5:
                                _place("sniper", TFTD.TOWER_X + 200.0, TFTD.GROUND_Y + 8.0)
                                var zs := world.spawn_zombie("normal")
                                zs.position = Vector2(TFTD.TOWER_X + 430.0, TFTD.GROUND_Y)
                                zs.hp = 26.0
                                _mark("sniper_shot")
                                step = 13; t = 0.0
                13:
                        if t > 2.6:
                                _prep_night()
                                _mark("sniper_done")
                                step = 14; t = 0.0
                14: # برجک یخ‌زن — انرژی الکترونیکی
                        if t > 0.5:
                                _place("frost", TFTD.TOWER_X - 250.0, TFTD.GROUND_Y + 8.0)
                                var zf := world.spawn_zombie("normal")
                                zf.position = Vector2(TFTD.TOWER_X - 380.0, TFTD.GROUND_Y)
                                zf.hp = 60.0
                                _mark("frost_shot")
                                step = 15; t = 0.0
                15:
                        if t > 2.2:
                                _prep_night()
                                step = 16; t = 0.0
                16: # برجک تسلا — آذرخش
                        if t > 0.5:
                                _place("tesla", TFTD.TOWER_X - 260.0, TFTD.GROUND_Y + 8.0)
                                var zt := world.spawn_zombie("normal")
                                zt.position = Vector2(TFTD.TOWER_X - 350.0, TFTD.GROUND_Y)
                                zt.hp = 60.0
                                _mark("tesla_zap")
                                step = 17; t = 0.0
                17:
                        if t > 2.4:
                                _prep_night()
                                step = 18; t = 0.0
                18: # برجک موشک — پرتاب + انفجار
                        if t > 0.5:
                                _place("missile", TFTD.TOWER_X + 250.0, TFTD.GROUND_Y + 8.0)
                                var zm := world.spawn_zombie("normal")
                                zm.position = Vector2(TFTD.TOWER_X + 420.0, TFTD.GROUND_Y)
                                zm.hp = 60.0
                                _mark("missile_launch")
                                step = 19; t = 0.0
                19:
                        if t > 3.0:
                                _prep_night()
                                step = 20; t = 0.0
                20: # برجک شعله‌افکن
                        if t > 0.5:
                                _place("flame", TFTD.TOWER_X - 250.0, TFTD.GROUND_Y + 8.0)
                                var zfl := world.spawn_zombie("normal")
                                zfl.position = Vector2(TFTD.TOWER_X - 330.0, TFTD.GROUND_Y)
                                zfl.hp = 60.0
                                _mark("flame_shot")
                                step = 21; t = 0.0
                21:
                        if t > 2.6:
                                _prep_night()
                                step = 22; t = 0.0
                22: # مین — نصب روی جاده + زامبی رد می‌شود → انفجار
                        if t > 0.5:
                                _place("mine", TFTD.TOWER_X - 190.0, TFTD.GROUND_Y - 6.0)
                                var zn := world.spawn_zombie("normal")
                                zn.position = Vector2(TFTD.TOWER_X - 380.0, TFTD.GROUND_Y)
                                zn.hp = 30.0
                                _mark("mine_armed")
                                step = 23; t = 0.0
                23:
                        if t > 2.6:
                                _prep_night()
                                step = 24; t = 0.0
                24: # تیغ خاردار — نصب + عبور زامبی
                        if t > 0.5:
                                _place("blade", TFTD.TOWER_X - 190.0, TFTD.GROUND_Y - 6.0)
                                var zb := world.spawn_zombie("normal")
                                zb.position = Vector2(TFTD.TOWER_X - 360.0, TFTD.GROUND_Y)
                                zb.hp = 40.0
                                _mark("blade_placed")
                                step = 25; t = 0.0
                25:
                        if t > 2.6:
                                _prep_night()
                                world.zombies = []
                                world._clear_zombies()
                                world.spawn_queue = []
                                step = 26; t = 0.0
                26: # پناهگاه — ورود دیده‌شده
                        if t > 0.5:
                                world.player.position = Vector2(TFTD.TOWER_X + 42.0, TFTD.GROUND_Y)
                                world.player.control_lock = false
                                var zd := world.spawn_zombie("normal")
                                zd.position = Vector2(TFTD.TOWER_X + 160.0, TFTD.GROUND_Y)
                                zd.hp = 999999.0
                                zd.max_hp = 999999.0
                                world.spawn_queue = []
                                world._on_shelter_requested()
                                _mark("shelter_enter")
                                step = 27; t = 0.0
                27:
                        if t > 2.6:
                                world._on_shelter_requested()
                                _mark("shelter_exit")
                                step = 28; t = 0.0
                28: # رگبار پایانی — چند زامبی + رگبار برجک‌ها
                        if t > 2.6:
                                world.shelter_state = ""
                                world.player.modulate.a = 1.0
                                world.player.control_lock = false
                                world.player.position = Vector2(TFTD.TOWER_X - 200.0, TFTD.GROUND_Y)
                                world.select_weapon("mg")
                                for i in range(4):
                                        var zf2 := world.spawn_zombie("normal")
                                        zf2.position = Vector2(TFTD.TOWER_X - 500.0 - i * 60.0, TFTD.GROUND_Y)
                                _mark("finale")
                                step = 29; t = 0.0
                29:
                        if t > 3.5:
                                print("[V034S] done — events: " + str(events))
                                get_tree().quit()
