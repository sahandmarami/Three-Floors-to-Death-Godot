class_name Hud
extends CanvasLayer
## رابط کاربری هسته — بازطراحی کامل فاز ۲: چیدمان یکدست، اندازه‌های هماهنگ، RTL فارسی،
## بدون پوشاندن عناصر مهم صحنه. شامل: نوار بالا (توقف/مرحله/سکه)، جون برج، اعلان‌ها،
## پنل روز، منوی شروع (با ادامهٔ بازی)، توقف، باخت/پیروزی + دکمه‌های لمسی حرکت آرش.

signal start_pressed
signal continue_pressed
signal night_pressed
signal restart_pressed
signal move_changed(dir: int)
signal pause_pressed
signal fullscreen_pressed

var font_black: FontFile = null
var font_semi: FontFile = null
var font_med: FontFile = null
var font_bold: FontFile = null

var wave_label: Label
var coins_label: Label
var hp_fill: ColorRect
var hp_text: Label
var ann_big: Label
var ann_sub: Label
var day_panel: PanelContainer
var start_overlay: ColorRect
var pause_overlay: ColorRect
var over_overlay: ColorRect
var win_overlay: ColorRect
var over_stats: Label
var win_stats: Label
var btn_left: Button
var btn_right: Button
var continue_btn: Button
var version_label: Label

const HP_BAR_W := 240.0
const HP_BAR_H := 26.0

func _ready() -> void:
        font_black = load("res://assets/fonts/ttf/Vazirmatn-Black.ttf")
        font_semi = load("res://assets/fonts/ttf/Vazirmatn-SemiBold.ttf")
        font_med = load("res://assets/fonts/ttf/Vazirmatn-Medium.ttf")
        font_bold = load("res://assets/fonts/ttf/Vazirmatn-Bold.ttf")
        _build()

func _rtl(l: Label) -> Label:
        l.text_direction = Control.TEXT_DIRECTION_RTL
        return l

func _label(txt: String, size: int, col: Color, f: FontFile = null) -> Label:
        var l := Label.new()
        l.text = txt
        l.add_theme_font_override("font", f if f != null else font_med)
        l.add_theme_font_size_override("font_size", size)
        l.add_theme_color_override("font_color", col)
        l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
        l.add_theme_constant_override("outline_size", 6)
        l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
        var sb := StyleBoxFlat.new()
        sb.bg_color = bg
        sb.set_corner_radius_all(10)
        sb.content_margin_left = 16
        sb.content_margin_right = 16
        sb.content_margin_top = 8
        sb.content_margin_bottom = 8
        b.add_theme_stylebox_override("normal", sb)
        var sb2 := sb.duplicate()
        sb2.bg_color = bg.lightened(0.15)
        b.add_theme_stylebox_override("hover", sb2)
        var sb3 := sb.duplicate()
        sb3.bg_color = bg.darkened(0.15)
        b.add_theme_stylebox_override("pressed", sb3)
        return b

## کارت تیرهٔ استاندارد پنل‌ها — یکدستی ظاهری همهٔ صفحات
func _card_style(border_col: Color) -> StyleBoxFlat:
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(0.055, 0.08, 0.13, 0.96)
        sb.set_corner_radius_all(14)
        sb.border_color = border_col
        sb.set_border_width_all(2)
        sb.content_margin_left = 28
        sb.content_margin_right = 28
        sb.content_margin_top = 18
        sb.content_margin_bottom = 18
        return sb

func _chip(label: Label, bg := Color(0.04, 0.07, 0.12, 0.82)) -> PanelContainer:
        var p := PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = bg
        sb.set_corner_radius_all(9)
        sb.content_margin_left = 12
        sb.content_margin_right = 12
        sb.content_margin_top = 4
        sb.content_margin_bottom = 4
        p.add_theme_stylebox_override("panel", sb)
        p.mouse_filter = Control.MOUSE_FILTER_IGNORE
        p.add_child(label)
        return p

func _build() -> void:
        var root := Control.new()
        root.name = "Root"
        root.set_anchors_preset(Control.PRESET_FULL_RECT)
        root.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(root)

        # ---------- نوار بالا: توقف (چپ) / مرحله (وسط) / سکه (راست) ----------
        var pause_btn := _button("⏸ توقف", 13, Color(0.1, 0.15, 0.23, 0.88), Color(0.9, 0.93, 0.97))
        pause_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
        pause_btn.position = Vector2(12, 8)
        pause_btn.pressed.connect(func() -> void: pause_pressed.emit())
        root.add_child(pause_btn)

        wave_label = _rtl(_label("سه طبقه تا مرگ", 15, Color(0.96, 0.98, 1), font_semi))
        var wave_chip := _chip(wave_label)
        wave_chip.set_anchors_preset(Control.PRESET_CENTER_TOP)
        wave_chip.grow_horizontal = Control.GROW_DIRECTION_BOTH
        wave_chip.offset_top = 8
        root.add_child(wave_chip)

        coins_label = _rtl(_label("سکه ۰", 15, Color(0.961, 0.773, 0.259), font_bold))
        var coins_chip := _chip(coins_label, Color(0.09, 0.08, 0.03, 0.85))
        coins_chip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
        coins_chip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
        coins_chip.offset_right = -12
        coins_chip.offset_top = 8
        root.add_child(coins_chip)

        # ---------- اعلان — زیر نوار بالا، دور از پیکرها ----------
        ann_big = _rtl(_label("", 30, Color(1, 0.847, 0.451), font_black))
        ann_big.set_anchors_preset(Control.PRESET_TOP_WIDE)
        ann_big.offset_top = 58
        root.add_child(ann_big)
        ann_sub = _rtl(_label("", 15, Color(0.88, 0.92, 0.97), font_semi))
        ann_sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
        ann_sub.offset_top = 102
        root.add_child(ann_sub)

        # ---------- جون برج — پایین چپ ----------
        var hp_bg := PanelContainer.new()
        var hsb := StyleBoxFlat.new()
        hsb.bg_color = Color(0.05, 0.08, 0.12, 0.85)
        hsb.set_corner_radius_all(8)
        hsb.border_color = Color(0.3, 0.38, 0.5, 0.7)
        hsb.set_border_width_all(1)
        hsb.content_margin_left = 2
        hsb.content_margin_right = 2
        hsb.content_margin_top = 2
        hsb.content_margin_bottom = 2
        hp_bg.add_theme_stylebox_override("panel", hsb)
        hp_bg.position = Vector2(14, 526)
        hp_bg.size = Vector2(HP_BAR_W, HP_BAR_H)
        hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
        root.add_child(hp_bg)
        var hp_inner := Control.new()
        hp_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
        hp_bg.add_child(hp_inner)
        hp_fill = ColorRect.new()
        hp_fill.color = Color(0.435, 0.808, 0.384)
        hp_fill.position = Vector2(0, 0)
        hp_fill.size = Vector2(HP_BAR_W - 4, HP_BAR_H - 4)
        hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
        hp_inner.add_child(hp_fill)
        hp_text = _rtl(_label("برج ۱۰۰/۱۰۰", 13, Color(0.95, 0.97, 1), font_semi))
        hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        hp_text.size = Vector2(HP_BAR_W - 4, HP_BAR_H - 4)
        hp_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
        hp_inner.add_child(hp_text)

        # ---------- دکمه‌های لمسی حرکت آرش — پایین وسط ----------
        btn_left = _button("‹", 26, Color(0.1, 0.15, 0.23, 0.85), Color(0.95, 0.97, 1))
        btn_right = _button("›", 26, Color(0.1, 0.15, 0.23, 0.85), Color(0.95, 0.97, 1))
        btn_left.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
        btn_right.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
        btn_left.custom_minimum_size = Vector2(92, 52)
        btn_right.custom_minimum_size = Vector2(92, 52)
        btn_left.offset_left = -104
        btn_left.offset_right = -12
        btn_left.offset_bottom = -14
        btn_left.offset_top = -66
        btn_right.offset_left = 12
        btn_right.offset_right = 104
        btn_right.offset_bottom = -14
        btn_right.offset_top = -66
        for pair in [[btn_left, -1], [btn_right, 1]]:
                var b: Button = pair[0]
                var dir: int = pair[1]
                b.button_down.connect(func() -> void: move_changed.emit(dir))
                b.button_up.connect(func() -> void: move_changed.emit(0))
        root.add_child(btn_left)
        root.add_child(btn_right)

        # ---------- پنل روز — وسط ----------
        day_panel = PanelContainer.new()
        day_panel.add_theme_stylebox_override("panel", _card_style(Color(0.961, 0.773, 0.259, 0.6)))
        var dv := VBoxContainer.new()
        dv.name = "DV"
        dv.add_theme_constant_override("separation", 12)
        day_panel.add_child(dv)
        dv.add_child(_rtl(_label("روز شد — آمادهٔ شب بعدی باش", 19, Color(0.96, 0.98, 1), font_semi)))
        var day_hint := _rtl(_label("در روز می‌توانی از فروشگاه خرید کنی و برجک بسازی", 13, Color(0.72, 0.79, 0.9), font_med))
        dv.add_child(day_hint)
        var day_ped := _rtl(_label("", 13, Color(0.79, 0.64, 0.99), font_semi))
        day_ped.name = "PeddlerHint"
        dv.add_child(day_ped)
        var day_btn := _button("شب شود", 22, Color(0.85, 0.62, 0.1), Color(0.1, 0.08, 0.04))
        day_btn.pressed.connect(func() -> void: night_pressed.emit())
        var dc := CenterContainer.new()
        dc.add_child(day_btn)
        dv.add_child(dc)
        day_panel.set_anchors_preset(Control.PRESET_CENTER)
        day_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
        day_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
        day_panel.visible = false
        root.add_child(day_panel)

        # ---------- منوی شروع ----------
        start_overlay = ColorRect.new()
        start_overlay.color = Color(0.02, 0.04, 0.08, 0.94)
        start_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
        var sv := VBoxContainer.new()
        sv.set_anchors_preset(Control.PRESET_CENTER)
        sv.grow_horizontal = Control.GROW_DIRECTION_BOTH
        sv.grow_vertical = Control.GROW_DIRECTION_BOTH
        sv.alignment = BoxContainer.ALIGNMENT_CENTER
        sv.add_theme_constant_override("separation", 14)
        start_overlay.add_child(sv)
        sv.add_child(_rtl(_label("سه طبقه تا مرگ", 46, Color(0.96, 0.98, 1), font_black)))
        sv.add_child(_rtl(_label("دفاع از پناهگاه سه‌طبقه در شب‌های آجری", 16, Color(0.7, 0.78, 0.9), font_semi)))
        var start_btn := _button("شروع بازی", 24, Color(0.85, 0.62, 0.1), Color(0.1, 0.08, 0.04))
        start_btn.pressed.connect(func() -> void: start_pressed.emit())
        var sc := CenterContainer.new()
        sc.add_child(start_btn)
        sv.add_child(sc)
        continue_btn = _button("ادامهٔ بازی", 18, Color(0.25, 0.42, 0.3), Color(0.92, 0.97, 0.9))
        continue_btn.pressed.connect(func() -> void: continue_pressed.emit())
        var cc := CenterContainer.new()
        cc.add_child(continue_btn)
        sv.add_child(cc)
        sv.add_child(_rtl(_label("لمس/کلیک = هدف‌گیری و شلیک   •   دکمه‌های پایین = حرکت آرش   •   B = فروشگاه   •   P/توقف = مکث   •   F11 = تمام‌صفحه",
                13, Color(0.6, 0.68, 0.8), font_med)))
        version_label = _rtl(_label("نسخهٔ ۰٫۲٫۰ — فاز ۲", 12, Color(0.5, 0.56, 0.66), font_med))
        sv.add_child(version_label)
        root.add_child(start_overlay)

        # ---------- توقف ----------
        pause_overlay = ColorRect.new()
        pause_overlay.color = Color(0, 0, 0, 0.6)
        pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
        var pv := VBoxContainer.new()
        pv.set_anchors_preset(Control.PRESET_CENTER)
        pv.grow_horizontal = Control.GROW_DIRECTION_BOTH
        pv.grow_vertical = Control.GROW_DIRECTION_BOTH
        pv.alignment = BoxContainer.ALIGNMENT_CENTER
        pv.add_theme_constant_override("separation", 12)
        pause_overlay.add_child(pv)
        var pause_card := PanelContainer.new()
        pause_card.add_theme_stylebox_override("panel", _card_style(Color(0.4, 0.5, 0.65, 0.5)))
        pv.add_child(pause_card)
        var pv2 := VBoxContainer.new()
        pv2.add_theme_constant_override("separation", 12)
        pause_card.add_child(pv2)
        pv2.add_child(_rtl(_label("بازی متوقف شد", 32, Color(0.96, 0.98, 1), font_black)))
        var resume_btn := _button("ادامه", 20, Color(0.25, 0.42, 0.3), Color(0.92, 0.97, 0.9))
        resume_btn.pressed.connect(func() -> void: pause_pressed.emit())
        var pc := CenterContainer.new()
        pc.add_child(resume_btn)
        pv2.add_child(pc)
        pause_overlay.visible = false
        root.add_child(pause_overlay)

        # ---------- باخت ----------
        over_overlay = ColorRect.new()
        over_overlay.color = Color(0.1, 0.02, 0.02, 0.9)
        over_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
        var ov := VBoxContainer.new()
        ov.set_anchors_preset(Control.PRESET_CENTER)
        ov.grow_horizontal = Control.GROW_DIRECTION_BOTH
        ov.grow_vertical = Control.GROW_DIRECTION_BOTH
        ov.alignment = BoxContainer.ALIGNMENT_CENTER
        ov.add_theme_constant_override("separation", 12)
        over_overlay.add_child(ov)
        var over_card := PanelContainer.new()
        over_card.add_theme_stylebox_override("panel", _card_style(Color(1, 0.42, 0.35, 0.5)))
        ov.add_child(over_card)
        var ov2 := VBoxContainer.new()
        ov2.add_theme_constant_override("separation", 12)
        over_card.add_child(ov2)
        ov2.add_child(_rtl(_label("برج سقوط کرد...", 38, Color(1, 0.42, 0.35), font_black)))
        over_stats = _rtl(_label("", 16, Color(0.95, 0.9, 0.9), font_semi))
        ov2.add_child(over_stats)
        var again_btn := _button("شروع دوباره", 20, Color(0.55, 0.2, 0.16), Color(1, 0.95, 0.9))
        again_btn.pressed.connect(func() -> void: restart_pressed.emit())
        var oc := CenterContainer.new()
        oc.add_child(again_btn)
        ov2.add_child(oc)
        over_overlay.visible = false
        root.add_child(over_overlay)

        # ---------- پیروزی فصل ۱ ----------
        win_overlay = ColorRect.new()
        win_overlay.color = Color(0.03, 0.08, 0.05, 0.92)
        win_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
        var wv := VBoxContainer.new()
        wv.set_anchors_preset(Control.PRESET_CENTER)
        wv.grow_horizontal = Control.GROW_DIRECTION_BOTH
        wv.grow_vertical = Control.GROW_DIRECTION_BOTH
        wv.alignment = BoxContainer.ALIGNMENT_CENTER
        wv.add_theme_constant_override("separation", 12)
        win_overlay.add_child(wv)
        var win_card := PanelContainer.new()
        win_card.add_theme_stylebox_override("panel", _card_style(Color(0.5, 0.95, 0.6, 0.5)))
        wv.add_child(win_card)
        var wv2 := VBoxContainer.new()
        wv2.add_theme_constant_override("separation", 12)
        win_card.add_child(wv2)
        wv2.add_child(_rtl(_label("پناهگاه پابرجاست!", 34, Color(0.5, 0.95, 0.6), font_black)))
        wv2.add_child(_rtl(_label("هر ۶ شب فصل ۱ پاک‌سازی شد — پایان محدودهٔ فصل ۱", 15, Color(0.85, 0.93, 0.85), font_semi)))
        win_stats = _rtl(_label("", 16, Color(0.95, 0.98, 0.95), font_semi))
        wv2.add_child(win_stats)
        var next_btn := _button("شروع دوباره", 20, Color(0.25, 0.45, 0.3), Color(0.92, 0.99, 0.92))
        next_btn.pressed.connect(func() -> void: restart_pressed.emit())
        var wc := CenterContainer.new()
        wc.add_child(next_btn)
        wv2.add_child(wc)
        win_overlay.visible = false
        root.add_child(win_overlay)

# ---------- به‌روزرسانی (هم‌ارز updateHUD مرجع) ----------
func update_hud(ratio: float, hp: int, max_hp: int, coins: int, wave_txt: String) -> void:
        hp_fill.size.x = (HP_BAR_W - 4.0) * clampf(ratio, 0, 1)
        hp_fill.color = Color(0.435, 0.808, 0.384) if ratio > 0.5 else (Color(0.906, 0.71, 0.227) if ratio > 0.25 else Color(0.878, 0.294, 0.227))
        hp_text.text = "برج %s/%s" % [Gfx.fa_num(hp), Gfx.fa_num(max_hp)]
        coins_label.text = "سکه " + Gfx.fa_num(coins)
        wave_label.text = wave_txt

func coin_target() -> Vector2:
        return coins_label.get_global_rect().get_center()

func announce(big: String, sub: String) -> void:
        ann_big.text = big
        ann_sub.text = sub
        ann_big.visible = big != ""
        ann_sub.visible = sub != ""

func hide_announce() -> void:
        ann_big.text = ""
        ann_sub.text = ""

func show_day_panel(peddler_here: bool, ped_name: String) -> void:
        day_panel.visible = true
        var hint: Label = day_panel.get_node("DV/PeddlerHint")
        hint.text = ("فروشندهٔ دوره‌گرد (%s) پای برج است — با او گفتگو کن!" % ped_name) if peddler_here else ""

func hide_day_panel() -> void:
        day_panel.visible = false

func show_menu(has_save: bool) -> void:
        start_overlay.visible = true
        continue_btn.visible = has_save
        hide_day_panel()
        hide_announce()

func hide_menu() -> void:
        start_overlay.visible = false

func show_pause(v: bool) -> void:
        pause_overlay.visible = v

func show_gameover(kills: int, max_combo: int, wave: int) -> void:
        over_overlay.visible = true
        over_stats.text = "تا مرحلهٔ %s دوام آوردی   •   کشتار: %s   •   بهترین کمبو: ×%s" % [
                Gfx.fa_num(wave), Gfx.fa_num(kills), Gfx.fa_num(max_combo)]
        hide_day_panel()

func show_victory(kills: int, earned: int, max_combo: int, tur_kills: int, hp_left: int) -> void:
        win_overlay.visible = true
        win_stats.text = "کشتار: %s   •   سکهٔ کل: %s   •   بهترین کمبو: ×%s   •   کشتار برجک: %s   •   جون مانده: %s" % [
                Gfx.fa_num(kills), Gfx.fa_num(earned), Gfx.fa_num(max_combo), Gfx.fa_num(tur_kills), Gfx.fa_num(hp_left)]
        hide_day_panel()

func hide_overlays() -> void:
        over_overlay.visible = false
        win_overlay.visible = false
        pause_overlay.visible = false
        start_overlay.visible = false
