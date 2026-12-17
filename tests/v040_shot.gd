extends Node
## v0.4.0 — پروب تصویری: همهٔ باگ‌های گزارش کاربر با رویدادهای لمسِ «واقعی» (device=0)
##  ① منو: لمس پس‌زمینه/گوشه راست بازی را شروع نمی‌کند؛ نوار لمسی نامرئی دکمه‌ها حذف
##  ② دومو‌لمسی: انگشت ۰ جوی‌استیک + انگشت ۱ شلیک/توقف — همه‌ی دکمه‌ها زنده
##  ③ تنظیمات: کلید قطع/وصل با جفتِ رویدادِ شبیه‌سازی‌شدهٔ اندروید دقیقاً یک بار
##  ④ جوی‌استیک پایین-چپ + دکمهٔ شلیک پایین-راست + ریست نگه‌داشتن هنگام توقف
## ---------------------------------------------------------------------------
## اجرا (با Xvfb):
##   DISPLAY=:77 godot --path . --write-movie ... res://tests/v040_shot.tscn
## خروجی: /tmp/v040_shots/*.png

var world: World
var t := 0.0
var step := 0
var _busy := false
var _sfx_before := true
var _sfx_after := true
var _walk_x0 := 0.0
var _walk_x1 := 0.0
var _tap_done := false
var _mid_snapped := false
const OUT := "/tmp/v040_shots"

func _ready() -> void:
        process_mode = Node.PROCESS_MODE_ALWAYS
        DirAccess.make_dir_recursive_absolute(OUT)
        print("[V040S] shot started")
        GameConfig.night_hint_shown = true
        GameConfig.touch_controls_on = true
        Economy.delete_save()
        world = load("res://scenes/main.tscn").instantiate()
        add_child(world)

func _snap(name: String) -> void:
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png("%s/%s.png" % [OUT, name])
        print("[V040S] snap ", name)

func _touch(pos: Vector2, idx: int, pressed: bool) -> void:
        var ev := InputEventScreenTouch.new()
        ev.device = 0
        ev.index = idx
        ev.pressed = pressed
        ev.position = pos
        Input.parse_input_event(ev)
        Input.flush_buffered_events()

func _drag(pos: Vector2, idx: int) -> void:
        var ev := InputEventScreenDrag.new()
        ev.device = 0
        ev.index = idx
        ev.position = pos
        Input.parse_input_event(ev)
        Input.flush_buffered_events()

func _process(_dt: float) -> void:
        if _busy:
                return
        t += _dt
        match step:
                0: # منوی اصلی — شات + اندازهٔ واقعی مستطیل دکمهٔ شروع (باید = تصویر باشد)
                        if t > 2.0:
                                var sb: Control = world.hud.menu_overlay.find_children("BtnStart", "", true, false)[0]
                                print("[V040S] BtnStart rect=", sb.get_global_rect(),
                                        " (تصویر ~۳۲۸×۹۶ — قبلاً ۴۲۳×۹۶)")
                                _busy = true
                                await _snap("v040_menu_main")
                                _busy = false
                                step = 1; t = 0.0
                1: # لمس پس‌زمینهٔ گوشهٔ بالا-راست → نباید بازی شروع شود
                        if t > 0.3:
                                _touch(Vector2(940, 40), 0, true)
                                _touch(Vector2(940, 40), 0, false)
                                step = 2; t = 0.0
                2:
                        if t > 0.4:
                                print("[V040S] background corner touch -> mode=", world.mode,
                                        " (باید menu بماند)")
                                # حالا تپ واقعی روی خود دکمهٔ شروع (انگشت ۰)
                                var sb: Control = world.hud.menu_overlay.find_children("BtnStart", "", true, false)[0]
                                var sc: Vector2 = sb.get_global_rect().get_center()
                                _touch(sc, 0, true)
                                _tap_done = false
                                step = 3; t = 0.0
                3:
                        if t > 0.25:
                                var sb: Control = world.hud.menu_overlay.find_children("BtnStart", "", true, false)[0]
                                var sc: Vector2 = sb.get_global_rect().get_center()
                                _touch(sc, 0, false)
                                step = 4; t = 0.0
                4:
                        if world.mode == "intro" and t > 0.6:
                                var ev := InputEventKey.new()
                                ev.keycode = KEY_ESCAPE
                                ev.pressed = true
                                Input.parse_input_event(ev)
                                Input.flush_buffered_events()
                                step = 5; t = 0.0
                5:
                        if world.mode == "playing" or world.mode == "intermission" or world.mode == "day":
                                world.coins = 900
                                world.economy.coins = 900
                                world.hud._process(0.016)
                                step = 6; t = 0.0
                6: # دومو‌لمسی: انگشت ۰ جوی‌استیک + کشیدن به راست، انگشت ۱ شلیک
                        if t > 0.8:
                                var jc: Vector2 = world.hud.joystick.get_global_rect().get_center()
                                var fc: Vector2 = world.hud.btn_fire.get_global_rect().get_center()
                                _touch(jc, 0, true)
                                _drag(jc + Vector2(30, 0), 0)
                                _drag(jc + Vector2(60, 0), 0)
                                _touch(fc, 1, true)
                                _walk_x0 = world.player.position.x
                                print("[V040S] finger-0 joystick + finger-1 fire -> walking+shooting")
                                step = 7; t = 0.0
                7: # در حال راه‌رفتن/شلیک — شات میانی
                        if t > 3.0:
                                var moved: float = world.player.position.x - _walk_x0
                                print("[V040S] walked in 1.2s: ", moved, " px; fire_hold=",
                                        world.fire_hold)
                                _busy = true
                                await _snap("v040_multitouch_walk_fire")
                                _busy = false
                                var fc: Vector2 = world.hud.btn_fire.get_global_rect().get_center()
                                _touch(fc, 1, false)
                                step = 8; t = 0.0
                8:
                        if t > 0.4:
                                # باز کردن توقف با انگشت ۱ (جوی‌استیک هنوز در دست انگشت ۰)
                                var pc: Vector2 = world.hud.pause_tex_btn.get_global_rect().get_center()
                                _touch(pc, 1, true)
                                _touch(pc, 1, false)
                                step = 9; t = 0.0
                9:
                        if t > 0.5:
                                print("[V040S] pause open=", world.hud.pause_overlay.visible,
                                        " (finger-1 while joystick held)")
                                var rb: Control = world.hud.pause_overlay.find_children("PauseResume", "", true, false)[0]
                                var rc: Vector2 = rb.get_global_rect().get_center()
                                _touch(rc, 1, true)
                                _touch(rc, 1, false)
                                step = 10; t = 0.0
                10:
                        if t > 0.5:
                                print("[V040S] resumed=", not world.hud.pause_overlay.visible,
                                        " move_vec after stuck-hold reset=", world.joystick_vec)
                                # باز کردن تنظیمات از توقف + کلید جلوه‌های صوتی با جفتِ اندرویدی
                                world.hud.show_pause(true)
                                world.hud._open_settings("pause")
                                step = 11; t = 0.0
                11:
                        if t > 0.4:
                                var toggles := []
                                for n in world.hud.settings_overlay.find_children("*", "Control", true, false):
                                        if n.has_signal("toggled"):
                                                toggles.append(n)
                                var sw: Control = toggles[0]
                                var sc2: Vector2 = sw.get_global_rect().get_center()
                                _sfx_before = GameConfig.sfx_on
                                print("[V040S] settings toggle tap at ", sc2, " sfx_before=", _sfx_before)
                                # جفت رویداد اندروید: ماوسِ شبیه‌سازی‌شدهٔ dev=-1 «قبل از» لمس واقعی
                                var mb := InputEventMouseButton.new()
                                mb.device = InputEvent.DEVICE_ID_EMULATION
                                mb.button_index = MOUSE_BUTTON_LEFT
                                mb.pressed = true
                                mb.position = sc2
                                mb.global_position = sc2
                                Input.parse_input_event(mb)
                                Input.flush_buffered_events()
                                var tb := InputEventScreenTouch.new()
                                tb.device = 0
                                tb.index = 0
                                tb.pressed = true
                                tb.position = sc2
                                Input.parse_input_event(tb)
                                Input.flush_buffered_events()
                                var mb2 := InputEventMouseButton.new()
                                mb2.device = InputEvent.DEVICE_ID_EMULATION
                                mb2.button_index = MOUSE_BUTTON_LEFT
                                mb2.pressed = false
                                mb2.position = sc2
                                mb2.global_position = sc2
                                Input.parse_input_event(mb2)
                                Input.flush_buffered_events()
                                var tb2 := InputEventScreenTouch.new()
                                tb2.device = 0
                                tb2.index = 0
                                tb2.pressed = false
                                tb2.position = sc2
                                Input.parse_input_event(tb2)
                                Input.flush_buffered_events()
                                step = 12; t = 0.0
                12:
                        if t > 0.8:
                                _sfx_after = GameConfig.sfx_on
                                print("[V040S] sfx_before=", _sfx_before, " sfx_after=", _sfx_after,
                                        " -> ", "PASS (یک بار)" if _sfx_before != _sfx_after else "FAIL (صفر یا دوبار)")
                                _busy = true
                                await _snap("v040_settings_toggle_works")
                                _busy = false
                                world.hud._close_settings()
                                world.hud.show_pause(false)
                                step = 13; t = 0.0
                13: # راه‌رفتن متقارن به چپ با کشیدن واقعی جوی‌استیک
                        if t > 0.4:
                                var jc2: Vector2 = world.hud.joystick.get_global_rect().get_center()
                                _touch(jc2, 0, true)
                                _drag(jc2 + Vector2(-30, 0), 0)
                                _drag(jc2 + Vector2(-60, 0), 0)
                                _walk_x1 = world.player.position.x
                                step = 14; t = 0.0
                14:
                        if t > 1.5:
                                var moved_l: float = world.player.position.x - _walk_x1
                                print("[V040S] walked left in 1.0s: ", moved_l, " px")
                                _busy = true
                                await _snap("v040_walk_left_real_touch")
                                _busy = false
                                var jc3: Vector2 = world.hud.joystick.get_global_rect().get_center()
                                _touch(jc3 + Vector2(-60, 0), 0, false)
                                step = 15; t = 0.0
                15:
                        if t > 0.4:
                                print("[V040S] done basic flow")
                                # اپیزود شب: دومو‌لمسی در کامبت — انگشت ۰ شلیک، انگشت ۱ جوی‌استیک
                                world.mode = "day"
                                world.going_night = false
                                world.dayness = 1.0
                                world.day_target = 1.0
                                world.start_night()
                                step = 16; t = 0.0
                16:
                        if world.dayness < 0.05 and t > 2.5:
                                var fc2: Vector2 = world.hud.btn_fire.get_global_rect().get_center()
                                var jc4: Vector2 = world.hud.joystick.get_global_rect().get_center()
                                _touch(fc2, 0, true)
                                _touch(jc4, 1, true)
                                _drag(jc4 + Vector2(30, 0), 1)
                                print("[V040S] night combat: fire(f0) + walk(f1)")
                                step = 17; t = 0.0
                17:
                        if t > 4.0 and not _mid_snapped:
                                _mid_snapped = true
                                _busy = true
                                await _snap("v040_night_combat_mid")
                                _busy = false
                        if t > 8.0:
                                _busy = true
                                await _snap("v040_night_combat_multitouch")
                                _busy = false
                                var fc3: Vector2 = world.hud.btn_fire.get_global_rect().get_center()
                                var jc5: Vector2 = world.hud.joystick.get_global_rect().get_center()
                                _touch(fc3, 0, false)
                                _touch(jc5 + Vector2(30, 0), 1, false)
                                print("[V040S] all done")
                                get_tree().quit()
