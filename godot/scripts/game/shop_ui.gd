class_name ShopUi
extends CanvasLayer
## فروشگاه فاز ۲٫۱ — بازسازی چیدمان مرجع HTML (v43):
##  · پنل ساخت‌وساز بالا-راست (top:60 right:10 عرض ۲۱۰) — سربرگ جمع‌شونده مثل مرجع؛ در شب خودکار جمع می‌شود
##  · دکمهٔ طلایی «شب شود» داخل پنل زیر سربرگ (بلوک ۵٫۵ مرجع) — پنل روزِ جدا حذف شد
##  · کاشی‌های ۳ ستونه با قرص قیمت و نشان کلید کوچک (bp-key)
##  · کوله‌پشتی پایین-چپ: وقتی خالی فقط قرص کوچک «کوله خالی» (ضدشلوغی مرجع)
##  · چیپ‌های سلاحِ پایین حذف شد — مثل مرجع v12 انتخاب سلاح از تب «سلاح‌ها» یا کلید
##  · دیالوگ مرکزی دستفروش مرموز (peddlerPanel) با کارت بنفش + قرص قیمت

signal buy_requested(kind: String)
signal placement_requested(kind: String)
signal peddler_buy_requested(idx: int)
signal bubble_advanced
signal weapon_selected(id: String)
signal use_slot_requested(slot: int)
signal closed
signal opened
signal night_requested

var world: Node = null
var font_black: FontFile
var font_semi: FontFile
var font_med: FontFile
var font_bold: FontFile

var root: Control
var panel: PanelContainer
var head_btn: Button
var head_chev: UiKit.Glyph
var night_btn: Button
var tabs_box: GridContainer
var grid: GridContainer
var scroll: ScrollContainer
var status_label: Label
var tiles := {}                 # kind → Button (کاشی‌های فروشگاه)
var stock_tiles: Array = []     # کالاهای دستفروش در پنل ({btn, ...})
var ped_rows: Array = []        # ردیف‌های دیالوگ دستفروش
var tab := "up"
var collapsed := true
var _was_night := false

# حباب گفتگوی فروشنده
var bubble: PanelContainer
var bubble_label: Label

# کوله‌پشتی
var bp_box: Control
var bp_slots_box: HBoxContainer
var bp_cap: PanelContainer
var slots: Array = []

# دیالوگ دستفروش
var ped_dialog: Control
var ped_panel: PanelContainer
var ped_face: TextureRect
var ped_stock_box: VBoxContainer

# پیل بازگشایی دستفروش (شیار ۲ ستون چپ مرجع)
var ped_reopen: Button

var icon_cache := {}            # مسیر → Texture2D

func _ready() -> void:
        layer = 10
        font_black = load("res://assets/fonts/ttf/Vazirmatn-Black.ttf")
        font_semi = load("res://assets/fonts/ttf/Vazirmatn-SemiBold.ttf")
        font_med = load("res://assets/fonts/ttf/Vazirmatn-Medium.ttf")
        font_bold = load("res://assets/fonts/ttf/Vazirmatn-Bold.ttf")
        _build_root()
        _build_panel()
        _build_bubble()
        _build_backpack()
        _build_ped_dialog()
        _build_ped_reopen()

func _rtl(l: Label) -> Label:
        l.text_direction = Control.TEXT_DIRECTION_RTL
        return l

func _label(txt: String, size: int, col: Color, f: FontFile = null) -> Label:
        return UiKit.label(txt, size, col, f if f != null else font_med)

func _glyph(kind: String, px: float, col: Color, weight := 1.0) -> UiKit.Glyph:
        var g := UiKit.Glyph.new()
        g.kind = kind
        g.col = col
        g.weight = weight
        g.custom_minimum_size = Vector2(px, px)
        g.mouse_filter = Control.MOUSE_FILTER_IGNORE
        return g

func _button(txt: String, size: int, bg: Color, fg: Color) -> Button:
        var b := Button.new()
        b.text = txt
        b.text_direction = Control.TEXT_DIRECTION_RTL
        b.focus_mode = Control.FOCUS_NONE
        b.add_theme_font_override("font", font_semi)
        b.add_theme_font_size_override("font_size", size)
        b.add_theme_color_override("font_color", fg)
        b.add_theme_color_override("font_pressed_color", fg)
        b.add_theme_color_override("font_hover_color", fg)
        b.add_theme_color_override("font_disabled_color", Color(fg.r, fg.g, fg.b, 0.45))
        var sb := StyleBoxFlat.new()
        sb.bg_color = bg
        sb.set_corner_radius_all(9)
        sb.content_margin_left = 10
        sb.content_margin_right = 10
        sb.content_margin_top = 5
        sb.content_margin_bottom = 5
        b.add_theme_stylebox_override("normal", sb)
        var sb2 := sb.duplicate()
        sb2.bg_color = bg.lightened(0.16)
        b.add_theme_stylebox_override("hover", sb2)
        var sb3 := sb.duplicate()
        sb3.bg_color = bg.darkened(0.16)
        b.add_theme_stylebox_override("pressed", sb3)
        b.add_theme_stylebox_override("disabled", sb3)
        return b

func _tex(path: String) -> Texture2D:
        if icon_cache.has(path):
                return icon_cache[path]
        var t: Texture2D = load(path)
        icon_cache[path] = t
        return t

# ================= ساخت =================
func _build_root() -> void:
        root = Control.new()
        root.name = "ShopRoot"
        root.set_anchors_preset(Control.PRESET_FULL_RECT)
        root.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(root)

## پنل ساخت‌وساز — بالا-راست، جمع‌شونده (هم‌ارز #buildPanel مرجع)
func _build_panel() -> void:
        panel = PanelContainer.new()
        panel.name = "BuildPanel"
        var sb := StyleBoxFlat.new()
        sb.bg_color = UiKit.BUILD_A.lerp(UiKit.BUILD_B, 0.45)
        sb.set_corner_radius_all(16)
        sb.border_color = Color(0.439, 0.561, 0.831, 0.8)
        sb.set_border_width_all(1)
        sb.content_margin_left = 0
        sb.content_margin_right = 0
        sb.content_margin_top = 0
        sb.content_margin_bottom = 0
        sb.shadow_color = Color(0, 0, 0, 0.45)
        sb.shadow_size = 10
        panel.add_theme_stylebox_override("panel", sb)
        # بالا-راست مثل مرجع: top:60 right:10 — رشد به سمت چپ (RTL)
        panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
        panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
        panel.grow_vertical = Control.GROW_DIRECTION_END
        panel.offset_right = -10
        panel.offset_top = 60
        panel.visible = false
        root.add_child(panel)

        var v := VBoxContainer.new()
        v.name = "PV"
        v.add_theme_constant_override("separation", 0)
        panel.add_child(v)

        # سربرگ جمع‌شونده (bp-head)
        head_btn = Button.new()
        head_btn.name = "BpHead"
        head_btn.text = ""
        head_btn.focus_mode = Control.FOCUS_NONE
        head_btn.text_direction = Control.TEXT_DIRECTION_RTL
        var hsb := StyleBoxFlat.new()
        hsb.bg_color = Color(0.102, 0.149, 0.29, 0.95)
        hsb.set_corner_radius_all(16)
        hsb.border_color = Color(0, 0, 0, 0)
        hsb.set_border_width_all(0)
        hsb.content_margin_left = 18
        hsb.content_margin_right = 18
        hsb.content_margin_top = 6
        hsb.content_margin_bottom = 6
        head_btn.add_theme_stylebox_override("normal", hsb)
        var hh := hsb.duplicate()
        hh.bg_color = Color(0.14, 0.2, 0.37, 0.95)
        head_btn.add_theme_stylebox_override("hover", hh)
        head_btn.add_theme_stylebox_override("pressed", hh)
        head_btn.add_theme_stylebox_override("disabled", hsb)
        var hh2 := HBoxContainer.new()
        hh2.set_anchors_preset(Control.PRESET_FULL_RECT)
        hh2.offset_left = 10
        hh2.offset_right = -10
        hh2.add_theme_constant_override("separation", 6)
        hh2.alignment = BoxContainer.ALIGNMENT_CENTER
        hh2.mouse_filter = Control.MOUSE_FILTER_IGNORE
        # RTL سربرگ مثل مرجع: آیکون ابزار راست، نام وسط، فلش جمع‌شدن چپ
        hh2.layout_direction = Control.LAYOUT_DIRECTION_RTL
        hh2.add_child(_glyph("tools", 17, UiKit.GOLD))
        hh2.add_child(_rtl(_label("ساخت‌وساز", 16, UiKit.GOLD, font_bold)))
        var chev_slot := Control.new()
        chev_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        hh2.add_child(chev_slot)
        head_chev = _glyph("chev_down", 13, UiKit.TXT_DIM, 1.2)
        hh2.add_child(head_chev)
        head_btn.add_child(hh2)
        head_btn.pressed.connect(toggle_panel)
        v.add_child(head_btn)

        # دکمهٔ طلایی «شب شود» — دکمهٔ شناور پایین-راست مثل نسخهٔ نهایی مرجع (v43);
        # فقط وقتی پنل جمع است دیده می‌شود (پنل باز → مخفی)، شب/گذار شب → مخفی
        night_btn = Button.new()
        night_btn.name = "BpNight"
        night_btn.text = ""
        night_btn.focus_mode = Control.FOCUS_NONE
        var nsb := StyleBoxFlat.new()
        nsb.bg_color = UiKit.NIGHT_A.lerp(UiKit.NIGHT_B, 0.5)
        nsb.set_corner_radius_all(19)
        nsb.content_margin_left = 24
        nsb.content_margin_right = 24
        nsb.content_margin_top = 10
        nsb.content_margin_bottom = 10
        nsb.shadow_color = Color(0.94, 0.71, 0.24, 0.35)
        nsb.shadow_size = 8
        night_btn.add_theme_stylebox_override("normal", nsb)
        var nh := nsb.duplicate()
        nh.bg_color = UiKit.NIGHT_A.lightened(0.08)
        night_btn.add_theme_stylebox_override("hover", nh)
        var np := nsb.duplicate()
        np.bg_color = UiKit.NIGHT_B.darkened(0.08)
        night_btn.add_theme_stylebox_override("pressed", np)
        var nv := HBoxContainer.new()
        nv.layout_direction = Control.LAYOUT_DIRECTION_RTL
        nv.set_anchors_preset(Control.PRESET_FULL_RECT)
        nv.offset_left = 24
        nv.offset_right = -24
        nv.alignment = BoxContainer.ALIGNMENT_CENTER
        nv.add_theme_constant_override("separation", 8)
        nv.mouse_filter = Control.MOUSE_FILTER_IGNORE
        nv.add_child(_glyph("moon", 17, UiKit.INK))
        nv.add_child(_rtl(_label("شب شود", 16, UiKit.INK, font_bold)))
        night_btn.add_child(nv)
        night_btn.pressed.connect(func() -> void: night_requested.emit())
        night_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
        night_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
        night_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
        night_btn.offset_right = -14
        night_btn.offset_bottom = -14
        night_btn.visible = false
        root.add_child(night_btn)

        # بدنهٔ بازشو: تب‌ها + کاشی‌ها + خط وضعیت
        var body := VBoxContainer.new()
        body.name = "Body"
        body.add_theme_constant_override("separation", 0)
        v.add_child(body)

        tabs_box = GridContainer.new()
        tabs_box.name = "BpTabs"
        tabs_box.layout_direction = Control.LAYOUT_DIRECTION_RTL
        tabs_box.columns = 5
        tabs_box.add_theme_constant_override("h_separation", 3)
        tabs_box.add_theme_constant_override("v_separation", 3)
        var tabs_pad := MarginContainer.new()
        tabs_pad.add_theme_constant_override("margin_left", 6)
        tabs_pad.add_theme_constant_override("margin_right", 6)
        tabs_pad.add_theme_constant_override("margin_top", 6)
        tabs_pad.add_theme_constant_override("margin_bottom", 2)
        tabs_pad.add_child(tabs_box)
        body.add_child(tabs_pad)
        for t in TFTD.BP_TABS:
                var b := _tab_button(str(t.label))
                b.name = "tab_" + str(t.id)
                b.pressed.connect(_on_tab.bind(str(t.id)))
                tabs_box.add_child(b)

        scroll = ScrollContainer.new()
        scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
        scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
        # ارتفاع متناسب محتوا مثل مرجع — بدون فضای خالی اضافی
        scroll.custom_minimum_size = Vector2(514, 0)
        var scroll_pad := MarginContainer.new()
        scroll_pad.add_theme_constant_override("margin_left", 6)
        scroll_pad.add_theme_constant_override("margin_right", 6)
        scroll_pad.add_theme_constant_override("margin_top", 4)
        scroll_pad.add_theme_constant_override("margin_bottom", 4)
        scroll_pad.add_child(scroll)
        body.add_child(scroll_pad)
        grid = GridContainer.new()
        grid.layout_direction = Control.LAYOUT_DIRECTION_RTL
        grid.columns = 5
        grid.add_theme_constant_override("h_separation", 6)
        grid.add_theme_constant_override("v_separation", 6)
        grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        scroll.add_child(grid)

        status_label = _rtl(_label("", 10, Color("#d7e0f5"), font_med))
        status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        status_label.visible = false
        var st_pad := MarginContainer.new()
        st_pad.add_theme_constant_override("margin_left", 8)
        st_pad.add_theme_constant_override("margin_right", 8)
        st_pad.add_theme_constant_override("margin_bottom", 6)
        st_pad.add_child(status_label)
        body.add_child(st_pad)

        _apply_collapsed()

func _tab_button(txt: String) -> Button:
        var b := Button.new()
        b.text = txt
        b.text_direction = Control.TEXT_DIRECTION_RTL
        b.focus_mode = Control.FOCUS_NONE
        b.add_theme_font_override("font", font_bold)
        b.add_theme_font_size_override("font_size", 12)
        b.custom_minimum_size = Vector2(92, 40)
        b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var sb := StyleBoxFlat.new()
        sb.bg_color = UiKit.TAB_A.lerp(UiKit.TAB_B, 0.4)
        sb.set_corner_radius_all(10)
        sb.border_color = UiKit.TAB_BORDER
        sb.set_border_width_all(1)
        sb.content_margin_left = 2
        sb.content_margin_right = 2
        b.add_theme_stylebox_override("normal", sb)
        var h := sb.duplicate()
        h.border_color = Color("#e8b54a")
        h.bg_color = UiKit.TAB_A.lightened(0.08)
        b.add_theme_stylebox_override("hover", h)
        b.add_theme_stylebox_override("pressed", h)
        b.add_theme_color_override("font_color", UiKit.TXT_DIM)
        return b

## حالت جمع‌شده: فقط سربرگ به‌صورت قرص (CSS: #buildPanel.collapsed)
func _apply_collapsed() -> void:
        var body: VBoxContainer = null
        if panel.has_node("PV/Body"):
                body = panel.get_node("PV/Body")
        if body != null:
                body.visible = not collapsed
        head_chev.kind = "chev_up" if collapsed else "chev_down"
        head_chev.queue_redraw()
        panel.custom_minimum_size.x = 170 if collapsed else 514

func toggle_panel() -> void:
        collapsed = not collapsed
        _apply_collapsed()

func open_panel(for_tab: String) -> void:
        if for_tab != "":
                tab = for_tab
        elif not bool(world.economy.peddler.here) and tab == "ped":
                tab = "up"
        collapsed = false
        _apply_collapsed()
        panel.visible = true
        refresh()
        opened.emit()

func _on_close() -> void:
        ## بستن مثل مرجع = جمع‌شدن به قرص سربرگ (پنل در گیم‌پلی همیشه هست)
        collapsed = true
        _apply_collapsed()
        closed.emit()

func toggle_from_key() -> void:
        ## کلید B — مثل مرجع: جمع/باز کردن پنل
        if panel.visible and not collapsed:
                toggle_panel()
        else:
                open_panel("")

func panel_open() -> bool:
        return panel.visible and not collapsed

func is_panel_visible() -> bool:
        return panel.visible

func show_status(txt: String) -> void:
        status_label.text = txt
        status_label.visible = txt != ""

func _on_tab(id: String) -> void:
        if id == "ped" and not bool(world.economy.peddler.here):
                return
        tab = id
        refresh()

# ================= حباب فروشنده =================
func _build_bubble() -> void:
        bubble = PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(0.086, 0.125, 0.239, 0.97)
        sb.set_corner_radius_all(16)
        sb.corner_detail = 8
        sb.border_color = Color("#6f8fd4")
        sb.set_border_width_all(1)
        sb.content_margin_left = 18
        sb.content_margin_right = 18
        sb.content_margin_top = 10
        sb.content_margin_bottom = 12
        sb.shadow_color = Color(0, 0, 0, 0.6)
        sb.shadow_size = 10
        bubble.add_theme_stylebox_override("panel", sb)
        bubble.visible = false
        bubble.mouse_filter = Control.MOUSE_FILTER_STOP
        root.add_child(bubble)
        var v := VBoxContainer.new()
        v.add_theme_constant_override("separation", 4)
        bubble.add_child(v)
        var hint := _rtl(_label("فروشندهٔ دوره‌گرد — برای ادامه لمس کن", 10, UiKit.TXT_DIM, font_med))
        v.add_child(hint)
        bubble_label = _rtl(_label("", 15, Color("#fdf7e3"), font_bold))
        bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        bubble_label.custom_minimum_size = Vector2(330, 0)
        v.add_child(bubble_label)
        bubble.gui_input.connect(func(ev: InputEvent) -> void:
                if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) \
                        or (ev is InputEventScreenTouch and ev.pressed):
                        bubble_advanced.emit()
                        bubble.accept_event())

# ================= کوله‌پشتی (بلوک ۱۳٫۰ مرجع — پایین-چپ) =================
func _build_backpack() -> void:
        # جعبهٔ واقعی (HBox) تا خودش اندازهٔ بچه‌ها را بگیرد — قبلاً Control خالی بود
        # و بچه‌ها از لبهٔ پایین بیرون می‌زدند. LTR تا لنگر قرینه نشود؛
        # ترتیب بچه‌ها: اسلات‌ها (گوشهٔ چپ) بعد قرص کوله (داخل‌تر) — مثل مرجع
        bp_box = HBoxContainer.new()
        bp_box.name = "BackpackBar"
        bp_box.add_theme_constant_override("separation", 6)
        bp_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
        bp_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
        bp_box.grow_horizontal = Control.GROW_DIRECTION_END
        bp_box.offset_left = 12
        bp_box.offset_bottom = -10
        bp_box.mouse_filter = Control.MOUSE_FILTER_PASS
        root.add_child(bp_box)

        # قرص حالت خالی (#bpk-cap compact) — آیکون راستِ متن (RTL داخلی)
        bp_cap = UiKit.cap_pill()
        var csb: StyleBoxFlat = bp_cap.get_theme_stylebox("panel")
        csb.border_color = UiKit.GOLD_BORDER
        var ch := HBoxContainer.new()
        ch.layout_direction = Control.LAYOUT_DIRECTION_RTL
        ch.add_theme_constant_override("separation", 5)
        ch.add_child(_glyph("backpack", 13, UiKit.GOLD))
        ch.add_child(_rtl(_label("کوله خالی — خرید از تب «بقا»", 12, UiKit.GOLD, font_bold)))
        bp_cap.add_child(ch)
        bp_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
        bp_box.add_child(bp_cap)

        # اسلات‌ها (#bpkSlots)
        bp_slots_box = HBoxContainer.new()
        bp_slots_box.layout_direction = Control.LAYOUT_DIRECTION_RTL
        bp_slots_box.add_theme_constant_override("separation", 5)
        bp_slots_box.mouse_filter = Control.MOUSE_FILTER_PASS
        bp_box.add_child(bp_slots_box)
        var touch: bool = world != null and world.hud != null and world.hud.touch_mode
        for i in range(Economy.BACKPACK_SLOTS):
                var b := _button("", 12, Color(0, 0, 0, 0.25), Color(0.9, 0.93, 0.97))
                b.custom_minimum_size = Vector2(52 if touch else 46, 52 if touch else 46)
                b.name = "slot_%d" % i
                b.pressed.connect(func() -> void: use_slot_requested.emit(i))
                var ssb := StyleBoxFlat.new()
                ssb.bg_color = Color(0.02, 0.04, 0.09, 0.55)
                ssb.set_corner_radius_all(10)
                ssb.border_color = UiKit.TILE_BORDER
                ssb.set_border_width_all(1)
                b.add_theme_stylebox_override("normal", ssb)
                var sh := ssb.duplicate()
                sh.border_color = UiKit.GOLD
                b.add_theme_stylebox_override("hover", sh)
                var sp2 := ssb.duplicate()
                sp2.bg_color = Color(0.02, 0.04, 0.09, 0.8)
                b.add_theme_stylebox_override("pressed", sp2)
                b.add_theme_stylebox_override("disabled", ssb)
                var ic := TextureRect.new()
                ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
                ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
                ic.set_anchors_preset(Control.PRESET_FULL_RECT)
                ic.offset_left = 4
                ic.offset_top = 4
                ic.offset_right = -4
                ic.offset_bottom = -4
                ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
                ic.name = "icon"
                b.add_child(ic)
                var vi := VecIcon.new()
                vi.kind = ""
                vi.set_anchors_preset(Control.PRESET_FULL_RECT)
                vi.mouse_filter = Control.MOUSE_FILTER_IGNORE
                vi.name = "vec"
                b.add_child(vi)
                var plus := _rtl(_label("+", 15, Color("#93a9d8"), font_bold))
                plus.set_anchors_preset(Control.PRESET_FULL_RECT)
                plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
                plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
                plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
                plus.name = "plus"
                b.add_child(plus)
                var kb := _rtl(_label("", 8, Color("#cdd9f4"), font_bold))
                kb.set_anchors_preset(Control.PRESET_TOP_RIGHT)
                kb.grow_horizontal = Control.GROW_DIRECTION_BEGIN
                kb.offset_left = -18
                kb.offset_right = -2
                kb.offset_top = -5
                kb.offset_bottom = 9
                kb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
                kb.mouse_filter = Control.MOUSE_FILTER_IGNORE
                kb.name = "key"
                var kbg := PanelContainer.new()
                var ksb := StyleBoxFlat.new()
                ksb.bg_color = Color(0.16, 0.23, 0.41, 0.95)
                ksb.set_corner_radius_all(5)
                ksb.border_color = UiKit.BTN_BORDER
                ksb.set_border_width_all(1)
                ksb.content_margin_left = 3
                ksb.content_margin_right = 3
                ksb.content_margin_top = 0
                ksb.content_margin_bottom = 1
                kbg.add_theme_stylebox_override("panel", ksb)
                kbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
                kbg.name = "keybg"
                kbg.add_child(kb)
                kbg.set_anchors_preset(Control.PRESET_TOP_RIGHT)
                kbg.grow_horizontal = Control.GROW_DIRECTION_BEGIN
                kbg.offset_left = -17
                kbg.offset_right = -3
                kbg.offset_top = -6
                kbg.offset_bottom = 8
                b.add_child(kbg)
                bp_slots_box.add_child(b)
                slots.append(b)
        # ترتیب جعبهٔ کوله (LTR): اسلات‌ها سمت گوشهٔ چپ، قرص کوله داخل‌تر — مثل مرجع
        bp_box.move_child(bp_slots_box, 0)

# ================= دیالوگ دستفروش (peddlerPanel مرجع — کارت مرکزی بنفش) =================
func _build_ped_dialog() -> void:
        ped_dialog = Control.new()
        ped_dialog.name = "PeddlerBox"
        ped_dialog.set_anchors_preset(Control.PRESET_FULL_RECT)
        ped_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
        ped_dialog.visible = false
        var dim := ColorRect.new()
        dim.color = UiKit.PED_DIM
        dim.set_anchors_preset(Control.PRESET_FULL_RECT)
        dim.mouse_filter = Control.MOUSE_FILTER_STOP
        ped_dialog.add_child(dim)
        root.add_child(ped_dialog)

        ped_panel = PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = UiKit.PED_A.lerp(UiKit.PED_B, 0.4)
        sb.set_corner_radius_all(22)
        sb.border_color = UiKit.PED_BORDER
        sb.set_border_width_all(1)
        sb.content_margin_left = 10
        sb.content_margin_right = 10
        sb.content_margin_top = 10
        sb.content_margin_bottom = 10
        sb.shadow_color = Color(0, 0, 0, 0.7)
        sb.shadow_size = 18
        ped_panel.add_theme_stylebox_override("panel", sb)
        # عرض مرجع: 478 منطقی (اندازه‌گیری #peddlerPanel)
        ped_panel.custom_minimum_size = Vector2(478, 0)
        var cc := CenterContainer.new()
        cc.set_anchors_preset(Control.PRESET_FULL_RECT)
        cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
        ped_dialog.add_child(cc)
        cc.add_child(ped_panel)

        var v := VBoxContainer.new()
        v.add_theme_constant_override("separation", 4)
        ped_panel.add_child(v)

        # سربرگ: RTL مثل مرجع — چهرهٔ دایره‌ای راست، نام وسط، X دایره‌ای چپ
        var head := HBoxContainer.new()
        head.layout_direction = Control.LAYOUT_DIRECTION_RTL
        head.add_theme_constant_override("separation", 8)
        v.add_child(head)
        var face_frame := PanelContainer.new()
        var fsb := StyleBoxFlat.new()
        fsb.bg_color = Color("#0a0818")
        fsb.set_corner_radius_all(32)
        fsb.border_color = Color("#4a3a6a")
        fsb.set_border_width_all(2)
        fsb.content_margin_left = 3
        fsb.content_margin_right = 3
        fsb.content_margin_top = 3
        fsb.content_margin_bottom = 3
        face_frame.add_theme_stylebox_override("panel", fsb)
        face_frame.custom_minimum_size = Vector2(64, 64)
        ped_face = TextureRect.new()
        ped_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        ped_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        ped_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
        face_frame.add_child(ped_face)
        head.add_child(face_frame)
        var title := _rtl(_label("دستفروشِ\nمرموز", 15, Color("#e4d9ff"), font_bold))
        title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        head.add_child(title)
        var close_b := _button("", 15, Color(0, 0, 0, 0.35), Color("#d8c9ff"))
        close_b.custom_minimum_size = Vector2(40, 40)
        var csb2 := StyleBoxFlat.new()
        csb2.bg_color = Color(0, 0, 0, 0.35)
        csb2.set_corner_radius_all(20)
        csb2.border_color = Color("#4a3a6a")
        csb2.set_border_width_all(1)
        close_b.add_theme_stylebox_override("normal", csb2)
        var chb := csb2.duplicate()
        chb.border_color = UiKit.GOLD
        close_b.add_theme_stylebox_override("hover", chb)
        close_b.add_child(_glyph("close", 15, Color("#d8c9ff")))
        close_b.pressed.connect(close_ped_dialog)
        head.add_child(close_b)

        var note := _rtl(_label("«فقط امروز اینجام...»", 12, Color("#cbbfa8"), font_med))
        note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        v.add_child(note)

        ped_stock_box = VBoxContainer.new()
        ped_stock_box.add_theme_constant_override("separation", 7)
        v.add_child(ped_stock_box)

## ردیف کالای دستفروش (pd-item — چیدمان ستونی خوانا)
func _make_ped_row(i: int) -> Button:
        var b := Button.new()
        b.text = ""
        b.focus_mode = Control.FOCUS_NONE
        b.text_direction = Control.TEXT_DIRECTION_RTL
        var sb := StyleBoxFlat.new()
        sb.bg_color = UiKit.PED_ITEM_A.lerp(UiKit.PED_ITEM_B, 0.4)
        sb.set_corner_radius_all(10)
        sb.border_color = UiKit.PED_ITEM_BORDER
        sb.set_border_width_all(1)
        sb.content_margin_left = 9
        sb.content_margin_right = 9
        sb.content_margin_top = 7
        sb.content_margin_bottom = 7
        b.add_theme_stylebox_override("normal", sb)
        var h := sb.duplicate()
        h.border_color = UiKit.GOLD
        b.add_theme_stylebox_override("hover", h)
        var p := sb.duplicate()
        p.bg_color = sb.bg_color.darkened(0.12)
        b.add_theme_stylebox_override("pressed", p)
        b.add_theme_stylebox_override("disabled", sb)

        var it: Dictionary = world.peddler_stock[i]
        var id := str(it.id)
        var def: Dictionary = TFTD.BLUEPRINTS[id] if it.get("bp", false) else TFTD.RARE[id]
        var tex_path: String = str(TFTD.TILE_TEX.get(id, ""))
        var vec := ""
        if tex_path == "":
                vec = ("bp" + id) if it.get("bp", false) else id

        var hh := HBoxContainer.new()
        hh.layout_direction = Control.LAYOUT_DIRECTION_RTL
        hh.set_anchors_preset(Control.PRESET_FULL_RECT)
        hh.offset_left = 9
        hh.offset_right = -9
        hh.offset_top = 7
        hh.offset_bottom = -7
        hh.add_theme_constant_override("separation", 9)
        hh.mouse_filter = Control.MOUSE_FILTER_IGNORE

        # آیکون کالا
        var holder := Control.new()
        holder.custom_minimum_size = Vector2(46, 46)
        holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
        if tex_path != "":
                var ic := TextureRect.new()
                ic.texture = _tex(tex_path)
                ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
                ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
                ic.set_anchors_preset(Control.PRESET_FULL_RECT)
                ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
                holder.add_child(ic)
        else:
                var vi := VecIcon.new()
                vi.kind = vec
                vi.set_anchors_preset(Control.PRESET_FULL_RECT)
                vi.mouse_filter = Control.MOUSE_FILTER_IGNORE
                holder.add_child(vi)
        hh.add_child(holder)

        # نام + توضیح + قرص قیمت
        var info := VBoxContainer.new()
        info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        info.add_theme_constant_override("separation", 2)
        info.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var nm := _rtl(_label(str(def.name), 12, Color(str(def.color)) if def.has("color") else Color("#eef1fa"), font_bold))
        nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        info.add_child(nm)
        var sub := _rtl(_label(str(def.get("desc", "")), 10, Color("#bcb1e0"), font_med))
        sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        info.add_child(sub)
        var price_row := HBoxContainer.new()
        price_row.add_theme_constant_override("separation", 0)
        var pill := UiKit.cap_pill()
        var pl := _rtl(_label("", 11, UiKit.GOLD, font_bold))
        pl.name = "price"
        pill.add_child(pl)
        var pr := MarginContainer.new()
        pr.add_theme_constant_override("margin_top", 5)
        pr.add_child(pill)
        price_row.add_child(pr)
        price_row.alignment = BoxContainer.ALIGNMENT_END  # قرص قیمت پایین-چپ ردیف (RTL: END=چپ)
        info.add_child(price_row)
        hh.add_child(info)

        # نشان «تازه!» برای نقشهٔ ساخت (pd-bp مرجع)
        if it.get("bp", false):
                var new_b := PanelContainer.new()
                var nsb := StyleBoxFlat.new()
                nsb.bg_color = Color("#7be389")
                nsb.set_corner_radius_all(5)
                nsb.content_margin_left = 4
                nsb.content_margin_right = 4
                nsb.content_margin_top = 0
                nsb.content_margin_bottom = 1
                new_b.add_theme_stylebox_override("panel", nsb)
                new_b.add_child(_rtl(_label("تازه!", 8, Color("#0d2a12"), font_bold)))
                info.add_child(new_b)

        b.add_child(hh)
        b.custom_minimum_size = Vector2(0, 72)
        b.pressed.connect(func() -> void: peddler_buy_requested.emit(i))
        b.set_meta("price_label", pl)
        b.set_meta("def", def)
        b.set_meta("idx", i)
        return b

func open_ped_dialog() -> void:
        if world == null or world.peddler_stock.is_empty():
                return
        tab = "ped"
        for c in ped_stock_box.get_children():
                ped_stock_box.remove_child(c)
                c.queue_free()
        ped_rows = []
        for i in range(world.peddler_stock.size()):
                var row := _make_ped_row(i)
                ped_stock_box.add_child(row)
                ped_rows.append(row)
        _refresh_ped_rows()
        # چهرهٔ فروشنده از اسپرایت‌های موجود کاربر
        if world.peddler != null and world.peddler.frames.size() > 0:
                ped_face.texture = world.peddler.frames[0]
        ped_dialog.visible = true
        # کاشی‌های تب «دستفروش» پنل هم همگام می‌مانند (خرید از هر دو مسیر)
        refresh()

func close_ped_dialog() -> void:
        ped_dialog.visible = false

func ped_dialog_open() -> bool:
        return ped_dialog != null and ped_dialog.visible

func _refresh_ped_rows() -> void:
        for i in range(ped_rows.size()):
                var it: Dictionary = world.peddler_stock[i] if i < world.peddler_stock.size() else {}
                if it.is_empty():
                        continue
                var def: Dictionary = ped_rows[i].get_meta("def")
                var pl: Label = ped_rows[i].get_meta("price_label")
                var bought: bool = it.get("bought", false)
                pl.text = "خریداری شد" if bought else Gfx.fa_num(int(def.price)) + " سکه"
                pl.add_theme_color_override("font_color", UiKit.GREEN_OK if bought else UiKit.GOLD)
                ped_rows[i].disabled = bought
                ped_rows[i].modulate = Color(0.6, 0.6, 0.65, 0.9) if bought else Color.WHITE

# ================= پیل بازگشایی دستفروش (شیار ۲ ستون چپ) =================
func _build_ped_reopen() -> void:
        ped_reopen = Button.new()
        ped_reopen.name = "PedReopenBtn"
        ped_reopen.text = ""
        ped_reopen.focus_mode = Control.FOCUS_NONE
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color("#6a4a9e").lerp(Color("#3d2a63"), 0.5)
        sb.set_corner_radius_all(14)
        sb.border_color = Color("#a98ae0")
        sb.set_border_width_all(2)
        sb.content_margin_left = 13
        sb.content_margin_right = 13
        sb.content_margin_top = 11
        sb.content_margin_bottom = 11
        sb.shadow_color = Color(0, 0, 0, 0.5)
        sb.shadow_size = 8
        ped_reopen.add_theme_stylebox_override("normal", sb)
        var h := sb.duplicate()
        h.border_color = UiKit.GOLD
        ped_reopen.add_theme_stylebox_override("hover", h)
        ped_reopen.add_theme_stylebox_override("pressed", sb)
        var hv := HBoxContainer.new()
        hv.set_anchors_preset(Control.PRESET_FULL_RECT)
        hv.offset_left = 13
        hv.offset_right = -13
        hv.add_theme_constant_override("separation", 7)
        hv.alignment = BoxContainer.ALIGNMENT_CENTER
        hv.mouse_filter = Control.MOUSE_FILTER_IGNORE
        hv.add_child(_glyph("bag", 19, Color("#cdb2f5")))
        hv.add_child(_rtl(_label("دستفروش مرموز", 14, Color("#ffe9b3"), font_black)))
        ped_reopen.add_child(hv)
        ped_reopen.set_anchors_preset(Control.PRESET_TOP_LEFT)
        ped_reopen.offset_left = 12
        ped_reopen.offset_top = 148
        ped_reopen.visible = false
        ped_reopen.pressed.connect(func() -> void:
                if world != null and world.peddler.phase == "stay":
                        world.peddler.position.x = TFTD.TOWER_X - 84.0
                open_ped_dialog())
        root.add_child(ped_reopen)

# ================= آیکون برداری کالاها (بدون تصویر جدید) =================
class VecIcon extends Control:
        var kind := ""
        func _draw() -> void:
                if kind == "":
                        return
                draw_set_transform(Vector2(size.x / 2.0, size.y / 2.0))
                var c := self
                if kind == "battery":
                        c.draw_rect(Rect2(-11, -6, 20, 12), Color("#3a4150"))
                        c.draw_rect(Rect2(9, -3, 4, 6), Color("#7be389"))
                        c.draw_rect(Rect2(-8, -3.5, 12, 7), Color("#7be389"))
                elif kind == "canned":
                        c.draw_rect(Rect2(-9, -9, 18, 18), Color("#9aa4ae"))
                        c.draw_rect(Rect2(-9, -9, 18, 4.5), Color("#c6ced6"))
                        c.draw_rect(Rect2(-9, -3, 18, 6), Color("#e8a13c"))
                        c.draw_rect(Rect2(-9, -3, 18, 6), Color(0, 0, 0, 0.18), false, 1.0)
                        c.draw_rect(Rect2(-9, -9, 18, 18), Color("#5d6570"), false, 1.2)
                elif kind == "tesla" or kind == "bpTesla":
                        c.draw_rect(Rect2(-10, 2, 20, 10), Color("#2c3440"))
                        for k in range(4):
                                c.draw_line(Vector2(-7, -k * 3), Vector2(7, -k * 3), Color("#b0793c"), 2.0, true)
                        c.draw_circle(Vector2.ZERO, 7, Color(0.753, 0.302, 1.0, 0.4))
                        c.draw_circle(Vector2.ZERO, 4.5, Color("#c04dff"))
                        c.draw_circle(Vector2.ZERO, 2, Color("#e8c3ff"))
                elif kind == "missile" or kind == "bpMissile":
                        c.draw_rect(Rect2(-9, 4, 18, 8), Color("#3a4150"))
                        c.draw_set_transform(Vector2(c.size.x / 2.0, c.size.y / 2.0 - 2), -0.6)
                        Gfx.rr_fill(c, -4, -8, 8, 16, 3, Color("#c9542e"))
                        c.draw_circle(Vector2(0, -8), 2.6, Color("#ffd873"))
                        Gfx.rr_fill(c, -7, 4, 4, 5, 1.5, Color("#e8b54a"))
                elif kind == "flame" or kind == "bpFlame":
                        c.draw_rect(Rect2(-10, 2, 20, 10), Color("#6e2a22"))
                        c.draw_circle(Vector2(0, -4), 6, Color(1, 0.5, 0.15, 0.5))
                        c.draw_circle(Vector2(0, -6), 4, Color("#ffb347"))
                        c.draw_circle(Vector2(0, -8), 2.4, Color("#ffe9a8"))
                draw_set_transform_matrix(Transform2D())

# ================= کاشی فروشگاه (bp-tile مرجع — ۳ ستونه) =================
func _make_tile(kind: String, tex_path: String, vec_kind: String) -> Button:
        var b := Button.new()
        b.name = "tile_" + kind
        b.text = ""
        b.focus_mode = Control.FOCUS_NONE
        b.text_direction = Control.TEXT_DIRECTION_RTL
        b.custom_minimum_size = Vector2(88, 119)
        var sb := StyleBoxFlat.new()
        sb.bg_color = UiKit.TILE_A.lerp(UiKit.TILE_B, 0.42)
        sb.set_corner_radius_all(13)
        sb.border_color = UiKit.TILE_BORDER
        sb.set_border_width_all(2)
        b.add_theme_stylebox_override("normal", sb)
        var sbh := sb.duplicate()
        sbh.border_color = UiKit.GOLD_BORDER
        sbh.bg_color = UiKit.TILE_A.lightened(0.1)
        b.add_theme_stylebox_override("hover", sbh)
        b.add_theme_stylebox_override("pressed", sb.duplicate())
        b.add_theme_stylebox_override("disabled", sb.duplicate())
        var v := VBoxContainer.new()
        v.set_anchors_preset(Control.PRESET_FULL_RECT)
        v.offset_left = 3
        v.offset_top = 5
        v.offset_right = -3
        v.offset_bottom = -3
        v.alignment = BoxContainer.ALIGNMENT_BEGIN
        v.add_theme_constant_override("separation", 2)
        v.mouse_filter = Control.MOUSE_FILTER_IGNORE
        b.add_child(v)
        var ic_holder := CenterContainer.new()
        ic_holder.custom_minimum_size = Vector2(0, 50)
        ic_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
        v.add_child(ic_holder)
        if tex_path != "":
                var ic := TextureRect.new()
                ic.texture = _tex(tex_path)
                ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
                ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
                ic.custom_minimum_size = Vector2(46, 46)
                ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
                ic_holder.add_child(ic)
        else:
                var vi := VecIcon.new()
                vi.kind = vec_kind
                vi.custom_minimum_size = Vector2(44, 44)
                vi.mouse_filter = Control.MOUSE_FILTER_IGNORE
                ic_holder.add_child(vi)
        var nm := _rtl(_label("", 11, Color("#eef1fa"), font_semi))
        nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        nm.autowrap_mode = TextServer.AUTOWRAP_OFF
        nm.clip_text = true
        nm.custom_minimum_size = Vector2(0, 18)
        v.add_child(nm)
        # قرص قیمت با نقطهٔ سکه (bp-price مرجع)
        var pill := UiKit.cap_pill()
        pill.name = "price_pill"
        var psb: StyleBoxFlat = pill.get_theme_stylebox("panel")
        psb.bg_color = Color(0.016, 0.031, 0.07, 0.9)
        psb.border_color = Color("#4a3d1e")
        psb.content_margin_left = 5
        psb.content_margin_right = 7
        psb.content_margin_top = 1
        psb.content_margin_bottom = 1
        var pw := HBoxContainer.new()
        pw.add_theme_constant_override("separation", 3)
        pw.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var coin_dot := UiKit.Glyph.new()
        coin_dot.kind = "coin"
        coin_dot.col = Color.WHITE
        coin_dot.custom_minimum_size = Vector2(8, 8)
        coin_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
        pw.add_child(coin_dot)
        var pr := _rtl(_label("", 11, UiKit.GOLD, font_bold))
        pr.name = "price"
        pw.add_child(pr)
        pill.add_child(pw)
        var pc := CenterContainer.new()
        pc.custom_minimum_size = Vector2(0, 19)
        pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
        pc.add_child(pill)
        v.add_child(pc)
        # نشان کلید کوچک (bp-key مرجع) — فقط PC
        var kb := _rtl(_label("", 8, Color("#8fa3cf"), font_bold))
        kb.name = "bpkey"
        kb.set_anchors_preset(Control.PRESET_TOP_RIGHT)
        kb.grow_horizontal = Control.GROW_DIRECTION_BEGIN
        kb.offset_left = -22
        kb.offset_right = -4
        kb.offset_top = 1
        kb.offset_bottom = 13
        kb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        kb.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var kbg := PanelContainer.new()
        var ksb := StyleBoxFlat.new()
        ksb.bg_color = Color(0.102, 0.145, 0.275, 0.95)
        ksb.set_corner_radius_all(4)
        ksb.border_color = Color("#33477c")
        ksb.set_border_width_all(1)
        ksb.content_margin_left = 3
        ksb.content_margin_right = 3
        ksb.content_margin_top = 0
        ksb.content_margin_bottom = 1
        kbg.add_theme_stylebox_override("panel", ksb)
        kbg.name = "bpkeybg"
        kbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
        kbg.add_child(kb)
        kbg.set_anchors_preset(Control.PRESET_TOP_RIGHT)
        kbg.grow_horizontal = Control.GROW_DIRECTION_BEGIN
        kbg.offset_left = -21
        kbg.offset_right = -5
        kbg.offset_top = 2
        kbg.offset_bottom = 14
        b.add_child(kbg)
        # نشان «در دست» برای سلاح انتخاب‌شده (armed مرجع)
        var armed := _rtl(_label("✓ در دست", 8, UiKit.GOLD, font_bold))
        armed.name = "armed"
        armed.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
        armed.grow_vertical = Control.GROW_DIRECTION_BEGIN
        armed.offset_bottom = 1
        armed.offset_top = -11
        armed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        armed.mouse_filter = Control.MOUSE_FILTER_IGNORE
        armed.visible = false
        b.add_child(armed)
        b.set_meta("name_label", nm)
        b.set_meta("price_label", pr)
        b.set_meta("pill", pill)
        return b

# ================= منطق تب‌ها =================
func refresh() -> void:
        # تب دستفروش فقط وقتی فروشنده اینجاست
        tabs_box.get_node("tab_ped").visible = bool(world.economy.peddler.here)
        for t in TFTD.BP_TABS:
                var b: Button = tabs_box.get_node("tab_" + str(t.id))
                var on := tab == str(t.id)
                var sb: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate()
                if on:
                        if tab == "ped":
                                sb.bg_color = Color("#6a52a0").lerp(Color("#4a3a72"), 0.4)
                                sb.border_color = Color("#a98ae0")
                                b.add_theme_color_override("font_color", Color.WHITE)
                        else:
                                sb.bg_color = UiKit.NIGHT_A.lerp(UiKit.NIGHT_B, 0.5)
                                sb.border_color = UiKit.NIGHT_A
                                b.add_theme_color_override("font_color", UiKit.INK)
                else:
                        sb.bg_color = UiKit.TAB_A.lerp(UiKit.TAB_B, 0.4)
                        sb.border_color = UiKit.TAB_BORDER
                        b.add_theme_color_override("font_color", UiKit.TXT_DIM)
                b.add_theme_stylebox_override("normal", sb)
        for c in grid.get_children():
                grid.remove_child(c)
                c.queue_free()
        tiles.clear()
        stock_tiles.clear()
        if tab == "ped":
                _build_stock_tiles()
        else:
                for d in TFTD.BUILD_DEFS:
                        if str(d.tab) != tab:
                                continue
                        var kind := str(d.kind)
                        var tex_path: String = str(TFTD.TILE_TEX.get(kind, ""))
                        var vec := ""
                        if tex_path == "":
                                vec = kind
                        var b := _make_tile(kind, tex_path, vec)
                        grid.add_child(b)
                        tiles[kind] = b
                        b.pressed.connect(_on_tile.bind(kind))
        _refresh_tile_texts()
        _fit_scroll()

## ارتفاع ناحیهٔ کاشی‌ها متناسب محتوا — مثل مرجع (پنل بدون فضای خالی)
func _fit_scroll() -> void:
        var rows := int(ceil(grid.get_child_count() / 5.0))
        scroll.custom_minimum_size.y = clampf(rows * 119.0 + maxf(0, rows - 1) * 6.0 + 8.0, 0.0, 330.0)

func _build_stock_tiles() -> void:
        var stock: Array = world.peddler_stock
        for i in range(stock.size()):
                var it: Dictionary = stock[i]
                var id := str(it.id)
                var def: Dictionary = TFTD.BLUEPRINTS[id] if it.get("bp", false) else TFTD.RARE[id]
                var tex_path: String = str(TFTD.TILE_TEX.get(id, ""))
                var vec := ""
                if tex_path == "":
                        vec = ("bp" + id) if it.get("bp", false) else id
                var b := _make_tile(id, tex_path, vec)
                var nm: Label = b.get_meta("name_label")
                nm.text = str(def.name)
                nm.add_theme_color_override("font_color", Color(str(def.color)))
                var pr: Label = b.get_meta("price_label")
                pr.text = ("خریداری شد" if it.get("bought", false) else Gfx.fa_num(int(def.price)))
                pr.add_theme_color_override("font_color", UiKit.GREEN_OK if it.get("bought", false) else UiKit.GOLD)
                grid.add_child(b)
                var idx := i
                b.pressed.connect(func() -> void: peddler_buy_requested.emit(idx))
                stock_tiles.append({"btn": b, "def": def})

## متن نام/قیمت/وضعیت همهٔ کاشی‌های فروشگاه (هم‌ارز tileStatus مرجع — خط ۲۰۰۹۲)
func _refresh_tile_texts() -> void:
        var eco: Economy = world.economy
        if tab == "ped":
                var stock: Array = world.peddler_stock
                for i in range(stock_tiles.size()):
                        var it: Dictionary = stock[i] if i < stock.size() else {}
                        if it.is_empty():
                                continue
                        var def: Dictionary = TFTD.BLUEPRINTS[str(it.id)] if it.get("bp", false) else TFTD.RARE[str(it.id)]
                        var b: Button = stock_tiles[i].btn
                        var nm: Label = b.get_meta("name_label")
                        nm.text = str(def.name)
                        var pr: Label = b.get_meta("price_label")
                        var bought: bool = it.get("bought", false)
                        pr.text = "خریداری شد" if bought else Gfx.fa_num(int(def.price))
                        pr.add_theme_color_override("font_color", UiKit.GREEN_OK if bought else UiKit.GOLD)
                        show_status(str(def.desc) if not bought else "این کالا خریداری شد — کالای بعدی را ببین")
                return
        var touch: bool = world != null and world.hud != null and world.hud.touch_mode
        for d in TFTD.BUILD_DEFS:
                var kind := str(d.kind)
                if not tiles.has(kind):
                        continue
                var b: Button = tiles[kind]
                var nm: Label = b.get_meta("name_label")
                var pr: Label = b.get_meta("price_label")
                nm.text = str(d.name)
                var st := _tile_status(kind)
                pr.text = st.price_txt
                pr.add_theme_color_override("font_color", st.color)
                # نشان کلید سلاح‌ها (فقط PC)
                var kbg: PanelContainer = b.get_node_or_null("bpkeybg")
                if kbg != null:
                        var kb: Label = kbg.get_node("bpkey")
                        if TFTD.WEAPONS.has(kind):
                                kb.text = str(TFTD.WEAPONS[kind].key)
                                kbg.visible = not touch
                        else:
                                kbg.visible = false
                # حالت «در دست» سلاح
                var armed_lbl: Label = b.get_node_or_null("armed")
                if armed_lbl != null:
                        armed_lbl.visible = TFTD.WEAPONS.has(kind) and kind == eco.current_weapon
                # کاشی قفل (نقشهٔ دستفروش لازم)
                if TFTD.TURRETS.has(kind):
                        var td: Dictionary = TFTD.TURRETS[kind]
                        var locked := bool(td.get("rare", false)) and not bool(eco.bps[kind])
                        var ssb: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate()
                        ssb.border_color = Color("#2c3f70") if locked else UiKit.TILE_BORDER
                        b.add_theme_stylebox_override("normal", ssb)
                        b.modulate = Color(0.82, 0.85, 0.9) if locked else Color.WHITE
                b.mouse_entered.connect(func() -> void: show_status(st.tip))
        # بدون خط وضعیت پیش‌فرض — تولتیپ فقط هنگام اشاره (مرجع: #bpTip شناور)

func _tile_status(kind: String) -> Dictionary:
        var eco: Economy = world.economy
        var out := {"price_txt": "", "tip": "", "color": UiKit.GOLD}
        if kind == "flashlight":
                if eco.torch.owned:
                        out.price_txt = "خریده شد"
                        out.color = UiKit.GREEN_OK
                        out.tip = "خریده شد — باتری: " + Gfx.fa_num(int(round(float(eco.torch.battery)))) + "٪ (کلید L در فازهای بعد)"
                else:
                        out.price_txt = Gfx.fa_num(int(TFTD.GEAR.flashlight.price))
                        out.tip = "برای مه و قطع برق لازمش داری"
                return out
        if kind == "battery" or kind == "canned" or kind == "medkit":
                var g: Dictionary = TFTD.GEAR[kind]
                out.price_txt = Gfx.fa_num(int(g.price))
                out.tip = "داخل کوله: " + Gfx.fa_num(eco.count_item(kind)) + " — " + str(g.desc)
                return out
        if TFTD.WEAPONS.has(kind):
                if kind == eco.current_weapon:
                        out.price_txt = "در دستت"
                        out.color = UiKit.BLUE_INFO
                        out.tip = "همین الان در دستته"
                elif bool(eco.weapon_owned[kind]):
                        out.price_txt = "مالِ خودت"
                        out.color = UiKit.GREEN_OK
                        out.tip = "مالِ خودته — یک ضربه بزن تا در دستت بیاد"
                else:
                        out.price_txt = Gfx.fa_num(int(TFTD.WEAPONS[kind].price))
                        out.tip = str(TFTD.WEAPONS[kind].name) + " — بعد از خرید برای همیشه مالِ خودت"
                return out
        if kind == "repair":
                var hp := int(ceil(float(world.tower_hp)))
                var mx := int(world.tower_max)
                if hp >= mx - 1:
                        out.price_txt = "برج سالم"
                        out.color = UiKit.GREEN_OK
                        out.tip = "برج سالم است"
                else:
                        out.price_txt = Gfx.fa_num(int(TFTD.UPGRADES.repair.price))
                        out.tip = "جون برج: " + Gfx.fa_num(hp) + "/" + Gfx.fa_num(mx) + " — ترمیم ۵۰٪"
                return out
        if TFTD.TURRETS.has(kind):
                var td: Dictionary = TFTD.TURRETS[kind]
                if bool(td.get("rare", false)) and not bool(eco.bps[kind]):
                        out.price_txt = "نقشه لازم"
                        out.color = Color(0.8, 0.82, 0.9)
                        out.tip = "نقشهٔ ساختش فقط از «دستفروش مرموز» می‌آید"
                        return out
                var cnt := 0
                for t in world.turrets:
                        if t.type == kind:
                                cnt += 1
                out.price_txt = Gfx.fa_num(int(td.price))
                out.tip = (Gfx.fa_num(cnt) + " عدد فعال • " if cnt > 0 else "") + "کلیک = انتخاب محل نصب روی زمین"
                return out
        # ارتقاهای سطح‌دار
        var u: Dictionary = TFTD.UPGRADES[kind]
        var bd := {}
        for d2 in TFTD.BUILD_DEFS:
                if str(d2.kind) == kind:
                        bd = d2
                        break
        var lvl := int(eco.upgrades[kind])
        if lvl >= int(u.max):
                out.price_txt = "حداکثر"
                out.color = UiKit.GREEN_OK
                out.tip = str(bd.get("name", kind)) + " — حداکثر سطح"
        else:
                out.price_txt = Gfx.fa_num(eco.price_of(kind))
                out.tip = "سطح " + Gfx.fa_num(lvl) + "/" + Gfx.fa_num(int(u.max)) + " — " + str(bd.get("desc", ""))
        return out

func _on_tile(kind: String) -> void:
        if kind == "pistol" or kind == "shotgun" or kind == "mg":
                weapon_selected.emit(kind)
                return
        if TFTD.TURRETS.has(kind):
                placement_requested.emit(kind)
                return
        buy_requested.emit(kind)

# ================= افکت‌ها =================
## لرزش/قرمز شدن کاشی هنگام نداشتن پول کافی (هم‌ارز denyBPItem مرجع)
func deny_tile(kind: String) -> void:
        var b: Button = null
        if tiles.has(kind):
                b = tiles[kind]
        if b != null:
                _deny_anim(b)

func deny_stock(idx: int) -> void:
        if idx >= 0 and idx < stock_tiles.size():
                _deny_anim(stock_tiles[idx].btn)
        if idx >= 0 and idx < ped_rows.size():
                _deny_anim(ped_rows[idx])

func _deny_anim(b: Button) -> void:
        b.modulate = Color(1, 0.45, 0.4)
        var tw := create_tween()
        tw.tween_property(b, "modulate", Color(1, 1, 1), 0.5)

## لرزش پنل هنگام کلک فروشنده (pdScam مرجع)
func scam_shake() -> void:
        var tw := create_tween()
        var base := ped_panel.position
        for i in range(6):
                var off := 8.0 if i % 2 == 0 else -8.0
                tw.tween_property(ped_panel, "position:x", base.x + off, 0.04)
        tw.tween_property(ped_panel, "position:x", base.x, 0.04)

# ================= حباب فروشنده =================
func show_bubble(txt: String, ped_pos: Vector2) -> void:
        bubble_label.text = txt
        bubble.visible = true
        var size := Vector2(360, 74)
        var bx := clampf(ped_pos.x - size.x / 2, 8, TFTD.W - size.x - 8)
        var by := ped_pos.y - 108.0
        bubble.position = Vector2(bx, by)

func hide_bubble() -> void:
        bubble.visible = false

# ================= کوله‌پشتی =================
func refresh_backpack() -> void:
        var eco: Economy = world.economy
        var keys := ["Q", "W", "E", "R", "Y", "U"]
        var touch: bool = world != null and world.hud != null and world.hud.touch_mode
        var has_any := false
        for s in eco.backpack:
                if s != null:
                        has_any = true
                        break
        # حالت خالی: فقط قرص کوچک (ضدشلوغی مرجع — #backpackBar.compact)
        bp_cap.visible = not has_any
        bp_slots_box.visible = has_any
        for i in range(Economy.BACKPACK_SLOTS):
                var b: Button = slots[i]
                var ic: TextureRect = b.get_node("icon")
                var vi: VecIcon = b.get_node("vec")
                var plus: Label = b.get_node("plus")
                var kbg: PanelContainer = b.get_node("keybg")
                var kb: Label = kbg.get_node("key")
                kb.text = keys[i]
                kbg.visible = not touch
                var ssb: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate()
                var s = eco.backpack[i]
                if s == null:
                        ic.texture = null
                        vi.kind = ""
                        plus.visible = true
                        ssb.border_color = Color(0.376, 0.502, 0.769, 0.7)
                        ssb.set_border_width_all(1)
                        b.tooltip_text = ""
                else:
                        var id := str(s.id)
                        var def: Dictionary = TFTD.RARE.get(id, TFTD.GEAR.get(id, {"name": id, "color": "#fff"}))
                        var path: String = str(TFTD.TILE_TEX.get(id, ""))
                        ic.texture = _tex(path) if path != "" else null
                        vi.kind = "" if ic.texture != null else id
                        plus.visible = false
                        ssb.border_color = UiKit.TILE_BORDER
                        ssb.set_border_width_all(1)
                        b.tooltip_text = str(def.get("name", id))
                b.add_theme_stylebox_override("normal", ssb)
                b.queue_redraw()

# ================= همگام‌سازی هر فریم =================
func _process(_delta: float) -> void:
        if world == null:
                return
        var m: String = world.mode
        # پنل فقط در جریان بازی — در منو/باخت/پیروزی مخفی (menu-mode مرجع)
        var gameplay := m == "playing" or m == "intermission" or m == "day"
        # کل لایهٔ فروشگاه در منو مخفی: پنل + کوله + حباب + دکمهٔ شب (menu-mode مرجع)
        root.visible = gameplay
        if not gameplay:
                ped_dialog.visible = false
        # دکمهٔ شب شناور پایین-راست: فقط روز، پنل جمع، بدون دیالوگ/گذار شب/پیام آموزشی
        var hint_open: bool = world.hud != null and world.hud.night_hint_overlay != null \
                and world.hud.night_hint_overlay.visible
        night_btn.visible = m == "day" and not world.going_night and not hint_open \
                and not (panel.visible and not collapsed) and not ped_dialog.visible
        # پیل بازگشایی دستفروش — فقط روز، وقتی دیالوگ بسته است
        var ped: Peddler = world.peddler
        ped_reopen.visible = (m == "day" and bool(world.economy.peddler.here)
                and ped.phase == "stay" and not ped_dialog.visible)

## بستن همهٔ رابط‌های شناور (شروع دوبارهٔ بازی)
func hide_overlays_close() -> void:
        panel.visible = false
        collapsed = true
        _apply_collapsed()
        ped_dialog.visible = false
        hide_bubble()

func refresh_all() -> void:
        refresh_backpack()
        if panel.visible and not collapsed:
                refresh()
        if ped_dialog.visible:
                _refresh_ped_rows()
