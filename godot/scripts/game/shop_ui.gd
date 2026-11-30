class_name ShopUi
extends CanvasLayer
## فروشگاه فاز ۲ — پنل واحد با ۵ تب (دستفروش/ارتقاء/سلاح‌ها/برجک‌ها/بقا) + حبابِ گفتگوی فروشنده
## + کوله‌پشتی ۶ جایی + چیپ‌های سلاح. بازسازی رابط مرجع (BUILD_DEFS خط ۲۰۰۳۵، peddlerPanel خط ۱۲۸۵۳،
## کوله‌پشتی خط ۱۱۵۰۱) با چیدمان تمیز و RTL — بدون تصویر جدید؛ کاشی‌های واقعی بازی + آیکون برداری داخل Godot.

signal buy_requested(kind: String)
signal placement_requested(kind: String)
signal peddler_buy_requested(idx: int)
signal bubble_advanced
signal weapon_selected(id: String)
signal use_slot_requested(slot: int)
signal closed
signal opened

var world: Node = null
var font_black: FontFile
var font_semi: FontFile
var font_med: FontFile
var font_bold: FontFile

var root: Control
var panel: PanelContainer
var title_label: Label
var ped_name_label: Label
var status_label: Label
var tabs_box: HBoxContainer
var grid: GridContainer
var scroll: ScrollContainer
var tiles := {}                 # kind → Button (تب‌های فروشگاه)
var stock_tiles: Array = []     # کالاهای دستفروش ({btn, price_label, name_label})
var tab := "up"

# حباب گفتگوی فروشنده
var bubble: PanelContainer
var bubble_label: Label

# کوله‌پشتی
var bp_box: HBoxContainer
var slots: Array = []

# چیپ‌های سلاح
var wpn_chips := {}             # id → Button
var shop_toggle: Button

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
        _build_weapon_chips()

func _rtl(l: Label) -> Label:
        l.text_direction = Control.TEXT_DIRECTION_RTL
        return l

# ================= ساخت =================
func _build_root() -> void:
        root = Control.new()
        root.name = "ShopRoot"
        root.set_anchors_preset(Control.PRESET_FULL_RECT)
        root.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(root)

func _build_panel() -> void:
        panel = PanelContainer.new()
        panel.name = "ShopPanel"
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(0.055, 0.08, 0.13, 0.97)
        sb.set_corner_radius_all(14)
        sb.border_color = Color(0.961, 0.773, 0.259, 0.55)
        sb.set_border_width_all(2)
        sb.content_margin_left = 12
        sb.content_margin_right = 12
        sb.content_margin_top = 10
        sb.content_margin_bottom = 10
        panel.add_theme_stylebox_override("panel", sb)
        panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
        panel.offset_right = -12
        panel.offset_bottom = -12
        panel.offset_left = -332
        panel.offset_top = -468
        panel.visible = false
        root.add_child(panel)

        var v := VBoxContainer.new()
        v.add_theme_constant_override("separation", 8)
        panel.add_child(v)

        # سرستون
        var head := HBoxContainer.new()
        head.add_theme_constant_override("separation", 8)
        v.add_child(head)
        title_label = _rtl(_label("فروشگاه", 20, Color(0.96, 0.98, 1), font_black))
        head.add_child(title_label)
        var sp := Control.new()
        sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        head.add_child(sp)
        ped_name_label = _rtl(_label("", 13, Color(0.79, 0.84, 0.93), font_semi))
        head.add_child(ped_name_label)
        var close_btn := _button("بستن", 13, Color(0.3, 0.14, 0.12), Color(1, 0.93, 0.9))
        close_btn.pressed.connect(func() -> void: _on_close())
        head.add_child(close_btn)

        # تب‌ها
        tabs_box = HBoxContainer.new()
        tabs_box.add_theme_constant_override("separation", 6)
        v.add_child(tabs_box)
        for t in TFTD.BP_TABS:
                var b := _button(str(t.label), 13, Color(0.11, 0.16, 0.25), Color(0.88, 0.92, 0.97))
                b.name = "tab_" + str(t.id)
                b.pressed.connect(_on_tab.bind(str(t.id)))
                b.custom_minimum_size = Vector2(0, 30)
                b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
                tabs_box.add_child(b)

        # شبکهٔ کالاها
        scroll = ScrollContainer.new()
        scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
        scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
        v.add_child(scroll)
        grid = GridContainer.new()
        grid.columns = 3
        grid.add_theme_constant_override("h_separation", 6)
        grid.add_theme_constant_override("v_separation", 6)
        grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        scroll.add_child(grid)

        # خط وضعیت
        status_label = _rtl(_label("", 12, Color(0.85, 0.9, 0.97), font_med))
        status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        status_label.custom_minimum_size = Vector2(0, 44)
        v.add_child(status_label)

func _build_bubble() -> void:
        bubble = PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(0.06, 0.05, 0.11, 0.96)
        sb.set_corner_radius_all(12)
        sb.border_color = Color(0.79, 0.64, 0.99, 0.6)
        sb.set_border_width_all(2)
        sb.content_margin_left = 14
        sb.content_margin_right = 14
        sb.content_margin_top = 8
        sb.content_margin_bottom = 8
        bubble.add_theme_stylebox_override("panel", sb)
        bubble.visible = false
        bubble.mouse_filter = Control.MOUSE_FILTER_STOP
        root.add_child(bubble)
        var v := VBoxContainer.new()
        v.add_theme_constant_override("separation", 4)
        bubble.add_child(v)
        var hint := _rtl(_label("فروشندهٔ دوره‌گرد — برای ادامه لمس کن", 11, Color(0.66, 0.6, 0.82), font_med))
        v.add_child(hint)
        bubble_label = _rtl(_label("", 15, Color(0.95, 0.92, 1), font_semi))
        bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        bubble_label.custom_minimum_size = Vector2(330, 0)
        v.add_child(bubble_label)
        bubble.gui_input.connect(func(ev: InputEvent) -> void:
                if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) \
                        or (ev is InputEventScreenTouch and ev.pressed):
                        bubble_advanced.emit()
                        bubble.accept_event())

func _build_backpack() -> void:
        bp_box = HBoxContainer.new()
        bp_box.add_theme_constant_override("separation", 5)
        # بوم منطقی ثابت ۹۶۰×۵۶۰ است — لنگر بالا-چپ + موقعیت مطلق (محاسبهٔ anchor پایین نسبت به parent صفر خطا می‌دهد)
        bp_box.position = Vector2(14, 414)
        bp_box.mouse_filter = Control.MOUSE_FILTER_PASS
        root.add_child(bp_box)
        var head := _rtl(_label("کوله (Q تا U)", 11, Color(0.75, 0.81, 0.9), font_med))
        bp_box.add_child(head)
        for i in range(Economy.BACKPACK_SLOTS):
                var b := _button("", 12, Color(0.08, 0.12, 0.19, 0.9), Color(0.9, 0.93, 0.97))
                b.custom_minimum_size = Vector2(46, 46)
                b.name = "slot_%d" % i
                b.pressed.connect(func() -> void: use_slot_requested.emit(i))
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
                var kb := _rtl(_label("", 10, Color(0.6, 0.68, 0.8), font_med))
                kb.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
                kb.offset_left = 3
                kb.offset_right = -3
                kb.offset_top = -19
                kb.offset_bottom = -2
                kb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
                kb.mouse_filter = Control.MOUSE_FILTER_IGNORE
                kb.name = "key"
                b.add_child(kb)
                bp_box.add_child(b)
                slots.append(b)

func _build_weapon_chips() -> void:
        var box := HBoxContainer.new()
        box.name = "WpnChips"
        box.add_theme_constant_override("separation", 5)
        box.position = Vector2(TFTD.W - 268, 424)
        box.mouse_filter = Control.MOUSE_FILTER_PASS
        root.add_child(box)
        for wid in ["pistol", "shotgun", "mg"]:
                var w: Dictionary = TFTD.WEAPONS[wid]
                var b := _button(str(w.name), 13, Color(0.1, 0.15, 0.23, 0.92), Color(0.9, 0.93, 0.97))
                b.custom_minimum_size = Vector2(78, 34)
                b.name = "chip_" + wid
                b.pressed.connect(func() -> void: weapon_selected.emit(wid))
                var kb := _rtl(_label(str(w.key), 10, Color(0.55, 0.62, 0.74), font_med))
                kb.set_anchors_preset(Control.PRESET_TOP_RIGHT)
                kb.offset_left = -16
                kb.offset_right = -4
                kb.offset_top = 1
                kb.offset_bottom = -2
                kb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
                kb.mouse_filter = Control.MOUSE_FILTER_IGNORE
                kb.name = "key"
                b.add_child(kb)
                box.add_child(b)
                wpn_chips[wid] = b
        shop_toggle = _button("فروشگاه  (B)", 13, Color(0.75, 0.55, 0.1, 0.95), Color(0.08, 0.06, 0.02))
        shop_toggle.name = "ShopToggle"
        shop_toggle.position = Vector2(TFTD.W - 268, 386)
        shop_toggle.pressed.connect(func() -> void:
                if panel.visible:
                        _on_close()
                else:
                        open_panel(""))
        root.add_child(shop_toggle)

# ================= سازنده‌های مشترک =================
func _label(txt: String, size: int, col: Color, f: FontFile = null) -> Label:
        var l := Label.new()
        l.text = txt
        l.add_theme_font_override("font", f if f != null else font_med)
        l.add_theme_font_size_override("font_size", size)
        l.add_theme_color_override("font_color", col)
        l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
        l.add_theme_constant_override("outline_size", 4)
        return l

func _button(txt: String, size: int, bg: Color, fg: Color) -> Button:
        var b := Button.new()
        b.text = txt
        b.text_direction = Control.TEXT_DIRECTION_RTL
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

# آیکون برداری داخل Godot برای کالاهای بدون کاشی تصویری (بدون ساخت تصویر جدید)
class VecIcon extends Control:
        var kind := ""
        func _draw() -> void:
                if kind == "":
                        return
                # مرکز مستطیل خود کنترل — تا در هر جایگاهی وسط‌چین باشد
                draw_set_transform(Vector2(size.x / 2.0, size.y / 2.0))
                var c := self
                if kind == "battery":
                        c.draw_rect(Rect2(-11, -6, 20, 12), Color("#3a4150"))
                        c.draw_rect(Rect2(9, -3, 4, 6), Color("#7be389"))
                        c.draw_rect(Rect2(-8, -3.5, 12, 7), Color("#7be389"))
                elif kind == "canned":
                        # قوطی کنسرو — ترسیم برداری Godot (بدون تصویر جدید)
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

# کاشی فروشگاه
func _make_tile(kind: String, tex_path: String, vec_kind: String) -> Button:
        var b := Button.new()
        b.name = "tile_" + kind
        b.custom_minimum_size = Vector2(96, 104)
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(0.1, 0.14, 0.22)
        sb.set_corner_radius_all(10)
        sb.border_color = Color(0.25, 0.32, 0.45)
        sb.set_border_width_all(1)
        b.add_theme_stylebox_override("normal", sb)
        var sbh := sb.duplicate()
        sbh.bg_color = Color(0.14, 0.19, 0.3)
        b.add_theme_stylebox_override("hover", sbh)
        b.add_theme_stylebox_override("pressed", sbh)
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
        var nm := _rtl(_label("", 11, Color(0.92, 0.95, 1), font_semi))
        nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        nm.autowrap_mode = TextServer.AUTOWRAP_OFF
        nm.custom_minimum_size = Vector2(0, 22)
        nm.clip_text = true
        v.add_child(nm)
        var pr := _rtl(_label("", 12, Color(0.961, 0.773, 0.259), font_bold))
        pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        pr.custom_minimum_size = Vector2(0, 18)
        v.add_child(pr)
        b.set_meta("name_label", nm)
        b.set_meta("price_label", pr)
        return b

# ================= منطق تب‌ها =================
func _on_tab(id: String) -> void:
        if id == "ped" and not bool(world.economy.peddler.here):
                return
        tab = id
        refresh()

func open_panel(for_tab: String) -> void:
        if for_tab != "":
                tab = for_tab
        elif not bool(world.economy.peddler.here) and tab == "ped":
                tab = "up"
        panel.visible = true
        refresh()
        opened.emit()

func _on_close() -> void:
        panel.visible = false
        closed.emit()

func panel_open() -> bool:
        return panel.visible

func show_status(txt: String) -> void:
        status_label.text = txt

## بازسازی کامل کاشی‌های تب فعلی (هم‌ارز refreshBuildPanel مرجع)
func refresh() -> void:
        # تب دستفروش فقط وقتی فروشنده اینجاست
        tabs_box.get_node("tab_ped").visible = bool(world.economy.peddler.here)
        for t in TFTD.BP_TABS:
                var b: Button = tabs_box.get_node("tab_" + str(t.id))
                var on := tab == str(t.id)
                b.modulate = Color(1, 1, 1) if on else Color(0.72, 0.76, 0.82)
                var sb: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate()
                sb.bg_color = Color(0.24, 0.3, 0.16) if on else Color(0.11, 0.16, 0.25)
                if tab == "ped" and str(t.id) == "ped":
                        sb.bg_color = Color(0.26, 0.2, 0.38) if on else Color(0.11, 0.16, 0.25)
                b.add_theme_stylebox_override("normal", sb)
        if tab == "ped":
                title_label.text = "کالای کمیاب"
                ped_name_label.text = "فروشندهٔ دوره‌گرد — " + world.peddler.look_name()
        else:
                title_label.text = "فروشگاه"
                ped_name_label.text = ""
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
                pr.text = ("خریداری شد" if it.get("bought", false) else Gfx.fa_num(int(def.price)) + " سکه")
                pr.add_theme_color_override("font_color", Color("#7be389") if it.get("bought", false) else Color(0.961, 0.773, 0.259))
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
                        pr.text = "خریداری شد ✓" if bought else Gfx.fa_num(int(def.price)) + " سکه"
                        pr.add_theme_color_override("font_color", Color("#7be389") if bought else Color(0.961, 0.773, 0.259))
                        show_status(str(def.desc) if not bought else "این کالا خریداری شد — کالای بعدی را ببین")
                return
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
                b.mouse_entered.connect(func() -> void: show_status(st.tip))
        # خط وضعیت: آخرین کاشیِ اشاره‌شده یا توضیح عمومی
        if status_label.text == "" or status_label.text.begins_with("کالای"):
                show_status("برای خرید یک کاشی را بزن — توضیح هر کالا هنگام اشاره نمایش داده می‌شود")

func _tile_status(kind: String) -> Dictionary:
        var eco: Economy = world.economy
        var out := {"price_txt": "", "tip": "", "color": Color(0.961, 0.773, 0.259)}
        if kind == "flashlight":
                if eco.torch.owned:
                        out.price_txt = "خریده شد ✓"
                        out.color = Color("#7be389")
                        out.tip = "خریده شد — باتری: " + Gfx.fa_num(int(round(float(eco.torch.battery)))) + "٪ (کلید L در فازهای بعد)"
                else:
                        out.price_txt = Gfx.fa_num(int(TFTD.GEAR.flashlight.price)) + " سکه"
                        out.tip = "برای مه و قطع برق لازمش داری"
                return out
        if kind == "battery" or kind == "canned" or kind == "medkit":
                var g: Dictionary = TFTD.GEAR[kind]
                out.price_txt = Gfx.fa_num(int(g.price)) + " سکه"
                out.tip = "داخل کوله: " + Gfx.fa_num(eco.count_item(kind)) + " — " + str(g.desc)
                return out
        if TFTD.WEAPONS.has(kind):
                if kind == eco.current_weapon:
                        out.price_txt = "در دستت ✓"
                        out.color = Color("#8fd6ff")
                        out.tip = "همین الان در دستته"
                elif bool(eco.weapon_owned[kind]):
                        out.price_txt = "مالِ خودت ✓"
                        out.color = Color("#7be389")
                        out.tip = "مالِ خودته — یک ضربه بزن تا در دستت بیاد"
                else:
                        out.price_txt = Gfx.fa_num(int(TFTD.WEAPONS[kind].price)) + " سکه"
                        out.tip = str(TFTD.WEAPONS[kind].name) + " — بعد از خرید برای همیشه مالِ خودت"
                return out
        if kind == "repair":
                var hp := int(ceil(float(world.tower_hp)))
                var mx := int(world.tower_max)
                if hp >= mx - 1:
                        out.price_txt = "برج سالم ✓"
                        out.color = Color("#7be389")
                        out.tip = "برج سالم است"
                else:
                        out.price_txt = Gfx.fa_num(int(TFTD.UPGRADES.repair.price)) + " سکه"
                        out.tip = "جون برج: " + Gfx.fa_num(hp) + "/" + Gfx.fa_num(mx) + " — ترمیم ۵۰٪"
                return out
        if TFTD.TURRETS.has(kind):
                var td: Dictionary = TFTD.TURRETS[kind]
                if bool(td.get("rare", false)) and not bool(eco.bps[kind]):
                        out.price_txt = "🔒 نقشه لازم"
                        out.color = Color(0.8, 0.82, 0.9)
                        out.tip = "نقشهٔ ساختش فقط از «دستفروش مرموز» می‌آید"
                        return out
                var cnt := 0
                for t in world.turrets:
                        if t.type == kind:
                                cnt += 1
                out.price_txt = Gfx.fa_num(int(td.price)) + " سکه"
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
                out.price_txt = "حداکثر ✓"
                out.color = Color("#7be389")
                out.tip = str(bd.get("name", kind)) + " — حداکثر سطح"
        else:
                out.price_txt = Gfx.fa_num(eco.price_of(kind)) + " سکه"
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
                b.modulate = Color(1, 0.45, 0.4)
                var tw := create_tween()
                tw.tween_property(b, "modulate", Color(1, 1, 1), 0.5)

func deny_stock(idx: int) -> void:
        if idx < 0 or idx >= stock_tiles.size():
                return
        var b: Button = stock_tiles[idx].btn
        b.modulate = Color(1, 0.45, 0.4)
        var tw := create_tween()
        tw.tween_property(b, "modulate", Color(1, 1, 1), 0.5)

## لرزش پنل هنگام کلک فروشنده
func scam_shake() -> void:
        var tw := create_tween()
        for i in range(6):
                var off := 8.0 if i % 2 == 0 else -8.0
                tw.tween_property(panel, "offset_left", panel.offset_left + off, 0.04)
                tw.parallel().tween_property(panel, "offset_right", panel.offset_right + off, 0.04)
        tw.tween_property(panel, "offset_left", panel.offset_left, 0.04)
        tw.parallel().tween_property(panel, "offset_right", panel.offset_right, 0.04)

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
        for i in range(Economy.BACKPACK_SLOTS):
                var b: Button = slots[i]
                var ic: TextureRect = b.get_node("icon")
                var vi: VecIcon = b.get_node("vec")
                var kb: Label = b.get_node("key")
                kb.text = keys[i]
                var s = eco.backpack[i]
                if s == null:
                        ic.texture = null
                        vi.kind = ""
                        b.text = ""
                        b.tooltip_text = ""
                else:
                        var id := str(s.id)
                        var def: Dictionary = TFTD.RARE.get(id, TFTD.GEAR.get(id, {"name": id, "color": "#fff"}))
                        var path: String = str(TFTD.TILE_TEX.get(id, ""))
                        ic.texture = _tex(path) if path != "" else null
                        vi.kind = "" if ic.texture != null else id
                        b.text = "؟" if ic.texture == null and id != "canned" and id != "battery" else ""
                        b.tooltip_text = str(def.get("name", id))
                b.queue_redraw()
        _refresh_chip_states()

func _refresh_chip_states() -> void:
        var eco: Economy = world.economy
        for wid in wpn_chips:
                var b: Button = wpn_chips[wid]
                var owned: bool = bool(eco.weapon_owned[wid])
                b.disabled = not owned
                b.modulate = Color(1, 1, 1) if wid == eco.current_weapon else Color(0.75, 0.78, 0.84)
                b.tooltip_text = "در دست" if wid == eco.current_weapon else ("تعویض سلاح" if owned else "قفل — از فروشگاه بخر")

func refresh_all() -> void:
        refresh_backpack()
        if panel.visible:
                refresh()

## بستن همهٔ رابط‌های شناور (شروع دوبارهٔ بازی)
func hide_overlays_close() -> void:
        panel.visible = false
        hide_bubble()
