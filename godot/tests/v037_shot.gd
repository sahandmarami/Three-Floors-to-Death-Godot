extends Node
## v0.3.7 — پروب تصویری: مستندسازی ۶ اصلاح این نسخه با اسکرین‌شات واقعی
## ---------------------------------------------------------------------------
## اجرا (با Xvfb):
##   DISPLAY=:77 godot --path . --rendering-driver opengl3 res://tests/v037_shot.tscn
## خروجی: /tmp/v037_shots/*.png
## نکته: هر اسنپ با await انجام می‌شود و با _busy از اجرای دوبارهٔ همان گام
## در فریم‌های منتظر جلوگیری می‌شود (وگرنه اکشنِ بعد از اسنپ زودتر اجرا می‌شد).

var world: World
var t := 0.0
var step := 0
var _busy := false
const OUT := "/tmp/v037_shots"

func _ready() -> void:
        process_mode = Node.PROCESS_MODE_ALWAYS
        DirAccess.make_dir_recursive_absolute(OUT)
        print("[V037S] shot started")
        GameConfig.night_hint_shown = true
        GameConfig.touch_controls_on = true
        world = load("res://scenes/main.tscn").instantiate()
        add_child(world)

func _snap(name: String) -> void:
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png("%s/%s.png" % [OUT, name])
        print("[V037S] snap ", name)

func _process(_dt: float) -> void:
        if _busy:
                return
        t += _dt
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
                        if world.mode == "playing" or world.mode == "intermission" or world.mode == "day":
                                world.coins = 900
                                world.economy.coins = 900
                                world.economy.upgrades.trap = 1
                                world.economy.weapon_owned["shotgun"] = true
                                world.economy.weapon_owned["mg"] = true
                                world._add_trap("mine", TFTD.TOWER_X - 380.0, 6)
                                step = 3; t = 0.0
                3: # صحنهٔ کنترل‌ها: جوی‌استیک + دکمهٔ شلیک (تنظیم روشن روی دسکتاپ)
                        if t > 0.8:
                                world.hud._process(0.016)
                                _busy = true
                                await _snap("v037_controls_joystick_fire")
                                _busy = false
                                step = 4; t = 0.0
                4: # شلیک — جرقه دقیقاً روی نوک لوله + پوکه از محل سلاح
                        if t > 0.4:
                                world.player.position = Vector2(TFTD.TOWER_X + 240.0, TFTD.GROUND_Y)
                                world.mouse = world.player.position + Vector2(260.0, -50.0)
                                world.economy.current_weapon = "pistol"
                                world.fire_timer = 0.0
                                world.try_shoot()
                                step = 5; t = 0.0
                5:
                        if t > 0.12:
                                _busy = true
                                await _snap("v037_muzzle_at_barrel_tip")
                                _busy = false
                                step = 6; t = 0.0
                6: # شلیک مسلسل — رگبار از نوک لوله
                        if t > 0.4:
                                world.economy.current_weapon = "mg"
                                world.fire_timer = 0.0
                                world.mouse = world.player.position + Vector2(240.0, -70.0)
                                world.try_shoot()
                                step = 7; t = 0.0
                7:
                        if t > 0.1:
                                _busy = true
                                await _snap("v037_mg_muzzle_at_barrel_tip")
                                _busy = false
                                step = 8; t = 0.0
                8: # تلهٔ پایهٔ بازطراحی‌شده + مین ظریف روی جاده
                        if t > 0.5:
                                world.player.position = Vector2(TFTD.TOWER_X - 190.0, TFTD.GROUND_Y)
                                world.mouse = world.player.position + Vector2(60.0, -30.0)
                                step = 9; t = 0.0
                9:
                        if t > 0.6:
                                _busy = true
                                await _snap("v037_trap_and_mine_visuals")
                                _busy = false
                                step = 10; t = 0.0
                10: # فروشگاه — تب برجک‌ها بدون «تیغ خاردار»
                        if t > 0.4:
                                world.shop.toggle_from_key()
                                world.shop.tab = "tur"
                                world.shop.refresh()
                                step = 11; t = 0.0
                11:
                        if t > 0.6 and world.shop.panel_open():
                                _busy = true
                                await _snap("v037_shop_no_blade_item")
                                _busy = false
                                world.shop.head_btn.pressed.emit()
                                step = 12; t = 0.0
                        elif t > 2.0:
                                print("[V037S] shop did not open! events=", world.events.describe())
                                world.shop.head_btn.pressed.emit()
                                step = 12; t = 0.0
                12: # تنظیمات — ردیف جدید «نمایش دکمه‌های کنترل»
                        if t > 0.4:
                                world.hud._open_settings("pause")
                                step = 13; t = 0.0
                13:
                        if t > 0.5:
                                _busy = true
                                await _snap("v037_settings_controls_row")
                                _busy = false
                                world.hud._close_settings()
                                step = 14; t = 0.0
                14: # دیالوگ داستانی + مکث — فریز فوری زیرنویس/صدا
                        if t > 0.4:
                                world.events.acquire("story", EventManager.St.DIALOGUE_ACTIVE)
                                world.subs.say("خط آزمایشی دیالوگ — باید با مکث فریز شود", "n", "", true)
                                step = 15; t = 0.0
                15:
                        if t > 0.6:
                                world._on_pause_pressed()
                                step = 16; t = 0.0
                16:
                        if t > 0.6:
                                _busy = true
                                await _snap("v037_pause_dialogue_frozen")
                                _busy = false
                                world._on_pause_pressed()
                                if world.events.is_owner("story"):
                                        world.events.release("story")
                                world.subs.hide_now()
                                step = 17; t = 0.0
                17: # فروشنده — فلیپ scale.x (ایستاده سمت راست برج، رو به برج)
                        if t > 0.5:
                                world.peddler.enter(0, -1)          # از راست آمده
                                world.peddler.position.x = TFTD.TOWER_X + 135.0
                                world.peddler.phase = "stay"
                                world.peddler.t = 1.0
                                world.player.position = Vector2(TFTD.TOWER_X + 40.0, TFTD.GROUND_Y)
                                step = 18; t = 0.0
                18:
                        if t > 0.8:
                                _busy = true
                                await _snap("v037_peddler_right_side_facing_tower")
                                _busy = false
                                step = 19; t = 0.0
                19:
                        if t > 0.3:
                                print("[V037S] done")
                                get_tree().quit()
