class_name BackpackUi
extends CanvasLayer
## پنجرهٔ کوله‌پشتی — بخش ۴ درخواست v0.2.۲:
##  · دکمهٔ آیکونی کوله‌پشتی در نوار بالایی بازی (hud) این پنجره را باز می‌کند
##  · پنجرهٔ کوچک و مرتب: کالاها + تعدادشان + دکمهٔ «استفاده»
##  · دسته‌بندی مثل مرجع: «وسایل بقا» (در کوله) + «توانایی‌های فعال» (دائمی)
##  · بستن با ✕ مشخص و با دکمهٔ برگشت موبایل (ui_cancel)
##  · قرص دائمی «کوله خالی» از پایین صفحه حذف شده (فقط در این پنجره حالت خالی)

signal use_item_requested(id: String)
signal closed

var world: Node = null
var font_black: FontFile
var font_semi: FontFile
var font_med: FontFile
var font_bold: FontFile

var root: Control
var panel: PanelContainer
var items_box: VBoxContainer
var empty_label: Label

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
        root.name = "BackpackRoot"
        root.set_anchors_preset(Control.PRESET_FULL_RECT)
        add_child(root)
        var dim := ColorRect.new()
        dim.color = Color(0.016, 0.027, 0.063, 0.55)
        dim.set_anchors_preset(Control.PRESET_FULL_RECT)
        dim.mouse_filter = Control.MOUSE_FILTER_STOP
        root.add_child(dim)

        panel = PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = UiKit.CARD_A.lerp(UiKit.CARD_B, 0.42)
        sb.set_corner_radius_all(22)
        sb.border_color = UiKit.CARD_BORDER
        sb.set_border_width_all(1)
        sb.content_margin_left = 14
        sb.content_margin_right = 14
        sb.content_margin_top = 12
        sb.content_margin_bottom = 12
        sb.shadow_color = Color(0, 0, 0, 0.6)
        sb.shadow_size = 16
        panel.add_theme_stylebox_override("panel", sb)
        panel.custom_minimum_size = Vector2(470, 0)
        var cc := CenterContainer.new()
        cc.set_anchors_preset(Control.PRESET_FULL_RECT)
        cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
        root.add_child(cc)
        cc.add_child(panel)

        var v := VBoxContainer.new()
        v.add_theme_constant_override("separation", 8)
        panel.add_child(v)

        # سربرگ: آیکون کوله + عنوان + ✕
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
        icc.add_child(UiKit.new_backpack(24, UiKit.GOLD))
        ic.add_child(icc)
        head.add_child(ic)
        var title := _rtl(_label("کوله‌پشتی", 19, UiKit.GOLD, font_black))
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

        empty_label = _rtl(_label("کوله‌ات خالی است — از فروشگاه خرید کن", 13, UiKit.TXT_DIM, font_med))
        empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        empty_label.custom_minimum_size.y = 60
        v.add_child(empty_label)

        items_box = VBoxContainer.new()
        items_box.add_theme_constant_override("separation", 6)
        v.add_child(items_box)

func open_panel() -> void:
        visible = true
        refresh()

func close_panel() -> void:
        visible = false
        closed.emit()

func panel_open() -> bool:
        return visible

## بازسازی فهرست — دستهٔ «وسایل بقا» (تعداد در کوله) + «توانایی‌های دائمی»
func refresh() -> void:
        if world == null:
                return
        var eco: Economy = world.economy
        for c in items_box.get_children():
                items_box.remove_child(c)
                c.queue_free()
        var counts := {}
        for s in eco.backpack:
                if s != null:
                    var id := str(s.id)
                    counts[id] = int(counts.get(id, 0)) + 1
        # وسایل بقا = آیتم‌های کوله (به ترتیب مرجع GEAR + RARE یک‌بارمصرف)
        var order := ["battery", "canned", "medkit", "airstrike", "freezeBomb", "adrenaline"]
        var any := false
        for id in order:
                if counts.has(id):
                        var def: Dictionary = TFTD.RARE.get(id, TFTD.GEAR.get(id, {"name": id, "desc": ""}))
                        items_box.add_child(_item_row(id, str(def.get("name", id)), str(def.get("desc", "")),
                                int(counts[id]), Color(str(def.get("color", "#ffd873")))))
                        any = true
        # توانایی‌های دائمی (فقط نمایش وضعیت — مصرف نمی‌شوند)
        var perms: Array = []
        if bool(eco.buffs.vest):
                perms.append(["vest", str(TFTD.RARE.vest.name)])
        if bool(eco.buffs.goldAmmo):
                perms.append(["goldAmmo", str(TFTD.RARE.goldAmmo.name)])
        if bool(eco.buffs.helmet):
                perms.append(["helmet", str(TFTD.RARE.helmet.name)])
        if bool(eco.torch.owned):
                perms.append(["flashlight", "چراغ‌قوه — باتری " + Gfx.fa_num(int(round(float(eco.torch.battery)))) + "٪"])
        if not perms.is_empty():
            var hdr := _rtl(_label("توانایی‌های دائمی", 12, UiKit.TXT_FAINT, font_bold))
            hdr.custom_minimum_size.y = 18
            items_box.add_child(hdr)
            for p in perms:
                    var def: Dictionary = TFTD.RARE.get(str(p[0]), TFTD.GEAR.get(str(p[0]), {"color": "#8fd6ff"}))
                    items_box.add_child(_perm_row(str(p[1]), Color(str(def.get("color", "#8fd6ff")))))
                    any = true
        empty_label.visible = not any
        items_box.visible = any

func _item_row(id: String, name_: String, desc: String, count: int, col: Color) -> PanelContainer:
        var p := PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(1, 1, 1, 0.05)
        sb.border_color = Color("#33518f")
        sb.set_border_width_all(1)
        sb.set_corner_radius_all(14)
        sb.content_margin_left = 12
        sb.content_margin_right = 12
        sb.content_margin_top = 7
        sb.content_margin_bottom = 7
        p.add_theme_stylebox_override("panel", sb)
        var h := HBoxContainer.new()
        h.layout_direction = Control.LAYOUT_DIRECTION_RTL
        h.add_theme_constant_override("separation", 10)
        # آیکون کالا
        var holder := Control.new()
        holder.custom_minimum_size = Vector2(40, 40)
        holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var tex_path := str(TFTD.TILE_TEX.get(id, ""))
        if tex_path != "":
                var ic := TextureRect.new()
                ic.texture = load(tex_path)
                ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
                ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
                ic.set_anchors_preset(Control.PRESET_FULL_RECT)
                ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
                holder.add_child(ic)
        else:
                var vi := ShopUi.VecIcon.new()
                vi.kind = id
                vi.set_anchors_preset(Control.PRESET_FULL_RECT)
                vi.mouse_filter = Control.MOUSE_FILTER_IGNORE
                holder.add_child(vi)
        h.add_child(holder)
        var info := VBoxContainer.new()
        info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        info.add_theme_constant_override("separation", 1)
        info.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var nm := _rtl(_label(name_ + "  ×" + Gfx.fa_num(count), 13.5, col, font_bold))
        nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        info.add_child(nm)
        if desc != "":
                var ds := _rtl(_label(desc, 10.5, UiKit.TXT_DIM, font_med))
                ds.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
                ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
                info.add_child(ds)
        h.add_child(info)
        var use_b := UiKit.gold_button("استفاده", 12, 10, 36)
        use_b.custom_minimum_size.x = 84
        use_b.pressed.connect(func() -> void:
                use_item_requested.emit(id)
                refresh())
        h.add_child(use_b)
        p.add_child(h)
        return p

func _perm_row(name_: String, col: Color) -> PanelContainer:
        var p := PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(0.28, 0.16, 0.02, 0.12)
        sb.border_color = Color(1.0, 0.784, 0.353, 0.4)
        sb.set_border_width_all(1)
        sb.set_corner_radius_all(12)
        sb.content_margin_left = 12
        sb.content_margin_right = 12
        sb.content_margin_top = 5
        sb.content_margin_bottom = 5
        p.add_theme_stylebox_override("panel", sb)
        var h := HBoxContainer.new()
        h.layout_direction = Control.LAYOUT_DIRECTION_RTL
        h.add_theme_constant_override("separation", 8)
        h.add_child(UiKit.new_check(14, UiKit.GREEN_OK))
        var nm := _rtl(_label(name_ + " — فعال", 12.5, col, font_semi))
        nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        h.add_child(nm)
        p.add_child(h)
        return p
