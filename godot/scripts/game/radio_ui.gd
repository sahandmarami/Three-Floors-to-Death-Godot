class_name RadioUi
extends CanvasLayer
## معمای «کوک بی‌سیم» — بازسازی وفادار openRadio مرجع (خط ۱۶۳۳۶..۱۶۳۸۲):
##  · اسلایدر ۸۸٫۰..۱۰۸٫۰ با نویزِ زنده که با نزدیکی به ایستگاه شفاف می‌شود
##  · متن سیگنال در چهار درجهٔ کیفیت (مثل مرجع)
##  · قفل موفق (≤۰٫۶ از ۱۰۴٫۵) → سرنخ «مسیر کانال» + ۴۰ سکه + صدای c1er
##  · دسترسی: روز، موج ≥۴، تا وقتی حل نشده (avail مرجع) — دکمهٔ دایره‌ای ستون چپ
##  · بستن با ✕ یا دکمهٔ برگشت موبایل

signal solved
signal closed

var world: Node = null
var font_black: FontFile
var font_semi: FontFile
var font_med: FontFile
var font_bold: FontFile

var root: Control
var panel: PanelContainer
var slider: FreqSlider
var read_label: Label
var stat_label: RichTextLabel
var hint_label: Label

const TARGET := TFTD.RADIO_TARGET

func _ready() -> void:
        layer = 12
        font_black = load("res://assets/fonts/ttf/Vazirmatn-Black.ttf")
        font_semi = load("res://assets/fonts/ttf/Vazirmatn-SemiBold.ttf")
        font_med = load("res://assets/fonts/ttf/Vazirmatn-Medium.ttf")
        font_bold = load("res://assets/fonts/ttf/Vazirmatn-Bold.ttf")
        _build()
        visible = false

func _rtl(l: Label) -> Label:
        l.text_direction = Control.TEXT_DIRECTION_RTL
        return l

func _label(txt: String, size: int, col: Color, f: FontFile = null) -> Label:
        return UiKit.label(txt, size, col, f if f != null else font_med)

func _build() -> void:
        root = Control.new()
        root.name = "RadioRoot"
        root.set_anchors_preset(Control.PRESET_FULL_RECT)
        add_child(root)
        var dim := ColorRect.new()
        dim.color = Color(0.016, 0.027, 0.063, 0.55)
        dim.set_anchors_preset(Control.PRESET_FULL_RECT)
        dim.mouse_filter = Control.MOUSE_FILTER_STOP
        root.add_child(dim)

        panel = PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(0.055, 0.09, 0.19, 0.98).lerp(Color(0.031, 0.055, 0.125, 0.98), 0.5)
        sb.set_corner_radius_all(22)
        sb.border_color = Color("#4d6aa8")
        sb.set_border_width_all(1)
        sb.content_margin_left = 18
        sb.content_margin_right = 18
        sb.content_margin_top = 14
        sb.content_margin_bottom = 14
        sb.shadow_color = Color(0, 0, 0, 0.6)
        sb.shadow_size = 16
        panel.add_theme_stylebox_override("panel", sb)
        panel.custom_minimum_size = Vector2(440, 0)
        var cc := CenterContainer.new()
        cc.set_anchors_preset(Control.PRESET_FULL_RECT)
        cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
        root.add_child(cc)
        cc.add_child(panel)

        var v := VBoxContainer.new()
        v.add_theme_constant_override("separation", 8)
        panel.add_child(v)

        # سربرگ: آیکون رادیو + عنوان + ✕
        var head := HBoxContainer.new()
        head.layout_direction = Control.LAYOUT_DIRECTION_RTL
        head.add_theme_constant_override("separation", 8)
        v.add_child(head)
        var ic := PanelContainer.new()
        var isb := StyleBoxFlat.new()
        isb.bg_color = Color(0.28, 0.16, 0.02, 0.16)
        isb.set_corner_radius_all(21)
        isb.border_color = Color(1.0, 0.784, 0.353, 0.5)
        isb.set_border_width_all(2)
        ic.add_theme_stylebox_override("panel", isb)
        ic.custom_minimum_size = Vector2(42, 42)
        var icc := CenterContainer.new()
        icc.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var g := UiKit.Glyph.new()
        g.kind = "radio"
        g.col = UiKit.GOLD
        g.custom_minimum_size = Vector2(24, 24)
        g.mouse_filter = Control.MOUSE_FILTER_IGNORE
        icc.add_child(g)
        ic.add_child(icc)
        head.add_child(ic)
        var title := _rtl(_label("کوک بی‌سیم", 19, UiKit.GOLD, font_black))
        title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        head.add_child(title)
        var close_b := Button.new()
        close_b.text = ""
        close_b.focus_mode = Control.FOCUS_NONE
        close_b.custom_minimum_size = Vector2(40, 40)
        var csb := StyleBoxFlat.new()
        csb.bg_color = Color(0, 0, 0, 0.35)
        csb.set_corner_radius_all(20)
        csb.border_color = Color("#46609e")
        csb.set_border_width_all(1)
        close_b.add_theme_stylebox_override("normal", csb)
        var ch := csb.duplicate()
        ch.border_color = UiKit.GOLD
        close_b.add_theme_stylebox_override("hover", ch)
        var cg_wrap := CenterContainer.new()
        cg_wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
        cg_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
        cg_wrap.add_child(UiKit.new_close(15, Color("#d8e2f5")))
        close_b.add_child(cg_wrap)
        close_b.pressed.connect(close_panel)
        head.add_child(close_b)

        # راهنما (متن مرجع)
        hint_label = _rtl(_label(TFTD.RADIO_HINT, 13.5, UiKit.TXT_SOFT, font_semi))
        hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        hint_label.custom_minimum_size.x = 400
        v.add_child(hint_label)

        # اسلایدر فرکانس (LTR مثل مرجع)
        slider = FreqSlider.new()
        slider.value = 96.0
        v.add_child(slider)
        slider.freq_changed.connect(_on_freq)

        # نمایشگر فرکانس — طلایی درشت (radio-read مرجع)
        read_label = _rtl(_label("96.0", 34, UiKit.GOLD, font_black))
        read_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        read_label.custom_minimum_size.y = 44
        v.add_child(read_label)

        # وضعیت سیگنال
        stat_label = RichTextLabel.new()
        stat_label.bbcode_enabled = true
        stat_label.scroll_active = false
        stat_label.fit_content = true
        stat_label.text_direction = Control.TEXT_DIRECTION_RTL
        stat_label.custom_minimum_size = Vector2(400, 54)
        stat_label.add_theme_font_override("normal_font", font_med)
        stat_label.add_theme_font_override("bold_font", font_bold)
        stat_label.add_theme_font_size_override("normal_font_size", 14)
        stat_label.add_theme_font_size_override("bold_font_size", 14)
        stat_label.add_theme_color_override("default_color", Color("#9fb0d8"))
        v.add_child(stat_label)

        # دکمهٔ قفل
        var lock_b := UiKit.gold_button("قفل کردن فرکانس", 15, 14, 50)
        lock_b.custom_minimum_size.x = 260
        lock_b.pressed.connect(_on_lock)
        var acc := CenterContainer.new()
        acc.add_child(lock_b)
        v.add_child(acc)

func open_panel() -> void:
        visible = true
        _on_freq(slider.value)
        if world != null and world.arshan != null:
                world.arshan.radio_hint_voice()

func close_panel() -> void:
        visible = false
        if world != null and world.audio != null:
                world.audio.radio_noise_stop()
        closed.emit()

func panel_open() -> bool:
        return visible

func _on_freq(f: float) -> void:
        read_label.text = "%.1f" % f
        var dist := absf(f - TARGET)
        var txt := ""
        if dist < 0.4:
                txt = "[b][color=#7be38a]...ایستگاه شمال... مسیر کانال... تکرار می‌شود...[/color][/b]"
        elif dist < 2.0:
                txt = "شو... شش... ایستگا... شش..."
        elif dist < 6.0:
                txt = "شووووش... شش..."
        else:
                txt = "شوش... شوش..."
        stat_label.text = txt
        if world != null and world.audio != null:
                world.audio.radio_noise_set(1.0 - clampf(dist / 18.0, 0.0, 1.0))

func _on_lock() -> void:
        var f := slider.value
        if absf(f - TARGET) <= TFTD.RADIO_LOCK_TOL:
                if world != null:
                        world.on_radio_solved(f)
                        if world.audio != null:
                                world.audio.radio_noise_stop()
                visible = false
        else:
                if world != null and world.audio != null:
                        world.audio.deny()
                stat_label.text = "[b][color=#ff8a7a]فرکانس درست نیست — کمی بچرخان[/color][/b]"

## اسلایدر فرکانس — بازسازی input range مرجع (۸۸۰..۱۰۸۰ → ۸۸..۱۰۸)
class FreqSlider extends Control:
        signal freq_changed(f: float)
        var value := 96.0
        var _drag := false

        func _init() -> void:
                custom_minimum_size = Vector2(400, 44)
                size = custom_minimum_size

        func _gui_input(ev: InputEvent) -> void:
                if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
                        _drag = ev.pressed
                        if ev.pressed:
                                _set_from_x(ev.position.x)
                                accept_event()
                elif ev is InputEventMouseMotion and _drag:
                        _set_from_x(ev.position.x)
                        accept_event()
                elif ev is InputEventScreenTouch:
                        _drag = ev.pressed
                        if ev.pressed:
                                _set_from_x(ev.position.x)
                        accept_event()

        func _set_from_x(x: float) -> void:
                value = lerpf(TFTD.RADIO_FREQ_MIN, TFTD.RADIO_FREQ_MAX, clampf(x / maxf(1.0, size.x), 0.0, 1.0))
                freq_changed.emit(value)
                queue_redraw()

        func _draw() -> void:
                var cy := size.y / 2.0
                # ریل
                draw_rect(Rect2(6, cy - 5, size.x - 12, 10), Color("#1a2546"))
                draw_rect(Rect2(6, cy - 5, size.x - 12, 10), Color("#33477c"), false, 1.0)
                # پر کردن تا مقدار فعلی
                var px := (value - TFTD.RADIO_FREQ_MIN) / (TFTD.RADIO_FREQ_MAX - TFTD.RADIO_FREQ_MIN) * (size.x - 12.0)
                draw_rect(Rect2(6, cy - 5, px, 10), Color("#f0b53c"))
                # دستهٔ گرد
                draw_circle(Vector2(6 + px, cy), 12.0, Color("#ffe9a8"))
                draw_arc(Vector2(6 + px, cy), 12.0, 0, TAU, 18, Color("#b98a1e"), 1.6, true)
                # خط نشانگر فرکانس هدف (نیمه‌پنهان — فقط تیک وسط ریل)
                for i in range(21):
                        var tx := 6.0 + (size.x - 12.0) * float(i) / 20.0
                        draw_line(Vector2(tx, cy - 8), Vector2(tx, cy - 5), Color(0.4, 0.5, 0.75, 0.6), 1.0, true)
