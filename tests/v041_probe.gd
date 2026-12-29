extends Node
## پروب گیم‌پلی v0.4.1 — دو گزارش کاربر:
##  ۱) کلیدهای قطع/وصل تنظیمات: انیمیشن نرمِ ۰٫۱۴ ثانیه‌ای (هر فریم دوباره‌رسم)
##  ۲) Aim-on-Fire: کشیدن انگشت روی دکمهٔ شلیک = نشانه‌گیری زندهٔ بالا/پایین/چپ/راست
##     (ایندکس لمس دکمه جدا از جوی‌استیک؛ رها کردن = بازگشت به حالت عادی)
## اجرا: godot --headless --path . res://tests/v041_probe.tscn

var fails := 0
var checks := 0
var world: World
var t := 0.0
var step := 0
var acc := 0.0
var busy := false

var fire_hold_count := 0
var fire_hold_state := false
var move_vec_last := 0.0
var aim_last := Vector2(99, 99)
var flips := [0]

func ck(name: String, cond: bool, extra := "") -> void:
        checks += 1
        if cond:
                print("PASS: ", name)
        else:
                fails += 1
                print("FAIL: ", name, " ", extra)

func _ready() -> void:
        print("== TFTD v0.4.1 gameplay probe ==")
        process_mode = Node.PROCESS_MODE_ALWAYS   # پروب حین توقفِ دنیا هم زنده بماند
        var scene: PackedScene = load("res://scenes/main.tscn")
        world = scene.instantiate()
        # v0.4.4 — دیالوگ داستانی در این پروب سرکوب می‌شود (خودِ دیالوگ = smoke/v027)
        world.story.suppress = true
        add_child(world)
        await get_tree().process_frame
        await get_tree().process_frame
        get_tree().root.size = Vector2i(960, 560)
        await get_tree().process_frame
        world.hud.fire_hold_changed.connect(func(on: bool) -> void:
                fire_hold_count += 1
                fire_hold_state = on)
        world.hud.move_vec_changed.connect(func(v: float) -> void:
                move_vec_last = v)
        world.hud.aim_vec_changed.connect(func(d: Vector2) -> void:
                aim_last = d)

func _push_touch(pos: Vector2, idx: int, pressed: bool) -> void:
        var ev := InputEventScreenTouch.new()
        ev.device = 0
        ev.index = idx
        ev.pressed = pressed
        ev.position = pos
        Input.parse_input_event(ev)
        Input.flush_buffered_events()
        await get_tree().process_frame

func _push_drag(pos: Vector2, idx: int) -> void:
        var ev := InputEventScreenDrag.new()
        ev.device = 0
        ev.index = idx
        ev.position = pos
        Input.parse_input_event(ev)
        Input.flush_buffered_events()
        await get_tree().process_frame

func _find_toggles() -> Array:
        var out := []
        for n in world.hud.settings_overlay.find_children("*", "Control", true, false):
                if n.has_signal("toggled"):
                        out.append(n)
        return out

## همهٔ کنترل‌های مرئیِ درختی که این نقطه را پوشش می‌دهند (تشخیصی)
func _controls_at(p: Vector2) -> Array:
        var out := []
        var stack := [get_tree().root]
        while stack.size() > 0:
                var n: Node = stack.pop_back()
                for c in n.get_children():
                        stack.append(c)
                if n is Control and n.is_visible_in_tree():
                        var cv := n as Control
                        if cv.get_global_rect().has_point(p):
                                out.append(cv)
        return out

## ورودی مستقیم GUI (push_input) — برای لمسِ هدف‌گیریِ کنترل؛ مسیر M از
## parse_input_event استفاده می‌کند (جریان واقعی چندلمسی دستگاه)
func _push_gui_touch(pos: Vector2, idx: int, pressed: bool) -> void:
        var ev := InputEventScreenTouch.new()
        ev.device = 0
        ev.index = idx
        ev.pressed = pressed
        ev.position = pos
        get_tree().root.push_input(ev)
        await get_tree().process_frame

func _push_gui_drag(pos: Vector2, idx: int) -> void:
        var ev := InputEventScreenDrag.new()
        ev.device = 0
        ev.index = idx
        ev.position = pos
        get_tree().root.push_input(ev)
        await get_tree().process_frame

func _process(dt: float) -> void:
        t += dt
        acc += dt
        if busy or acc < 0.12:
                return
        acc = 0.0
        busy = true
        await _run_step()
        busy = false

func _run_step() -> void:
        match step:
                0:
                        if t > 0.6 and world.mode == "menu":
                                step = 1
                                t = 0.0
                1:
                        # ---------- ۱) Aim-on-Fire — کل مسیر ورودی واقعی ----------
                        print("== 1) Aim-on-Fire ==")
                        Economy.delete_save()
                        # پیام آموزشی شب وسطِ سنجش‌ها ui_blocked می‌شود و نشستِ درگ را
                        # با ریستِ خودکار می‌شکند — برای این پروب یک‌بارِ همیشه خاموش
                        GameConfig.night_hint_shown = true
                        world.start_game()
                        step = 2
                        t = 0.0
                2:
                        if world.mode == "intro" and t > 0.4:
                                var ev := InputEventKey.new()
                                ev.keycode = KEY_ESCAPE
                                ev.pressed = true
                                Input.parse_input_event(ev)
                                Input.flush_buffered_events()
                                step = 3
                                t = 0.0
                3:
                        # صبر برای شمارش معکوسِ خودِ بازی — موج ۱ شب به‌طور طبیعی شروع می‌شود
                        # (forced mode="playing" شمارش را می‌پرد و بلافاصله wave_complete می‌زند!)
                        if world.mode == "intermission" or world.mode == "playing":
                                world.economy.night_hint_shown = true
                                step = 4
                                t = 0.0
                4:
                        if world.mode == "playing" and world.hud.joystick.visible:
                                print("== 2) Aim-on-Fire + جوی‌استیک (جریان واقعی دستگاه: انگشت ۰ اول) ==")
                                # گرم‌کردن جلسهٔ ورودی: اولین لمسِ هر نشستِ هدلس به GUI نمی‌رسد
                                # (مصنوعِ محیط تست — روی دستگاه واقعی و در جریان v040 همیشه
                                # لمس‌های قبلی مقدم‌اند؛ این فقط هم‌ارز همان پیش‌لمس است)
                                await _push_touch(Vector2(480, 300), 7, true)
                                await _push_touch(Vector2(480, 300), 7, false)
                                var fr: Rect2 = world.hud.btn_fire.get_global_rect()
                                var fc: Vector2 = fr.get_center()
                                var jr: Rect2 = world.hud.joystick.get_global_rect()
                                var jc: Vector2 = jr.get_center()
                                ck("F0 fire button at bottom-right (regression)",
                                        fr.position.y + fr.size.y >= 560.0 - 90.0
                                        and fr.position.x + fr.size.x >= 960.0 - 40.0, str(fr))
                                # انگشت ۰ روی جوی‌استیک (اولین انگشت دستگاه = index 0)
                                move_vec_last = 0.0
                                await _push_touch(jc, 0, true)
                                await _push_drag(jc + Vector2(60, 0), 0)
                                # انگشت ۱ روی دکمهٔ شلیک — لمس واقعی (parse_input_event)
                                fire_hold_count = 0
                                fire_hold_state = false
                                await _push_touch(fc, 1, true)
                                ck("F1 raw touch on BtnFire starts session (index 1)",
                                        world.hud._fire_touch_idx == 1,
                                        "idx=" + str(world.hud._fire_touch_idx))
                                ck("F2 fire hold emitted for finger-1 (raw touch path)",
                                        fire_hold_count >= 1 and fire_hold_state,
                                        "holds=" + str(fire_hold_count))
                                ck("F3 joystick finger-0 still moves while fire finger-1 presses",
                                        move_vec_last >= 0.55, "move=" + str(move_vec_last))
                                ck("F4 touch indices isolated",
                                        world.hud.joystick._touch_idx == 0
                                        and world.hud._fire_touch_idx == 1,
                                        "joy=" + str(world.hud.joystick._touch_idx)
                                        + " fire=" + str(world.hud._fire_touch_idx))
                                # انگشت جوی‌استیک به مرکز برمی‌گردد (آرش می‌ایستد؛ انگشت پایین است)
                                await _push_drag(jc, 0)
                                ck("F5 joystick back to center stops movement",
                                        move_vec_last == 0.0, "move=" + str(move_vec_last))
                                # درگ ۴۰px رو به بالا روی دکمهٔ شلیک
                                await _push_drag(fc + Vector2(0, -40), 1)
                                ck("F6 drag up emits aim vec (0,-0.8)",
                                        aim_last.is_equal_approx(Vector2(0, -0.8)),
                                        "aim=" + str(aim_last))
                                ck("F7 world aim vec = (0,-0.8)",
                                        world.fire_aim_vec.is_equal_approx(Vector2(0, -0.8)))
                                await _push_drag(fc + Vector2(0, -40), 1)
                                ck("F8 auto-aim point along drag vector",
                                        world.mouse.distance_to(world.player.position
                                                + Vector2(0, -1.0) * 260.0) < 2.0,
                                        "mouse=" + str(world.mouse))
                                var max_up := deg_to_rad(float(TFTD.BALANCE.aim_max_up_deg))
                                ck("F9 up-drag clamped to 20° ceiling",
                                        absf(world.aim_angle - (-max_up)) < 0.02,
                                        "angle=%f" % world.aim_angle)
                                ck("F10 aim dot follows drag direction",
                                        world.hud.fire_aim_dot.dir.length() > 0.7,
                                        "dot=" + str(world.hud.fire_aim_dot.dir))
                                # درگ رو به راست — تغییر زندهٔ جهت
                                await _push_drag(fc + Vector2(30, 0), 1)
                                ck("F11 drag right updates aim vec (0.6,0)",
                                        aim_last.is_equal_approx(Vector2(0.6, 0.0)),
                                        "aim=" + str(aim_last))
                                # درگ رو به پایین — نیم‌صفحهٔ پایین آزاد
                                await _push_drag(fc + Vector2(0, 50), 1)
                                ck("F12 drag down aims down (free hemisphere)",
                                        aim_last.is_equal_approx(Vector2(0, 1.0))
                                        and world.aim_angle > 0.5,
                                        "aim=" + str(aim_last) + " angle=%f" % world.aim_angle)
                                # رها کردن انگشت شلیک
                                await _push_touch(fc, 1, false)
                                ck("F13 release clears aim vec",
                                        aim_last == Vector2.ZERO and world.fire_aim_vec == Vector2.ZERO)
                                ck("F14 release stops fire hold",
                                        not fire_hold_state and world.hud._fire_touch_idx == -1)
                                ck("F15 aim dot cleared after release",
                                        world.hud.fire_aim_dot.dir == Vector2.ZERO)
                                # رها کردن جوی‌استیک
                                await _push_touch(jc, 0, false)
                                ck("F16 joystick release keeps movement stopped",
                                        move_vec_last == 0.0, "move=" + str(move_vec_last))
                                step = 5
                                t = 0.0
                        elif t > 10.0:
                                if world.mode == "day":
                                        world.start_night()          # بازیابی: موج بعدی
                                        t = 1.0
                                else:
                                        ck("F0b touch controls visible in gameplay", false,
                                                "mode=" + world.mode + " visible=" + str(world.hud.joystick.visible))
                                        step = 5
                                        t = 0.0
                5:
                        # ---------- ۳) کلید تنظیمات: تپ واقعی + انیمیشن نرم ----------
                        print("== 3) کلیدهای تنظیمات ==")
                        world.hud.show_pause(true)
                        world.hud._open_settings("pause")
                        await get_tree().process_frame
                        var toggles := _find_toggles()
                        print("  toggles found: ", toggles.size())
                        ck("T0 settings toggles exist", toggles.size() >= 4, str(toggles.size()))
                        var sw: Control = toggles[0]
                        var sc3: Vector2 = sw.get_global_rect().get_center()
                        flips[0] = 0
                        sw.connect("toggled", func(on: bool) -> void: flips[0] += 1)
                        var x_before: float = sw._knob_x
                        var tgt_before: float = sw._target_x()
                        # تپ واقعی اندروید: ماوس شبیه‌سازی‌شدهٔ dev=-1 قبل از لمس واقعی، هم‌فریم
                        var mb := InputEventMouseButton.new()
                        mb.device = InputEvent.DEVICE_ID_EMULATION
                        mb.button_index = MOUSE_BUTTON_LEFT
                        mb.pressed = true
                        mb.position = sc3
                        get_tree().root.push_input(mb)
                        var tb := InputEventScreenTouch.new()
                        tb.device = 0
                        tb.index = 0
                        tb.pressed = true
                        tb.position = sc3
                        get_tree().root.push_input(tb)
                        var mb2 := InputEventMouseButton.new()
                        mb2.device = InputEvent.DEVICE_ID_EMULATION
                        mb2.button_index = MOUSE_BUTTON_LEFT
                        mb2.pressed = false
                        mb2.position = sc3
                        get_tree().root.push_input(mb2)
                        var tb2 := InputEventScreenTouch.new()
                        tb2.device = 0
                        tb2.index = 0
                        tb2.pressed = false
                        tb2.position = sc3
                        get_tree().root.push_input(tb2)
                        await get_tree().process_frame
                        await get_tree().process_frame
                        print("  dbg: paused=", get_tree().paused, " mode=", world.mode,
                                " sw_can_process=", sw.can_process(),
                                " sw_mode=", sw.process_mode,
                                " tw_valid=", (sw._tw != null and sw._tw.is_valid()),
                                " tw_running=", (sw._tw != null and sw._tw.is_valid() and sw._tw.is_running()),
                                " knob=", sw._knob_x)
                        ck("T1 android-style tap flips exactly once", flips[0] == 1,
                                "flips=" + str(flips[0]))
                        var tgt_after: float = sw._target_x()          # هدفِ پس از flip
                        ck("T2 knob animating smoothly (not instant jump)",
                                absf(sw._knob_x - x_before) > 0.5 and absf(sw._knob_x - tgt_after) > 0.2,
                                "x=%f x0=%f tgt=%f" % [sw._knob_x, x_before, tgt_after])
                        await get_tree().create_timer(0.3).timeout
                        ck("T3 knob settles at target after 0.14s tween",
                                absf(sw._knob_x - tgt_after) < 0.5,
                                "x=%f tgt=%f" % [sw._knob_x, tgt_after])
                        ck("T4 knob actually moved from before-position",
                                absf(x_before - tgt_after) > 10.0
                                and absf(sw._knob_x - x_before) > 10.0)
                        # کلید دوم — برگشت به حالت اول با گارد ضد دوبارتغییر v0.4.0
                        var sw2: Control = toggles[1]
                        var s22: Vector2 = sw2.get_global_rect().get_center()
                        var on_before: bool = sw2.on
                        var mb3 := InputEventMouseButton.new()
                        mb3.device = InputEvent.DEVICE_ID_EMULATION
                        mb3.button_index = MOUSE_BUTTON_LEFT
                        mb3.pressed = true
                        mb3.position = s22
                        get_tree().root.push_input(mb3)
                        var tb3 := InputEventScreenTouch.new()
                        tb3.device = 0
                        tb3.index = 0
                        tb3.pressed = true
                        tb3.position = s22
                        get_tree().root.push_input(tb3)
                        var mb4 := InputEventMouseButton.new()
                        mb4.device = InputEvent.DEVICE_ID_EMULATION
                        mb4.button_index = MOUSE_BUTTON_LEFT
                        mb4.pressed = false
                        mb4.position = s22
                        get_tree().root.push_input(mb4)
                        var tb4 := InputEventScreenTouch.new()
                        tb4.device = 0
                        tb4.index = 0
                        tb4.pressed = false
                        tb4.position = s22
                        get_tree().root.push_input(tb4)
                        await get_tree().process_frame
                        await get_tree().create_timer(0.3).timeout
                        ck("T5 second toggle flips once (no double-toggle regression)",
                                sw2.on != on_before,
                                "on=%s was=%s" % [str(sw2.on), str(on_before)])
                        world.hud._close_settings()
                        world.hud.show_pause(false)
                        step = 6
                        t = 0.0
                6:
                        print("== SUMMARY: ", checks, " checks, ", fails, " fails ==")
                        print("PROBE-RESULT: " + ("OK" if fails == 0 else "FAILED"))
                        get_tree().quit(0)
