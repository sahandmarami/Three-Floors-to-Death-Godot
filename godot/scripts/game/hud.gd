class_name Hud
extends CanvasLayer
## رابط کاربری اولیه — هم‌ارز HUD مرجع: برچسب مرحله، سکه، جون برج، اعلان،
## پنل روز («شب شود»)، منوی شروع، توقف، باخت/پیروزی + دکمه‌های لمسی حرکت آرش.
## همهٔ متن‌ها فارسی با فونت وزیرمتن (ارقام فارسی).

signal start_pressed
signal night_pressed
signal restart_pressed
signal move_changed(dir: int)
signal pause_pressed

var font_black: FontFile = null
var font_semi: FontFile = null
var font_med: FontFile = null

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

func _ready() -> void:
	font_black = load("res://assets/fonts/ttf/Vazirmatn-Black.ttf")
	font_semi = load("res://assets/fonts/ttf/Vazirmatn-SemiBold.ttf")
	font_med = load("res://assets/fonts/ttf/Vazirmatn-Medium.ttf")
	_build()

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
	b.add_theme_font_override("font", font_semi)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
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

func _build() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# برچسب مرحله — بالا وسط
	wave_label = _label("سه طبقه تا مرگ", 20, Color(0.96, 0.98, 1))
	wave_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	wave_label.offset_top = 8
	root.add_child(wave_label)

	# سکه — بالا راست
	coins_label = _label("سکه ۰", 18, Color(0.961, 0.773, 0.259), font_semi)
	coins_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	coins_label.offset_right = -14
	coins_label.offset_top = 10
	coins_label.offset_left = -160
	root.add_child(coins_label)

	# دکمهٔ توقف — بالا چپ
	var pause_btn := _button("توقف", 14, Color(0.13, 0.17, 0.26, 0.9), Color(0.9, 0.93, 0.97))
	pause_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	pause_btn.position = Vector2(12, 8)
	pause_btn.pressed.connect(func() -> void: pause_pressed.emit())
	root.add_child(pause_btn)

	# جون برج — پایین چپ
	var hp_bg := ColorRect.new()
	hp_bg.color = Color(0.05, 0.08, 0.12, 0.8)
	hp_bg.position = Vector2(14, 522)
	hp_bg.size = Vector2(212, 24)
	root.add_child(hp_bg)
	hp_fill = ColorRect.new()
	hp_fill.color = Color(0.435, 0.808, 0.384)
	hp_fill.position = Vector2(2, 2)
	hp_fill.size = Vector2(208, 20)
	hp_bg.add_child(hp_fill)
	hp_text = _label("برج ۱۰۰/۱۰۰", 13, Color(0.95, 0.97, 1), font_semi)
	hp_text.position = Vector2(0, 0)
	hp_text.size = Vector2(212, 24)
	hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_bg.add_child(hp_text)

	# دکمه‌های لمسی حرکت آرش — پایین وسط
	btn_left = _button("‹", 26, Color(0.13, 0.17, 0.26, 0.9), Color(0.95, 0.97, 1))
	btn_right = _button("›", 26, Color(0.13, 0.17, 0.26, 0.9), Color(0.95, 0.97, 1))
	btn_left.position = Vector2(388, 496)
	btn_right.position = Vector2(486, 496)
	btn_left.size = Vector2(88, 52)
	btn_right.size = Vector2(88, 52)
	for pair in [[btn_left, -1], [btn_right, 1]]:
		var b: Button = pair[0]
		var dir: int = pair[1]
		b.button_down.connect(func() -> void: move_changed.emit(dir))
		b.button_up.connect(func() -> void: move_changed.emit(0))
	root.add_child(btn_left)
	root.add_child(btn_right)

	# اعلان — وسط بالا
	ann_big = _label("", 30, Color(1, 0.847, 0.451), font_black)
	ann_big.set_anchors_preset(Control.PRESET_TOP_WIDE)
	ann_big.offset_top = 92
	root.add_child(ann_big)
	ann_sub = _label("", 15, Color(0.88, 0.92, 0.97))
	ann_sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	ann_sub.offset_top = 136
	root.add_child(ann_sub)

	# پنل روز — وسط
	day_panel = PanelContainer.new()
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.07, 0.1, 0.16, 0.95)
	dsb.set_corner_radius_all(12)
	dsb.border_color = Color(0.961, 0.773, 0.259, 0.6)
	dsb.set_border_width_all(2)
	dsb.content_margin_left = 26
	dsb.content_margin_right = 26
	dsb.content_margin_top = 16
	dsb.content_margin_bottom = 16
	day_panel.add_theme_stylebox_override("panel", dsb)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 10)
	day_panel.add_child(dv)
	var day_title := _label("روز شد — آمادهٔ شب بعدی باش", 18, Color(0.96, 0.98, 1), font_semi)
	dv.add_child(day_title)
	var day_btn := _button("شب شود", 22, Color(0.85, 0.62, 0.1), Color(0.1, 0.08, 0.04))
	day_btn.pressed.connect(func() -> void: night_pressed.emit())
	dv.add_child(day_btn)
	day_panel.set_anchors_preset(Control.PRESET_CENTER)
	day_panel.visible = false
	root.add_child(day_panel)

	# ---- منوی شروع ----
	start_overlay = ColorRect.new()
	start_overlay.color = Color(0.02, 0.04, 0.08, 0.94)
	start_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sv := VBoxContainer.new()
	sv.set_anchors_preset(Control.PRESET_CENTER)
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	sv.add_theme_constant_override("separation", 14)
	start_overlay.add_child(sv)
	var title := _label("سه طبقه تا مرگ", 48, Color(0.96, 0.98, 1), font_black)
	sv.add_child(title)
	var sub := _label("فاز ۱ — بیس قابل‌بازی در Godot ۴", 16, Color(0.7, 0.78, 0.9))
	sv.add_child(sub)
	var hint := _label("لمس/کلیک = هدف‌گیری و شلیک   •   دکمه‌های پایین = حرکت آرش روی بام   •   P/توقف = مکث", 13, Color(0.6, 0.68, 0.8))
	sv.add_child(hint)
	var start_btn := _button("شروع بازی", 24, Color(0.85, 0.62, 0.1), Color(0.1, 0.08, 0.04))
	start_btn.pressed.connect(func() -> void: start_pressed.emit())
	var sc := CenterContainer.new()
	sc.add_child(start_btn)
	sv.add_child(sc)
	root.add_child(start_overlay)

	# ---- توقف ----
	pause_overlay = ColorRect.new()
	pause_overlay.color = Color(0, 0, 0, 0.6)
	pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var pv := VBoxContainer.new()
	pv.set_anchors_preset(Control.PRESET_CENTER)
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 12)
	pause_overlay.add_child(pv)
	pv.add_child(_label("بازی متوقف شد", 32, Color(0.96, 0.98, 1), font_black))
	var resume_btn := _button("ادامه", 20, Color(0.25, 0.42, 0.3), Color(0.92, 0.97, 0.9))
	resume_btn.pressed.connect(func() -> void: pause_pressed.emit())
	var pc := CenterContainer.new()
	pc.add_child(resume_btn)
	pv.add_child(pc)
	pause_overlay.visible = false
	root.add_child(pause_overlay)

	# ---- باخت ----
	over_overlay = ColorRect.new()
	over_overlay.color = Color(0.1, 0.02, 0.02, 0.9)
	over_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var ov := VBoxContainer.new()
	ov.set_anchors_preset(Control.PRESET_CENTER)
	ov.alignment = BoxContainer.ALIGNMENT_CENTER
	ov.add_theme_constant_override("separation", 12)
	over_overlay.add_child(ov)
	ov.add_child(_label("برج سقوط کرد...", 40, Color(1, 0.42, 0.35), font_black))
	over_stats = _label("", 16, Color(0.95, 0.9, 0.9))
	ov.add_child(over_stats)
	var again_btn := _button("شروع دوباره", 20, Color(0.55, 0.2, 0.16), Color(1, 0.95, 0.9))
	again_btn.pressed.connect(func() -> void: restart_pressed.emit())
	var oc := CenterContainer.new()
	oc.add_child(again_btn)
	ov.add_child(oc)
	over_overlay.visible = false
	root.add_child(over_overlay)

	# ---- پیروزی فاز ۱ ----
	win_overlay = ColorRect.new()
	win_overlay.color = Color(0.03, 0.08, 0.05, 0.92)
	win_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var wv := VBoxContainer.new()
	wv.set_anchors_preset(Control.PRESET_CENTER)
	wv.alignment = BoxContainer.ALIGNMENT_CENTER
	wv.add_theme_constant_override("separation", 12)
	win_overlay.add_child(wv)
	wv.add_child(_label("پناهگاه پابرجاست!", 36, Color(0.5, 0.95, 0.6), font_black))
	var win_sub := _label("هر ۶ شب فصل ۱ پاک‌سازی شد — پایان محدودهٔ فاز ۱", 15, Color(0.85, 0.93, 0.85))
	wv.add_child(win_sub)
	win_stats = _label("", 16, Color(0.95, 0.98, 0.95))
	wv.add_child(win_stats)
	var next_btn := _button("شروع دوباره", 20, Color(0.25, 0.45, 0.3), Color(0.92, 0.99, 0.92))
	next_btn.pressed.connect(func() -> void: restart_pressed.emit())
	var wc := CenterContainer.new()
	wc.add_child(next_btn)
	wv.add_child(wc)
	win_overlay.visible = false
	root.add_child(win_overlay)

# ---------- به‌روزرسانی (هم‌ارز updateHUD مرجع) ----------
func update_hud(ratio: float, hp: int, max_hp: int, coins: int, wave_txt: String) -> void:
	hp_fill.size.x = 208.0 * clampf(ratio, 0, 1)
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

func show_day_panel() -> void:
	day_panel.visible = true

func hide_day_panel() -> void:
	day_panel.visible = false

func show_menu() -> void:
	start_overlay.visible = true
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
