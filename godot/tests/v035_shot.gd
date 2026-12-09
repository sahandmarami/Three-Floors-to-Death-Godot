extends Node
## v0.3.5 — دموی ضبط ویدیوی ریلیز: نمایش ریشه‌ای اصلاحات این نسخه
## ---------------------------------------------------------------------------
## ترتیب: منو → شروع → فروشگاه باز/خرید شاتگان/بستن با سربرگ → حرکت آرش
##        → نصب برجک با پیش‌نمایش شبح (جابه‌جایی + تأیید) → نصب مین با نوار
##        → انفجار مین زیر زامبی → گاز زامبی (نوار سلامتی بالای سر آرش)
##        → شلیک چپ/راست → مکث/ادامه → کوله → گذار شب → دفاع برجک‌ها → پایان
## اجرا: godot --path . --write-movie /tmp/v035_movie.avi --fixed-fps 30 res://tests/v035_shot.tscn

var world: World
var t := 0.0
var step := 0
var events := {}

func _ready() -> void:
        process_mode = Node.PROCESS_MODE_ALWAYS   # حین مودال فروشگاه/مکث هم دمو ادامه یابد
        print("[V035S] shot started")
        var mus := AudioServer.get_bus_index("Music")
        if mus != -1:
                AudioServer.set_bus_mute(mus, true)
        GameConfig.night_hint_shown = true
        world = load("res://scenes/main.tscn").instantiate()
        add_child(world)

func _mark(ev: String) -> void:
        events[ev] = t
        print("[V035S] event %s at t=%.2fs" % [ev, t])

func _prep_night() -> void:
        world.coins = 900
        world.economy.coins = 900
        world.economy.weapon_owned["shotgun"] = true
        world.economy.weapon_owned["mg"] = true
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
                        if t > 0.5:
                                world.start_game()
                                step = 1; t = 0.0
                1:
                        if t > 1.0 and world.mode == "intro":
                                var ev := InputEventKey.new()
                                ev.keycode = KEY_ESCAPE
                                Input.parse_input_event(ev)
                                step = 2; t = 0.0
                2:
                        if world.mode == "intermission" or world.mode == "day":
                                step = 3; t = 0.0
                3:
                        if world.mode == "playing" and t > 0.3:
                                world.coins = 600
                                world.economy.coins = 600
                                _mark("night1")
                                step = 4; t = 0.0
                4: # فروشگاه باز (مودال)
                        if t > 1.0:
                                world.shop.toggle_from_key()
                                world.shop.tab = "wpn"
                                world.shop.refresh()
                                _mark("shop_open")
                                step = 5; t = 0.0
                5: # خرید شاتگان از کاشی
                        if t > 1.2:
                                world.shop._on_tile("shotgun")
                                _mark("buy_shotgun")
                                step = 6; t = 0.0
                6: # بستن با سربرگ — بدون هنگ
                        if t > 1.0:
                                world.shop.head_btn.pressed.emit()
                                _mark("shop_close_head")
                                step = 7; t = 0.0
                7: # حرکت آرش — بازی ادامه دارد
                        if t > 0.4:
                                world.joystick_vec = 1.0
                                _mark("arash_moves")
                                step = 8; t = 0.0
                8:
                        if t > 1.1:
                                world.joystick_vec = 0.0
                                world.mouse = world.player.position + Vector2(260.0, -40.0)
                                world.update_aim()
                                step = 9; t = 0.0
                9: # پیش‌نمایش شبح برجک + جابه‌جایی
                        if t > 0.4:
                                world.start_placement("sniper")
                                world.placing.pos = Vector2(TFTD.TOWER_X - 200.0, TFTD.GROUND_Y + 10.0)
                                world._update_placement_state()
                                _mark("ghost_preview")
                                step = 10; t = 0.0
                10:
                        if t > 1.0:
                                world.placing.pos = Vector2(TFTD.TOWER_X - 300.0, TFTD.GROUND_Y + 10.0)
                                world._update_placement_state()
                                _mark("ghost_move")
                                step = 11; t = 0.0
                11: # تأیید نصب
                        if t > 0.9:
                                world.confirm_placement()
                                _mark("turret_confirmed")
                                step = 12; t = 0.0
                12: # مین با نوار تأیید
                        if t > 1.0:
                                _place("mine", TFTD.TOWER_X - 420.0, TFTD.GROUND_Y - 6.0)
                                _mark("mine_placed")
                                step = 13; t = 0.0
                13: # زامبی به سمت مین
                        if t > 0.5:
                                var z := world.spawn_zombie("normal")
                                z.position = Vector2(30.0, TFTD.GROUND_Y)
                                z.hp = 60.0
                                world.spawn_queue = []
                                _mark("zombie_to_mine")
                                step = 14; t = 0.0
                14:
                        if t > 1.8:
                                _mark("mine_zone")
                                step = 15; t = 0.0
                15: # گاز زامبی → نوار سلامتی بالای سر آرش
                        if t > 0.5:
                                var zb := world.spawn_zombie("normal")
                                zb.position = Vector2(world.player.position.x + 40.0, TFTD.GROUND_Y)
                                zb.hp = 999999.0
                                zb.max_hp = 999999.0
                                world.spawn_queue = []
                                world.player_iframe = 0.0
                                _mark("bite_hp_bar")
                                step = 16; t = 0.0
                16:
                        if t > 1.0:
                                _mark("hp_bar_visible")
                                step = 17; t = 0.0
                17: # شلیک چپ و راست
                        if t > 0.4:
                                world.mouse = world.player.position + Vector2(-320.0, -30.0)
                                world.update_aim()
                                world.fire_timer = 0.0
                                world.try_shoot()
                                _mark("shoot_left")
                                step = 18; t = 0.0
                18:
                        if t > 0.9:
                                world.select_weapon("shotgun")
                                world.mouse = world.player.position + Vector2(320.0, -34.0)
                                world.update_aim()
                                world.fire_timer = 0.0
                                world.try_shoot()
                                _mark("shoot_right")
                                step = 19; t = 0.0
                19: # مکث/ادامه
                        if t > 1.0:
                                world._on_pause_pressed()
                                _mark("pause_open")
                                step = 20; t = 0.0
                20:
                        if t > 1.1:
                                world._on_pause_pressed()
                                _mark("resume")
                                step = 21; t = 0.0
                21: # گذار شب — بدون هنگ
                        if t > 0.9:
                                world.zombies = []
                                world._clear_zombies()
                                world.spawn_queue = []
                                world.mode = "day"
                                world.dayness = 1.0
                                world.day_target = 1.0
                                world.going_night = false
                                world.wave = 1
                                world.start_night()
                                _mark("dusk_start")
                                step = 22; t = 0.0
                22:
                        if world.mode == "playing":
                                _mark("night2_started")
                                _prep_night()
                                for i in range(5):
                                        var z2 := world.spawn_zombie("normal")
                                        z2.position = Vector2(20.0 + i * 40.0, TFTD.GROUND_Y)
                                world.spawn_queue = []
                                step = 23; t = 0.0
                23: # رگبار نهایی
                        if t > 0.9:
                                world.select_weapon("mg")
                                world.mouse = world.player.position + Vector2(-400.0, -30.0)
                                world.update_aim()
                                world.fire_hold = true
                                _mark("finale_mg")
                                step = 24; t = 0.0
                24:
                        if t > 2.4:
                                world.fire_hold = false
                                _mark("done")
                                print("[V035S] done — events: " + str(events))
                                step = 25; t = 0.0
                25:
                        if t > 0.8:
                                get_tree().quit()
