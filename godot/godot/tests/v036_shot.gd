extends Node
## v0.3.6 — دموی ضبط ویدیوی ریلیز: نمایش ۸ اصلاح این نسخه
## ---------------------------------------------------------------------------
## ترتیب: منو → شروع → پس‌زمینهٔ ویدیویی روز (نوار زمین اصلاح‌شده) → تلهٔ پایهٔ
##   دیده‌شده → پنل ساخت‌وساز زیر نوار بالا (بدون هم‌پوشانی) → راهنمای کاشت مین +
##   نوار انصراف → شلیک چپ/راست از نوک لوله → مرگ جسدِ کوتاه زامبی → تنظیمات
##   داخل توقف (اولین کلیک) → گذار شب ویدیویی → پایان شب ۶: ترک برج + گردوغبار →
##   گذار کوتاه → پیروزی
## اجرا: godot --path . --write-movie /tmp/v036_movie.avi --fixed-fps 30 res://tests/v036_shot.tscn

var world: World
var t := 0.0
var step := 0
var events := {}

func _ready() -> void:
        process_mode = Node.PROCESS_MODE_ALWAYS
        print("[V036S] shot started")
        var mus := AudioServer.get_bus_index("Music")
        if mus != -1:
                AudioServer.set_bus_mute(mus, true)
        GameConfig.night_hint_shown = true
        world = load("res://scenes/main.tscn").instantiate()
        add_child(world)

func _mark(ev: String) -> void:
        events[ev] = t
        print("[V036S] event %s at t=%.2fs" % [ev, t])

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

func _first_toggle() -> Control:
        for n in world.hud.settings_overlay.find_children("*", "Control", true, false):
                if n is Hud.ToggleSwitch:
                        return n
        return null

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
                3: # صحنهٔ روز با پس‌زمینهٔ ویدیویی + نوار زمین اصلاح‌شده + تلهٔ پایهٔ دیده‌شده
                        if world.mode == "playing" and t > 0.3:
                                world.coins = 600
                                world.economy.coins = 600
                                world.economy.upgrades.trap = 1
                                world.trap.queue_redraw()
                                _mark("day_video_bg_strip_fixed")
                                step = 4; t = 0.0
                4: # تلهٔ پایه زیر برج — دو طرف پایه
                        if t > 1.2:
                                _mark("base_trap_visible")
                                step = 5; t = 0.0
                5: # پنل ساخت‌وساز — زیر نوار بالا، بدون هم‌پوشانی
                        if t > 0.4:
                                world.shop.toggle_from_key()
                                world.shop.tab = "tur"
                                world.shop.refresh()
                                _mark("shop_panel_below_topbar")
                                step = 6; t = 0.0
                6:
                        if t > 1.3:
                                world.shop.head_btn.pressed.emit()
                                _mark("shop_closed_clean")
                                step = 7; t = 0.0
                7: # انتخاب مین از تب برجک‌ها → راهنمای شفاف + نوار انصراف
                        if t > 0.5:
                                world.start_placement("mine")
                                world.mouse = Vector2(TFTD.TOWER_X - 420.0, TFTD.GROUND_Y - 6.0)
                                world.placing.pos = world.mouse
                                world._update_placement_state()
                                _mark("mine_guide_and_cancel_bar")
                                step = 8; t = 0.0
                8:
                        if t > 1.5:
                                _mark("mine_ghost_shown")
                                step = 9; t = 0.0
                9: # انصراف — پیش‌نمایش پاک می‌شود، بدون هزینه
                        if t > 0.4:
                                world.cancel_placement(true)
                                _mark("mine_cancelled")
                                step = 10; t = 0.0
                10: # شلیک چپ — گلوله دقیقاً از نوک لوله
                        if t > 0.6:
                                world.mouse = world.player.position + Vector2(-330.0, -34.0)
                                world.update_aim()
                                world.fire_timer = 0.0
                                world.try_shoot()
                                _mark("shoot_left_from_tip")
                                step = 11; t = 0.0
                11:
                        if t > 0.9:
                                world.mouse = world.player.position + Vector2(330.0, -34.0)
                                world.update_aim()
                                world.fire_timer = 0.0
                                world.try_shoot()
                                _mark("shoot_right_from_tip")
                                step = 12; t = 0.0
                12: # مرگ تمیز زامبی — جسد ۰٫۳ ثانیه‌ای
                        if t > 0.9:
                                var z := world.spawn_zombie("normal")
                                z.position = world.player.position + Vector2(240.0, TFTD.GROUND_Y)
                                z.hp = 3.0
                                world.spawn_queue = []
                                world.mouse = z.position + Vector2(-10, -30)
                                world.update_aim()
                                world.fire_timer = 0.0
                                world.try_shoot()
                                _mark("corpse_fade_start")
                                step = 13; t = 0.0
                13:
                        if t > 0.8:
                                _mark("corpse_gone_quick")
                                step = 14; t = 0.0
                14: # توقف → تنظیمات → کلید با اولین کلیک
                        if t > 0.6:
                                world._on_pause_pressed()
                                _mark("pause_open")
                                step = 15; t = 0.0
                15:
                        if t > 1.0:
                                world.hud._open_settings("pause")
                                _mark("settings_open")
                                step = 16; t = 0.0
                16:
                        if t > 0.9:
                                var tg := _first_toggle()
                                if tg != null:
                                        var tev := InputEventScreenTouch.new()
                                        tev.pressed = true
                                        tev.index = 0
                                        tg._gui_input(tev)
                                        _mark("toggle_first_click")
                                step = 17; t = 0.0
                17:
                        if t > 1.0:
                                world.hud._close_settings()
                                world._on_pause_pressed()
                                _mark("resumed")
                                step = 18; t = 0.0
                18: # گذار شب ویدیویی
                        if t > 0.8:
                                _prep_night()
                                world.mode = "day"
                                world.dayness = 1.0
                                world.day_target = 1.0
                                world.going_night = false
                                world.wave = 1
                                world.start_night()
                                _mark("dusk_video")
                                step = 19; t = 0.0
                19:
                        if world.mode == "playing":
                                _mark("night_started")
                                for i in range(4):
                                        var z2 := world.spawn_zombie("normal")
                                        z2.position = Vector2(30.0 + i * 42.0, TFTD.GROUND_Y)
                                world.spawn_queue = []
                                step = 20; t = 0.0
                20: # رگبار شب
                        if t > 1.2:
                                world.select_weapon("mg")
                                world.mouse = world.player.position + Vector2(-420.0, -30.0)
                                world.update_aim()
                                world.fire_hold = true
                                _mark("night_burst")
                                step = 21; t = 0.0
                21:
                        if t > 2.0:
                                world.fire_hold = false
                                # پایان شب ۶ — بیتِ فرار: ترک برج + گردوغبار (بدون صفحهٔ پیروزیِ فوری)
                                world.zombies = []
                                world._clear_zombies()
                                world.spawn_queue = []
                                world.mode = "playing"
                                world.wave = 6
                                world._chapter1_end()
                                _mark("chapter_end_dialog")
                                step = 22; t = 0.0
                22:
                        if t > 2.2:
                                world.subs.hide_now()
                                world._on_subs_advanced()
                                _mark("escape_beat_start")
                                step = 23; t = 0.0
                23:
                        if t > 1.0:
                                _mark("escape_beat_cracks_dust")
                                step = 24; t = 0.0
                24:
                        if world.mode == "victory":
                                _mark("victory_after_escape")
                                step = 25; t = 0.0
                25:
                        if t > 1.4:
                                print("[V036S] done — events: " + str(events))
                                step = 26; t = 0.0
                26:
                        if t > 0.6:
                                get_tree().quit()
