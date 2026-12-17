extends Node
## پروب تجربی ورودی (v0.4.0) — رفتار واقعی گودو ۴٫۷ دربارهٔ رویدادهای شبیه‌سازی‌شده:
##  ۱) با push مستقیم ScreenTouch (شبیه لمس واقعی اندروید) چه رویدادهایی به Control می‌رسد؟
##  ۲) با push مستقیم MouseButton (شبیه ماوس واقعی دسکتاپ) چه رویدادهایی می‌رسد؟
##  ۳) ثابت DEVICE_ID_EMULATION و property device_type کدام نسخه‌ها دارند؟
## اجرا: godot --headless --path . res://tests/input_probe.tscn

var logs: Array[String] = []
var snoop: Snoop

class Snoop extends Control:
        var probe: Node
        func _gui_input(ev: InputEvent) -> void:
                var line := "%s dev=%d" % [ev.get_class(), ev.device]
                if ev is InputEventScreenTouch:
                        line += " idx=%d pressed=%s" % [ev.index, str(ev.pressed)]
                if ev is InputEventMouseButton:
                        line += " btn=%d pressed=%s" % [ev.button_index, str(ev.pressed)]
                probe.logs.append("GUI  " + line)

        func _input(ev: InputEvent) -> void:
                probe.logs.append("INP  " + ev.get_class() + " dev=" + str(ev.device))

        func _unhandled_input(ev: InputEvent) -> void:
                probe.logs.append("UNH  " + ev.get_class() + " dev=" + str(ev.device))

func _ready() -> void:
        print("== INPUT PROBE v0.4.0 ==")
        # headless: پنجرهٔ مجازی ۶۴×۶۴ است — با اندازهٔ کانواس اصلی تنظیم می‌کنیم
        # تا مختصات رویدادها مستقیماً روی مختصات کانتن بیفتد (stretch = ×۱)
        get_tree().root.size = Vector2i(960, 560)
        await get_tree().process_frame
        print("root size after set=", get_tree().root.size)
        # ---------- ثابت‌ها/پراپرتی‌ها ----------
        print("InputEvent.DEVICE_ID_EMULATION exists: ",
                ClassDB.class_get_integer_constant("InputEvent", "DEVICE_ID_EMULATION"))
        print("InputEventMouse.MOUSE_DEVICE_TYPE_TOUCH exists: ",
                ClassDB.class_get_integer_constant("InputEventMouse", "MOUSE_DEVICE_TYPE_TOUCH"))
        print("InputEventMouse has device_type property: ",
                ClassDB.class_get_property_list("InputEventMouse").any(
                        func(p: Dictionary) -> bool: return p.name == "device_type"))
        # ---------- شنودکن ----------
        snoop = Snoop.new()
        snoop.probe = self
        snoop.set_anchors_preset(Control.PRESET_FULL_RECT)
        snoop.mouse_filter = Control.MOUSE_FILTER_STOP
        get_tree().root.add_child.call_deferred(snoop)
        await get_tree().process_frame
        await get_tree().process_frame
        print("snoop rect=", snoop.get_global_rect(), " size=", snoop.size,
                " in_tree=", snoop.is_inside_tree(), " visible=", snoop.visible)
        print("root size=", get_tree().root.size, " content_scale=", get_tree().root.content_scale_size)
        if get_tree().root.has_method("gui_find_control"):
                print("gui_find_control(150,100) => ", get_tree().root.gui_find_control(Vector2(150, 100)))

        # ---------- سناریو ۱: لمس «واقعی» اندروید (device=0) ----------
        print("-- push ScreenTouch pressed (device=0, idx=0) via Input --")
        var t := InputEventScreenTouch.new()
        t.device = 0
        t.index = 0
        t.pressed = true
        t.position = Vector2(100, 100)
        Input.parse_input_event(t)
        Input.flush_buffered_events()
        await get_tree().process_frame
        var t2 := InputEventScreenTouch.new()
        t2.device = 0
        t2.index = 0
        t2.pressed = false
        t2.position = Vector2(100, 100)
        Input.parse_input_event(t2)
        Input.flush_buffered_events()
        await get_tree().process_frame
        print("logs after touch: ", logs.size())
        for l in logs:
                print("   ", l)
        logs.clear()

        # ---------- سناریو ۲: ماوس «واقعی» دسکتاپ ----------
        print("-- push MouseButton pressed (device=0) via Input --")
        var mb := InputEventMouseButton.new()
        mb.device = 0
        mb.button_index = MOUSE_BUTTON_LEFT
        mb.pressed = true
        mb.position = Vector2(150, 100)
        Input.parse_input_event(mb)
        Input.flush_buffered_events()
        await get_tree().process_frame
        var mb2 := InputEventMouseButton.new()
        mb2.device = 0
        mb2.button_index = MOUSE_BUTTON_LEFT
        mb2.pressed = false
        mb2.position = Vector2(150, 100)
        Input.parse_input_event(mb2)
        Input.flush_buffered_events()
        await get_tree().process_frame
        print("logs after mouse: ", logs.size())
        for l in logs:
                print("   ", l)
        logs.clear()

        # ---------- سناریو ۳: لمس با ایندکس ۱ (انگشت دوم) ----------
        print("-- push ScreenTouch pressed (device=0, idx=1) via Input --")
        var t3 := InputEventScreenTouch.new()
        t3.device = 0
        t3.index = 1
        t3.pressed = true
        t3.position = Vector2(200, 100)
        Input.parse_input_event(t3)
        Input.flush_buffered_events()
        await get_tree().process_frame
        var t4 := InputEventScreenTouch.new()
        t4.device = 0
        t4.index = 1
        t4.pressed = false
        t4.position = Vector2(200, 100)
        Input.parse_input_event(t4)
        Input.flush_buffered_events()
        await get_tree().process_frame
        print("logs after idx=1 touch: ", logs.size())
        for l in logs:
                print("   ", l)

        # ---------- سناریو ۴: دومو‌لمسی واقعی (انگشت ۰ نگه‌داشته + انگشت ۱) ----------
        print("-- hold idx=0 touch, then press/release idx=1 touch --")
        var a1 := InputEventScreenTouch.new()
        a1.device = 0
        a1.index = 0
        a1.pressed = true
        a1.position = Vector2(100, 100)
        Input.parse_input_event(a1)
        Input.flush_buffered_events()
        await get_tree().process_frame
        logs.append("=== now press idx=1 at (200,100) ===")
        var a2 := InputEventScreenTouch.new()
        a2.device = 0
        a2.index = 1
        a2.pressed = true
        a2.position = Vector2(200, 100)
        Input.parse_input_event(a2)
        Input.flush_buffered_events()
        await get_tree().process_frame
        logs.append("=== now release idx=1 ===")
        var a3 := InputEventScreenTouch.new()
        a3.device = 0
        a3.index = 1
        a3.pressed = false
        a3.position = Vector2(200, 100)
        Input.parse_input_event(a3)
        Input.flush_buffered_events()
        await get_tree().process_frame
        logs.append("=== now release idx=0 ===")
        var a4 := InputEventScreenTouch.new()
        a4.device = 0
        a4.index = 0
        a4.pressed = false
        a4.position = Vector2(100, 100)
        Input.parse_input_event(a4)
        Input.flush_buffered_events()
        await get_tree().process_frame
        print("logs after multitouch: ", logs.size())
        for l in logs:
                print("   ", l)
        logs.clear()

        # ---------- سناریو ۵: مسیر GUI با root.push_input ----------
        print("-- push MouseButton via root.push_input (GUI path) --")
        var p1 := InputEventMouseButton.new()
        p1.device = 0
        p1.button_index = MOUSE_BUTTON_LEFT
        p1.pressed = true
        p1.position = Vector2(150, 100)
        get_tree().root.push_input(p1)
        await get_tree().process_frame
        var p2 := InputEventMouseButton.new()
        p2.device = 0
        p2.button_index = MOUSE_BUTTON_LEFT
        p2.pressed = false
        p2.position = Vector2(150, 100)
        get_tree().root.push_input(p2)
        await get_tree().process_frame
        print("logs after push_input mouse: ", logs.size())
        for l in logs:
                print("   ", l)
        logs.clear()

        # ---------- سناریو ۶: آیا BaseButton خالی به لمس خام واکنش نشان می‌دهد؟ ----------
        var btn := Button.new()
        btn.text = "probe"
        btn.position = Vector2(300, 300)
        btn.size = Vector2(120, 60)
        var fired := {"down": 0, "up": 0, "pressed": 0}
        btn.button_down.connect(func() -> void: fired.down += 1)
        btn.button_up.connect(func() -> void: fired.up += 1)
        btn.pressed.connect(func() -> void: fired.pressed += 1)
        get_tree().root.add_child(btn)
        await get_tree().process_frame
        # لمس واقعی انگشت دوم (ایندکس ۱) روی خود دکمه — push مستقیم به viewport
        var b1 := InputEventScreenTouch.new()
        b1.device = 0
        b1.index = 1
        b1.pressed = true
        b1.position = Vector2(360, 330)
        get_tree().root.push_input(b1)
        await get_tree().process_frame
        var b2 := InputEventScreenTouch.new()
        b2.device = 0
        b2.index = 1
        b2.pressed = false
        b2.position = Vector2(360, 330)
        get_tree().root.push_input(b2)
        await get_tree().process_frame
        print("plain Button + raw ScreenTouch idx=1 => down=%d up=%d pressed=%d" %
                [fired.down, fired.up, fired.pressed])
        # مقایسه: ماوس واقعی (مسیر عادی)
        var b3 := InputEventMouseButton.new()
        b3.device = 0
        b3.button_index = MOUSE_BUTTON_LEFT
        b3.pressed = true
        b3.position = Vector2(360, 330)
        get_tree().root.push_input(b3)
        await get_tree().process_frame
        var b4 := InputEventMouseButton.new()
        b4.device = 0
        b4.button_index = MOUSE_BUTTON_LEFT
        b4.pressed = false
        b4.position = Vector2(360, 330)
        get_tree().root.push_input(b4)
        await get_tree().process_frame
        print("plain Button + real MouseButton  => down=%d up=%d pressed=%d (cumulative)" %
                [fired.down, fired.up, fired.pressed])

        print("== PROBE DONE ==")
        get_tree().quit(0)
