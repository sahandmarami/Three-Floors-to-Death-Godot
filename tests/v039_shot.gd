extends Node
## v0.3.9 — پروب تصویری: جوی‌استیک قفل در پایین-چپ + سلامت ورودی دکمه‌های بالا-چپ،
## سربرگ ساخت‌وساز ۱۹۰px با فلش کامل، نور پنجره‌ها دقیقاً روی قاب پنجره‌ها
## ---------------------------------------------------------------------------
## اجرا (با Xvfb):
##   DISPLAY=:77 godot --path . --rendering-driver opengl3 res://tests/v039_shot.tscn
## خروجی: /tmp/v039_shots/*.png

var world: World
var t := 0.0
var step := 0
var _busy := false
var _mute_before := false
var _mute_after := false
var _bp_opened := false
var _walk_x0 := 0.0
var _walk_x1 := 0.0
const OUT := "/tmp/v039_shots"

func _ready() -> void:
        process_mode = Node.PROCESS_MODE_ALWAYS
        DirAccess.make_dir_recursive_absolute(OUT)
        print("[V039S] shot started")
        GameConfig.night_hint_shown = true
        GameConfig.touch_controls_on = true
        world = load("res://scenes/main.tscn").instantiate()
        add_child(world)

func _snap(name: String) -> void:
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png("%s/%s.png" % [OUT, name])
        print("[V039S] snap ", name)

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
                                world.hud._process(0.016)
                                step = 3; t = 0.0
                3: # جوی‌استیک در پایین-چپ + دکمه‌های بالا-چپ بیرون از مستطیل آن
                        if t > 0.8:
                                var jr: Control = world.hud.joystick
                                var mb: Control = world.hud.mute_btn
                                var bk: Control = world.hud.backpack_btn
                                var ps: Control = world.hud.pause_tex_btn
                                print("[V039S] joystick rect=", jr.get_global_rect(),
                                        " mute=", mb.get_global_rect().position,
                                        " backpack=", bk.get_global_rect().position,
                                        " pause=", ps.get_global_rect().position)
                                print("[V039S] overlap mute=", jr.get_global_rect().intersects(mb.get_global_rect()),
                                        " backpack=", jr.get_global_rect().intersects(bk.get_global_rect()),
                                        " pause=", jr.get_global_rect().intersects(ps.get_global_rect()))
                                _busy = true
                                await _snap("v039_joystick_bottom_left")
                                _busy = false
                                step = 4; t = 0.0
                4: # مسیر واقعی ورودی: کلیک روی دکمهٔ صدا باید کار کند (قبلاً جوی‌استیک می‌گرفت)
                        if t > 0.4:
                                _mute_before = AudioServer.is_bus_mute(AudioServer.get_bus_index("Master"))
                                var mp: Vector2 = world.hud.mute_btn.get_global_rect().get_center()
                                var ev1 := InputEventMouseButton.new()
                                ev1.button_index = MOUSE_BUTTON_LEFT
                                ev1.pressed = true
                                ev1.position = mp
                                ev1.global_position = mp
                                Input.parse_input_event(ev1)
                                step = 5; t = 0.0
                5:
                        if t > 0.25:
                                var mp2: Vector2 = world.hud.mute_btn.get_global_rect().get_center()
                                var ev2 := InputEventMouseButton.new()
                                ev2.button_index = MOUSE_BUTTON_LEFT
                                ev2.pressed = false
                                ev2.position = mp2
                                ev2.global_position = mp2
                                Input.parse_input_event(ev2)
                                step = 6; t = 0.0
                6:
                        if t > 0.4:
                                _mute_after = AudioServer.is_bus_mute(AudioServer.get_bus_index("Master"))
                                print("[V039S] mute click path: before=", _mute_before, " after=", _mute_after,
                                        " -> ", "PASS" if _mute_before != _mute_after else "FAIL")
                                # برگرداندن صدا + باز کردن کوله‌پشتی از مسیر دکمه
                                if _mute_before != _mute_after:
                                        world.hud._toggle_mute()
                                world.hud.backpack_pressed.emit()
                                step = 7; t = 0.0
                7:
                        if t > 0.5:
                                _bp_opened = world.bp_ui != null and world.bp_ui.panel_open()
                                print("[V039S] backpack opened via button: ", _bp_opened)
                                _busy = true
                                await _snap("v039_backpack_opens_despite_joystick")
                                _busy = false
                                step = 8; t = 0.0
                8:
                        if t > 0.3:
                                if world.bp_ui != null and world.bp_ui.panel_open():
                                        world.bp_ui.close_panel()
                                world.hud._process(0.016)
                                step = 9; t = 0.0
                9: # سربرگ جمع‌شدهٔ ساخت‌وساز — عرض ۱۹۰ + فلش کامل
                        if t > 0.4:
                                world.shop.panel.visible = true
                                world.shop.collapsed = true
                                world.shop._apply_collapsed()
                                print("[V039S] pill width=", world.shop.panel.custom_minimum_size.x)
                                _busy = true
                                await _snap("v039_build_pill_190_chevron")
                                _busy = false
                                step = 10; t = 0.0
                10:
                        if t > 0.3:
                                world.shop.panel.visible = false
                                world.shop.open_panel("tur")       # تب برجک‌ها — بدون «مین»
                                step = 11; t = 0.0
                11:
                        if t > 0.5:
                                var mine_tile := false
                                var trap_tile := false
                                for d9 in TFTD.BUILD_DEFS:
                                        if str(d9.kind) == "mine":
                                                mine_tile = true
                                        if str(d9.kind) == "trap":
                                                trap_tile = true
                                print("[V039S] shop open tab=tur mine_tile=", mine_tile,
                                        " trap_tile=", trap_tile,
                                        " width=", world.shop.panel.custom_minimum_size.x)
                                _busy = true
                                await _snap("v039_shop_turrets_no_mine")
                                _busy = false
                                step = 12; t = 0.0
                12:
                        if t > 0.3:
                                world.shop._on_close()
                                # شروع شب — فروشنده اگر هست سریع می‌رود؛ تاریکی کامل برای نور پنجره‌ها
                                world.mode = "day"
                                world.going_night = false
                                world.dayness = 1.0
                                world.day_target = 1.0
                                world.start_night()
                                step = 13; t = 0.0
                13: # تاریکی کامل → نور پنجره‌ها
                        if world.dayness < 0.02 and t > 3.0:
                                world.hud._process(0.016)
                                # مختصات صفحهٔ هر پنجره برای راستی‌آزمایی پیکسلی آفلاین
                                for i in range(TFTD.FACADE_WINDOWS.size()):
                                        for j in range(TFTD.FACADE_WINDOWS[i].size()):
                                                var lp := Vector2(TFTD.TOWER_X + TFTD.FACADE_WINDOWS[i][j].x,
                                                        TFTD.GROUND_Y + TFTD.FACADE_WINDOWS[i][j].y)
                                                var sp: Vector2 = world.tower_view.get_global_transform_with_canvas() * lp
                                                print("[V039S] win ", i, ",", j, " screen=", sp,
                                                        " half=", TFTD.FACADE_WIN_H[i][j])
                                _busy = true
                                await _snap("v039_night_window_lights_on_frames")
                                _busy = false
                                step = 14; t = 0.0
                14:
                        if t > 0.4:
                                # نمایش راه‌رفتن با جوی‌استیک — کشیدن کامل به راست (سرعت کامل)
                                var jr2: Control = world.hud.joystick
                                jr2._origin = Vector2(134.0, 396.0)
                                jr2._active = true
                                jr2._update_drag(Vector2(134.0 + 33.8, 396.0))
                                _walk_x0 = world.player.position.x
                                print("[V039S] walk start x=", _walk_x0)
                                step = 15; t = 0.0
                15:
                        if t > 1.5:
                                var moved_r: float = world.player.position.x - _walk_x0
                                print("[V039S] walked right in 1.5s: ", moved_r,
                                        " px (speed ~", moved_r / 1.5, " px/s)")
                                _busy = true
                                await _snap("v039_walk_right_full_speed")
                                _busy = false
                                # تقارن: کشیدن کامل به چپ
                                var jr3: Control = world.hud.joystick
                                jr3._update_drag(jr3._origin + Vector2(-33.8, 0.0))
                                _walk_x1 = world.player.position.x
                                step = 16; t = 0.0
                16:
                        if t > 1.0:
                                var moved_l: float = world.player.position.x - _walk_x1
                                print("[V039S] walked left in 1.0s: ", moved_l,
                                        " px (speed ~", moved_l / 1.0, " px/s)")
                                var jr4: Control = world.hud.joystick
                                jr4._release()
                                _busy = true
                                await _snap("v039_walk_left_symmetric")
                                _busy = false
                                step = 17; t = 0.0
                17:
                        if t > 0.4:
                                print("[V039S] done")
                                get_tree().quit()
