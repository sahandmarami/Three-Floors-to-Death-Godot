extends Node
## پروب گیم‌پلی v0.4.0 — سنجه‌های گزارش کاربر (نسخهٔ دوم — ضد re-entrancy):
##  B) منوی اصلی: لمس پس‌زمینه/گوشه راست نباید بازی را شروع کند + دکمهٔ شروع فقط یک بار
##  A) دومو‌لمسی: انگشت ۰ روی جوی‌استیک + انگشت ۱ روی شلیک/توقف — همه باید کار کنند
##  C) تنظیمات: هر تپِ کلید قطع/وصل دقیقاً یک بار وضعیت را عوض کند
##  D) موقعیت جوی‌استیک پایین-چپ + دکمهٔ شلیک پایین-راست
## اجرا: godot --headless --path . res://tests/v040_probe.tscn

var fails := 0
var checks := 0
var world: World
var t := 0.0
var step := 0
var acc := 0.0
var busy := false

var fire_hold_count := 0
var fire_hold_state := false
var move_vec_last := 99.0
var start_pressed_count := 0
var flips := [0]

func ck(name: String, cond: bool, extra := "") -> void:
        checks += 1
        if cond:
                print("PASS: ", name)
        else:
                fails += 1
                print("FAIL: ", name, " ", extra)

func _ready() -> void:
        print("== TFTD v0.4.0 gameplay probe ==")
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
        world.hud.start_pressed.connect(func() -> void: start_pressed_count += 1)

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

func _process(dt: float) -> void:
        if Engine.get_process_frames() % 60 == 0:
                print("[probe] alive frames=", Engine.get_process_frames(), " t=", t,
                        " mode=", (world.mode if world != null else "null"), " paused=", get_tree().paused)
        t += dt
        if int(t * 10.0) % 10 == 0 and not busy and acc + dt >= 0.12 and Engine.get_process_frames() % 30 == 0:
                print("[probe] t=", t, " mode=", world.mode, " step=", step)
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
                        # ---------- B) منوی اصلی — لمس پس‌زمینه/گوشهٔ راست ----------
                        print("== B) منوی اصلی ==")
                        var col: Control = world.hud.menu_overlay.get_node("MenuCol")
                        print("  MenuCol rect=", col.get_global_rect())
                        var btn_rects := []
                        for b in col.find_children("*", "TextureButton", true, false):
                                print("  btn ", b.name, " rect=", b.get_global_rect(), " disabled=", b.disabled)
                                btn_rects.append(b.get_global_rect())
                        # نقاط کاملاً بیرون از هر مستطیل دکمه (پس‌زمینهٔ واقعی):
                        var bg_pts := [
                                [Vector2(940, 40), "top-right corner"],
                                [Vector2(930, 520), "bottom-right corner"],
                                [Vector2(300, 480), "bottom-left"],
                                [Vector2(480, 100), "top-center"],
                                [Vector2(480, 300), "center (left of menu col)"],
                        ]
                        var started := false
                        var started_at := ""
                        for p in bg_pts:
                                await _push_touch(p[0], 0, true)
                                await _push_touch(p[0], 0, false)
                                if world.mode != "menu" and not started:
                                        started = true
                                        started_at = str(p[1])
                        ck("B1 background touches never start game", not started,
                                "started at " + started_at + " mode=" + world.mode)
                        # حالا تپ واقعی روی خود دکمهٔ شروع — باید دقیقاً یک سیگنال باشد
                        if world.mode != "menu":
                                # اگر پس‌زمینه بازی را شروع کرده بود، برای ادامه به منو برگرد
                                world._on_exit_to_menu()
                                await get_tree().process_frame
                                await get_tree().process_frame
                        start_pressed_count = 0
                        var sb: Control = col.get_node("MenuBtns/BtnStart")
                        var sc2: Vector2 = sb.get_global_rect().get_center()
                        await _push_touch(sc2, 0, true)
                        await _push_touch(sc2, 0, false)
                        ck("B2 start button pressed exactly once (no double-fire)", start_pressed_count == 1,
                                "count=" + str(start_pressed_count))
                        step = 2
                        t = 0.0
                2:
                        # بازی از جریان عادی خودش رفته در intro (تپ دکمهٔ شروع در B2) — ردش کن
                        if world.mode == "menu":
                                Economy.delete_save()
                                world.start_game()
                        if world.mode == "intro" and t > 0.4:
                                var ev := InputEventKey.new()
                                ev.keycode = KEY_ESCAPE
                                ev.pressed = true
                                Input.parse_input_event(ev)
                                Input.flush_buffered_events()
                                step = 3
                                t = 0.0
                3:
                        if world.mode == "intermission" or world.mode == "day":
                                world.start_night()
                                step = 4
                                t = 0.0
                4:
                        # ---------- D) موقعیت کنترل‌ها ----------
                        if world.mode == "playing" and world.hud.joystick.visible:
                                print("== D) کنترل‌های لمسی ==")
                                var jr: Rect2 = world.hud.joystick.get_global_rect()
                                var fr: Rect2 = world.hud.btn_fire.get_global_rect()
                                print("  joystick rect=", jr)
                                print("  btn_fire rect=", fr)
                                ck("D1 joystick at bottom-left", jr.position.y + jr.size.y >= 560.0 - 80.0
                                        and jr.position.x <= 40.0, str(jr))
                                ck("D2 fire at bottom-right", fr.position.y + fr.size.y >= 560.0 - 90.0
                                        and fr.position.x + fr.size.x >= 960.0 - 40.0, str(fr))
                                # ---------- A) دومو‌لمسی ----------
                                print("== A) دومو‌لمسی ==")
                                var jc: Vector2 = jr.get_center()
                                move_vec_last = 0.0
                                await _push_touch(jc, 0, true)
                                await _push_drag(jc + Vector2(30, 0), 0)
                                await _push_drag(jc + Vector2(60, 0), 0)
                                ck("A1 joystick move_vec >= 0.55 while finger-0 drags", move_vec_last >= 0.55,
                                        "move_vec_last=" + str(move_vec_last))
                                var fc: Vector2 = fr.get_center()
                                fire_hold_count = 0
                                fire_hold_state = false
                                await _push_touch(fc, 1, true)
                                ck("A2 fire works with finger-1 (joystick held)",
                                        fire_hold_count >= 1 and fire_hold_state, "holds=" + str(fire_hold_count))
                                ck("A2b fire held exactly once (no double-fire)", fire_hold_count == 1,
                                        "holds=" + str(fire_hold_count))
                                await _push_touch(fc, 1, false)
                                ck("A3 fire release stops hold", not fire_hold_state)
                                var pb: Control = world.hud.pause_tex_btn
                                var pc: Vector2 = pb.get_global_rect().get_center()
                                await _push_touch(pc, 1, true)
                                await _push_touch(pc, 1, false)
                                ck("A4 pause opens with finger-1 (joystick held)",
                                        world.hud.pause_overlay.visible)
                                # A5 — ادامه از خود اورلی توقف (دکمهٔ PauseResume) با انگشت ۱
                                var found := world.hud.pause_overlay.find_children("PauseResume", "", true, false)
                                var rb: Control = found[0] if found.size() > 0 else null
                                print("  A5 debug: rb=", rb, " rect=", (rb.get_global_rect() if rb != null else Rect2()),
                                        " visible=", (rb.visible if rb != null else false),
                                        " disabled=", (rb.disabled if rb != null else false),
                                        " tree_paused=", get_tree().paused)
                                var res_cnt := [0]
                                if rb != null:
                                        rb.connect("pressed", func() -> void: res_cnt[0] += 1)
                                        var rc: Vector2 = rb.get_global_rect().get_center()
                                        await _push_touch(rc, 1, true)
                                        await _push_touch(rc, 1, false)
                                        print("  A5 debug: resume pressed count=", res_cnt[0],
                                                " overlay_visible=", world.hud.pause_overlay.visible)
                                ck("A5 resume button in pause overlay works with finger-1",
                                        not world.hud.pause_overlay.visible)
                                # A6 — ریست خودکار نگه‌داشتن: جوی‌استیک حین توقف مخفی شده و انگشت ۰
                                # هنوز روی آن است — پس از بازگشت به بازی حرکت باید صفر باشد
                                ck("A6 stuck hold auto-reset after pause round-trip", move_vec_last == 0.0,
                                        "move_vec_last=" + str(move_vec_last))
                                await _push_touch(jc + Vector2(60, 0), 0, false)
                                ck("A7 joystick release after pause keeps movement stopped",
                                        move_vec_last == 0.0, "move_vec_last=" + str(move_vec_last))
                                step = 5
                                t = 0.0
                        elif t > 8.0:
                                ck("D0 touch controls visible in gameplay", false,
                                        "joystick.visible=" + str(world.hud.joystick.visible) + " mode=" + world.mode)
                                step = 5
                                t = 0.0
                5:
                        # ---------- C) تنظیمات — کلیدهای قطع/وصل ----------
                        print("== C) تنظیمات ==")
                        world.hud.show_pause(true)
                        world.hud._open_settings("pause")
                        await get_tree().process_frame
                        var toggles := _find_toggles()
                        print("  toggles found: ", toggles.size())
                        ck("C0 settings toggles exist", toggles.size() >= 4, str(toggles.size()))
                        var sw: Control = toggles[0]
                        var sc3: Vector2 = sw.get_global_rect().get_center()
                        flips[0] = 0
                        sw.connect("toggled", func(on: bool) -> void: flips[0] += 1)
                        var sfx0: bool = GameConfig.sfx_on
                        # تپ واقعی اندروید: ماوس شبیه‌سازی‌شدهٔ dev=-1 «قبل از» لمس واقعی، هم‌فریم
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
                        ck("C1 android-style tap flips exactly once", flips[0] == 1, "flips=" + str(flips[0]))
                        ck("C2 sfx state changed exactly once", GameConfig.sfx_on != sfx0,
                                "flips=" + str(flips[0]))
                        world.hud._close_settings()
                        world.hud.show_pause(false)
                        step = 6
                        t = 0.0
                6:
                        print("== SUMMARY: ", checks, " checks, ", fails, " fails ==")
                        print("PROBE-RESULT: " + ("OK" if fails == 0 else "FAILED"))
                        get_tree().quit(0)
