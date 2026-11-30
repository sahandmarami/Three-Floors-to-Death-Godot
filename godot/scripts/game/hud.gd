class_name Hud
extends CanvasLayer
## رابط کاربری فاز ۲٫۱ — بازطراحی مطابق نسخهٔ HTML مرجع (v43):
##  · نوار بالایی مثل مرجع: راست = قرص طلایی سکه + جون برج + مرحله؛ چپ = توقف ۵۴px + صدا ۴۸px (بلوک ۲۴٫۰ CSS)
##  · جون برج داخل نوار بالا می‌آید (دیگر پایین صفحه نیست)
##  · منوی اصلی m23: ستون سمت راست + پردهٔ گرادیانی + صحنهٔ زندهٔ پشت منو
##  · توقف/تنظیمات/درباره: کارت متریال m27 با دکمه‌های تمام‌عرض
##  · جعبهٔ تأیید اندرویدی cf + پیام آموزشی شب فقط یک‌بار + توست «ذخیره شد»
##  · تفکیک PC/لمسی: فلش‌های حرکت فقط روی دستگاه لمسی؛ راهنمای کلیدها یک خط کوچک

signal start_pressed
signal continue_pressed
signal night_pressed
signal restart_pressed
signal move_changed(dir: int)
signal pause_pressed
signal fullscreen_pressed
signal save_exit_pressed
signal menu_requested
signal wipe_save_requested
signal weapon_cycle_requested
signal night_hint_ack
signal backpack_pressed
signal radio_pressed
signal exit_requested

var font_black: FontFile = null
var font_semi: FontFile = null
var font_med: FontFile = null
var font_bold: FontFile = null

var world: Node = null            # برای همگام‌سازی فلش‌ها (فاز ۲٫۱)
var touch_mode := false           # تشخیص دستگاه لمسی — PC: فلش‌ها مخفی

var wave_label: Label
var coins_label: Label
var hp_fill: ColorRect
var hp_text: Label
var ann_big: Label
var ann_sub: Label
var continue_btn: Button
var continue_sub: Label
var version_label: Label
var toast_panel: PanelContainer
var mute_btn: Button
var mute_glyph: UiKit.Glyph
var pause_glyph: UiKit.Glyph
var arrows_box: HBoxContainer
var btn_left: Button
var btn_right: Button

var menu_overlay: Control
var pause_overlay: Control
var settings_overlay: Control
var about_overlay: Control
var confirm_overlay: Control
var night_hint_overlay: Control
var over_overlay: Control
var win_overlay: Control
var over_stats: Label
var over_subtitle: Label
var win_stats: Label
var win_stat_nums: Array = []
var win_stat_lbls: Array = []
var backpack_btn: Button
var radio_btn: Button

var _ann_card: PanelContainer
var over_layer: CanvasLayer            # اورلی‌های تمام‌صفحه — بالای فروشگاه (z-10..30 مرجع)
var _over_root: Control
var _topbar_nodes: Array = []
var _confirm_yes: Callable = Callable()
var _confirm_danger := false
var _settings_return := "menu"    # "menu" یا "pause"
var _toast_tw: Tween

const HP_BAR_W := 132.0
const HP_BAR_H := 14.0

func _ready() -> void:
        layer = 5                       # نوار HUD زیر پنل فروشگاه (z مرجع)
        font_black = load("res://assets/fonts/ttf/Vazirmatn-Black.ttf")
        font_semi = load("res://assets/fonts/ttf/Vazirmatn-SemiBold.ttf")
        font_med = load("res://assets/fonts/ttf/Vazirmatn-Medium.ttf")
        font_bold = load("res://assets/fonts/ttf/Vazirmatn-Bold.ttf")
        touch_mode = detect_touch()
        _build()

## تشخیص لمسی — هم‌ارز IS_TOUCH مرجع (خط ۱۹۳۱۹)؛ با کلید آزمایشی محیطی
## دسکتاپ همیشه PC است (حتی اگر نمایشگر/ماشین مجازی لمس‌پذیر گزارش شود) —
## فقط سیستم‌عامل موبایل یا کلید آزمایشی حالت لمسی می‌سازد. اگر رویداد لمس
## واقعی روی دسکتاپ بیاید، در _input به حالت لمس ارتقا می‌یابد.
func detect_touch() -> bool:
        if OS.get_environment("TFTD_FORCE_TOUCH") != "":
                return true
        if OS.get_environment("TFTD_FORCE_PC") != "":
                return false
        # headless (تست سرور) مثل PC رفتار می‌کند
        if DisplayServer.get_name() == "headless":
                return false
        if OS.has_feature("mobile") or OS.has_feature("web_mobile") \
                        or OS.has_feature("web_android") or OS.has_feature("web_ios"):
                return true
        return false  # X11/Windows/macOS دسکتاپ — کیبورد/ماوس

## ارتقای خودکار به حالت لمس وقتی رویداد لمس واقعی رسید (لپ‌تاپ لمس‌دار)
func _input(ev: InputEvent) -> void:
        if ev is InputEventScreenTouch and ev.pressed and not touch_mode:
                touch_mode = true
                _apply_input_mode()
                set_process_input(false)

# ================= سازنده‌های مشترک =================
func _label(txt: String, size: int, col: Color, f: FontFile = null) -> Label:
        return UiKit.label(txt, size, col, f if f != null else font_med)

func _rtl(l: Label) -> Label:
        l.text_direction = Control.TEXT_DIRECTION_RTL
        return l

func _glyph(kind: String, px: float, col: Color, weight := 1.0) -> UiKit.Glyph:
        var g := UiKit.Glyph.new()
        g.kind = kind
        g.col = col
        g.weight = weight
        g.custom_minimum_size = Vector2(px, px)
        g.mouse_filter = Control.MOUSE_FILTER_IGNORE
        return g

## دکمهٔ فهرستی با آیکون — v0.2.3: استاندارد مشترک UiKit (گروه آیکون+متن وسط کادر)
func _icon_text_btn(kind: String, txt: String, size: int, col: Color,
                variation: String, icon_px := 20.0) -> Button:
        return UiKit.icon_text_button(txt, kind, col, size, icon_px, variation, 54.0)

func _card(radius: int, border: Color, width_max: float, pad := Vector2(20, 16)) -> PanelContainer:
        var p := PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = UiKit.CARD_A.lerp(UiKit.CARD_B, 0.42)
        sb.set_corner_radius_all(radius)
        sb.border_color = border
        sb.set_border_width_all(2)
        sb.content_margin_left = pad.x
        sb.content_margin_right = pad.x
        sb.content_margin_top = pad.y
        sb.content_margin_bottom = pad.y
        sb.shadow_color = Color(0, 0, 0, 0.55)
        sb.shadow_size = 16
        p.add_theme_stylebox_override("panel", sb)
        p.custom_minimum_size = Vector2(width_max, 0)
        return p

func _icon_circle(px: float, glyph: String, col: Color) -> PanelContainer:
        var p := PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(0.28, 0.16, 0.02, 0.16)
        sb.set_corner_radius_all(int(px / 2.0))
        sb.border_color = Color(1.0, 0.784, 0.353, 0.5)
        sb.set_border_width_all(2)
        p.add_theme_stylebox_override("panel", sb)
        p.custom_minimum_size = Vector2(px, px)
        var c := CenterContainer.new()
        c.mouse_filter = Control.MOUSE_FILTER_IGNORE
        c.add_child(_glyph(glyph, px * 0.5, col, 1.15))
        p.add_child(c)
        return p

func _overlay(dim: Color) -> ColorRect:
        var o := ColorRect.new()
        o.color = dim
        o.set_anchors_preset(Control.PRESET_FULL_RECT)
        o.mouse_filter = Control.MOUSE_FILTER_STOP
        o.visible = false
        return o

# ================= ساخت =================
func _build() -> void:
        var root := Control.new()
        root.name = "Root"
        root.set_anchors_preset(Control.PRESET_FULL_RECT)
        root.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(root)
        UiKit.apply_theme(root)

        over_layer = CanvasLayer.new()
        over_layer.name = "OverLayer"
        over_layer.layer = 20
        add_child(over_layer)
        var oroot := Control.new()
        oroot.name = "OverRoot"
        oroot.set_anchors_preset(Control.PRESET_FULL_RECT)
        oroot.mouse_filter = Control.MOUSE_FILTER_IGNORE
        over_layer.add_child(oroot)
        UiKit.apply_theme(oroot)
        _over_root = oroot

        # ---------- نوار بالا (بلوک ۲۴٫۰ مرجع): راست سکه/جون/موج — چپ توقف/صدا ----------
        var topbar := Control.new()
        topbar.name = "TopBar"
        topbar.set_anchors_preset(Control.PRESET_TOP_WIDE)
        topbar.offset_top = 10
        topbar.offset_bottom = 74
        topbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
        root.add_child(topbar)
        _topbar_nodes = [topbar]

        # گروه راست (لبهٔ راست فیزیکی): [موج][جون][سکه] — سکه نزدیک‌ترین به گوشه
        # توجه: گروه LTR می‌ماند چون RTL در گودو جای خود گروه را هم قرینه می‌کند؛
        # ترتیب بچه‌ها دستی معادل RTL چیده شده و داخل قرص‌ها RTL است
        var right_group := HBoxContainer.new()
        right_group.name = "HudRight"
        right_group.add_theme_constant_override("separation", 9)
        right_group.set_anchors_preset(Control.PRESET_TOP_RIGHT)
        right_group.grow_horizontal = Control.GROW_DIRECTION_BEGIN
        right_group.offset_right = -14
        right_group.offset_top = 0
        right_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
        topbar.add_child(right_group)

        # ترتیب بچه‌ها در HBox از چپ: موج → جون → سکه (سکه کنار گوشهٔ راست — مثل مرجع)
        # داخل هر قرص RTL است تا آیکون سمت راست بنشیند

        # مرحله (#waveText)
        var wave_pill := UiKit.hud_pill()
        wave_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var wave_box := HBoxContainer.new()
        wave_box.layout_direction = Control.LAYOUT_DIRECTION_RTL
        wave_box.add_theme_constant_override("separation", 7)
        wave_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
        wave_box.add_child(_glyph("skull", 17, Color("#ff8d7a")))
        wave_label = _rtl(_label("مرحله ۱", 14, Color("#eef2ff"), font_bold))
        wave_box.add_child(wave_label)
        wave_pill.add_child(wave_box)
        right_group.add_child(wave_pill)

        # جون برج (#healthBar داخل hud-item) — RTL: قلب راست، نوار وسط، متن چپ
        var hp_pill := UiKit.hud_pill()
        hp_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var hp_box := HBoxContainer.new()
        hp_box.layout_direction = Control.LAYOUT_DIRECTION_RTL
        hp_box.add_theme_constant_override("separation", 7)
        hp_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
        hp_box.add_child(_glyph("heart", 17, UiKit.HEART_RED))
        var hp_track := Panel.new()
        var tsb := StyleBoxFlat.new()
        tsb.bg_color = Color("#160c0c")
        tsb.border_color = Color("#55302f")
        tsb.set_border_width_all(1)
        tsb.set_corner_radius_all(8)
        hp_track.add_theme_stylebox_override("panel", tsb)
        hp_track.custom_minimum_size = Vector2(HP_BAR_W, HP_BAR_H)
        hp_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
        hp_fill = ColorRect.new()
        hp_fill.color = Color("#2ee06b")
        hp_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
        hp_fill.offset_left = 1
        hp_fill.offset_top = 1
        hp_fill.offset_bottom = -1
        hp_fill.offset_right = -1
        hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
        hp_track.add_child(hp_fill)
        hp_box.add_child(hp_track)
        hp_text = _rtl(_label("۱۰۰/۱۰۰", 12, Color("#eef2ff"), font_bold))
        hp_box.add_child(hp_text)
        hp_pill.add_child(hp_box)
        right_group.add_child(hp_pill)

        # قرص طلایی سکه (#coinItem) — RTL: آیکون راست، عدد چپ
        var coin_pill := UiKit.hud_pill()
        coin_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var coin_box := HBoxContainer.new()
        coin_box.layout_direction = Control.LAYOUT_DIRECTION_RTL
        coin_box.add_theme_constant_override("separation", 10)
        coin_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
        coin_box.add_child(_glyph("coin", 27, Color.WHITE))
        coins_label = _rtl(_label("۰", 20, UiKit.GOLD, font_black))
        coins_label.custom_minimum_size.x = 40
        coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        coin_box.add_child(coins_label)
        coin_pill.add_child(coin_box)
        right_group.add_child(coin_pill)

        # گروه چپ (لبهٔ چپ فیزیکی، LTR تا لنگر قرینه نشود):
        # از لبهٔ چپ [کوله‌پشتی] سپس [صدا ۴۰×۴۰] سپس [توقف ۴۶×۴۶] — بخش ۴ v0.2.2
        var left_group := HBoxContainer.new()
        left_group.name = "HudLeft"
        left_group.add_theme_constant_override("separation", 8)
        left_group.set_anchors_preset(Control.PRESET_TOP_LEFT)
        left_group.offset_left = 14
        left_group.offset_top = 0
        left_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
        topbar.add_child(left_group)

        # دکمهٔ آیکونی کوله‌پشتی در نوار بالا (بخش ۴ — پنجرهٔ موجودی)
        # v0.2.3 — آیکون به‌صورت گروه مرکزی داخل دکمه (بدون چسبیدن به لبه)
        backpack_btn = UiKit.icon_button(46, 15, false)
        backpack_btn.add_child(UiKit.centered(_glyph("backpack", 20, UiKit.GOLD)))
        backpack_btn.pressed.connect(func() -> void: backpack_pressed.emit())
        left_group.add_child(backpack_btn)

        mute_btn = UiKit.icon_button(40, 13, false)
        mute_glyph = _glyph("sound_on", 19, Color("#e8ecf5"))
        mute_btn.add_child(UiKit.centered(mute_glyph))
        mute_btn.pressed.connect(_toggle_mute)
        left_group.add_child(mute_btn)

        var pause_btn := UiKit.icon_button(46, 15, true)
        pause_glyph = _glyph("pause", 21, Color("#e8ecf5"))
        pause_btn.add_child(UiKit.centered(pause_glyph))
        pause_btn.pressed.connect(func() -> void: pause_pressed.emit())
        left_group.add_child(pause_btn)

        # ---------- دکمهٔ دایره‌ای رادیو — ستون چپ، شیار ۱ (mystBtn مرجع) ----------
        radio_btn = Button.new()
        radio_btn.name = "RadioBtn"
        radio_btn.text = ""
        radio_btn.focus_mode = Control.FOCUS_NONE
        var rsb := StyleBoxFlat.new()
        rsb.bg_color = Color(0.086, 0.129, 0.243, 0.97)
        rsb.set_corner_radius_all(25)
        rsb.border_color = Color(0.47, 0.627, 1.0, 0.5)
        rsb.set_border_width_all(1)
        rsb.shadow_color = Color(0, 0, 0, 0.5)
        rsb.shadow_size = 6
        radio_btn.add_theme_stylebox_override("normal", rsb)
        var rh := rsb.duplicate()
        rh.border_color = UiKit.GOLD
        radio_btn.add_theme_stylebox_override("hover", rh)
        radio_btn.add_child(UiKit.centered(_glyph("radio", 22, UiKit.GOLD)))
        radio_btn.custom_minimum_size = Vector2(50, 50)
        radio_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
        radio_btn.offset_left = 12
        radio_btn.offset_top = 78
        radio_btn.visible = false
        radio_btn.pressed.connect(func() -> void: radio_pressed.emit())
        _topbar_nodes.append(radio_btn)
        root.add_child(radio_btn)

        # ---------- اعلان — کارت تیرهٔ مرکزی پایین‌صفحه (نسخهٔ نهایی v43) ----------
        var ann_card := PanelContainer.new()
        ann_card.name = "Announce"
        var asb := StyleBoxFlat.new()
        asb.bg_color = Color(0.039, 0.055, 0.102, 0.82)
        asb.set_corner_radius_all(12)
        asb.border_color = Color(0.439, 0.561, 0.831, 0.4)
        asb.set_border_width_all(1)
        asb.content_margin_left = 18
        asb.content_margin_right = 18
        asb.content_margin_top = 9
        asb.content_margin_bottom = 10
        ann_card.add_theme_stylebox_override("panel", asb)
        ann_card.set_anchors_preset(Control.PRESET_CENTER_TOP)
        ann_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
        ann_card.offset_top = 316
        ann_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var av := VBoxContainer.new()
        av.add_theme_constant_override("separation", 2)
        av.mouse_filter = Control.MOUSE_FILTER_IGNORE
        ann_card.add_child(av)
        ann_big = _rtl(_label("", 19, UiKit.GOLD, font_black))
        ann_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        ann_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
        av.add_child(ann_big)
        ann_sub = _rtl(_label("", 12, Color("#dbe5fa"), font_semi))
        ann_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        ann_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
        av.add_child(ann_sub)
        root.add_child(ann_card)
        _ann_card = ann_card

        # ---------- توست «ذخیره شد» (#saveToast — پایین‌راست) ----------
        toast_panel = PanelContainer.new()
        var tsb2 := StyleBoxFlat.new()
        tsb2.bg_color = Color("#f0b53c")
        tsb2.set_corner_radius_all(999)
        tsb2.content_margin_left = 18
        tsb2.content_margin_right = 18
        tsb2.content_margin_top = 7
        tsb2.content_margin_bottom = 7
        toast_panel.add_theme_stylebox_override("panel", tsb2)
        toast_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
        toast_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
        toast_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
        toast_panel.offset_right = -14
        toast_panel.offset_bottom = -14
        var toast_box := HBoxContainer.new()
        toast_box.add_theme_constant_override("separation", 6)
        toast_box.add_child(_glyph("save", 15, UiKit.INK))
        toast_box.add_child(_rtl(_label("ذخیره شد", 12, UiKit.INK, font_bold)))
        toast_panel.add_child(toast_box)
        toast_panel.modulate.a = 0.0
        toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
        root.add_child(toast_panel)

        # ---------- فلش‌های حرکت — فقط دستگاه لمسی؛ گوشهٔ پایین-چپ، بالای ناحیهٔ زیرنویس ----------
        arrows_box = HBoxContainer.new()
        arrows_box.name = "Arrows"
        arrows_box.add_theme_constant_override("separation", 8)
        arrows_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
        arrows_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
        arrows_box.grow_horizontal = Control.GROW_DIRECTION_END
        arrows_box.offset_left = 12
        arrows_box.offset_bottom = -78
        arrows_box.visible = false
        root.add_child(arrows_box)
        btn_left = UiKit.sec_button("‹", 24, 14)
        btn_right = UiKit.sec_button("›", 24, 14)
        for pair in [[btn_left, -1], [btn_right, 1]]:
                var b: Button = pair[0]
                var dir: int = pair[1]
                b.custom_minimum_size = Vector2(56, 46)
                b.modulate.a = 0.85
                b.button_down.connect(func() -> void: move_changed.emit(dir))
                b.button_up.connect(func() -> void: move_changed.emit(0))
        arrows_box.add_child(btn_left)
        arrows_box.add_child(btn_right)

        _build_menu(_over_root)
        _build_pause(_over_root)
        _build_settings(_over_root)
        _build_about(_over_root)
        _build_confirm(_over_root)
        _build_night_hint(_over_root)
        _build_gameover(_over_root)
        _build_victory(_over_root)
        _apply_input_mode()

# ================= منوی اصلی (m23 — ستون راست، صحنهٔ زنده پشت) =================
func _build_menu(root: Control) -> void:
        menu_overlay = Control.new()
        menu_overlay.name = "StartScreen"
        menu_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
        menu_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

        # پردهٔ گرادیانی مرجع (#startScreen — بدون پوشاندن صحنهٔ زنده)
        var veil := UiKit.grad_rect(Color(0.024, 0.039, 0.102, 0.56), Color(0.024, 0.039, 0.102, 0.24), [
                [0.0, Color(0.024, 0.039, 0.102, 0.56)],
                [0.38, Color(0.024, 0.039, 0.102, 0.36)],
                [0.62, Color(0.024, 0.039, 0.102, 0.10)],
                [1.0, Color(0.024, 0.039, 0.102, 0.24)],
        ])
        veil.set_anchors_preset(Control.PRESET_FULL_RECT)
        veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
        menu_overlay.add_child(veil)

        # ستون سمت راست (RTL مرجع — m23-wrap/m23-col)
        # توجه: خود ستون LTR می‌ماند تا لنگرهای دستی قرینه نشوند؛ بچه‌ها جهت خودشان
        var col := VBoxContainer.new()
        col.name = "MenuCol"
        col.set_anchors_preset(Control.PRESET_LEFT_WIDE)
        col.anchor_left = 1.0
        col.anchor_right = 1.0
        col.offset_left = -440
        col.offset_right = -64
        col.offset_top = 34
        col.offset_bottom = -20
        col.add_theme_constant_override("separation", 6)
        col.mouse_filter = Control.MOUSE_FILTER_PASS
        menu_overlay.add_child(col)

        var eyebrow := _rtl(_label("بازی بقا و دفاع از پناهگاه", 13, Color("#ffb45e"), font_bold))
        eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        col.add_child(eyebrow)

        # عنوان دوبخشی: «سه طبقه تا» + «مرگ» سرخ
        var title_row := HBoxContainer.new()
        title_row.layout_direction = Control.LAYOUT_DIRECTION_RTL
        title_row.add_theme_constant_override("separation", 10)
        var t1 := _rtl(_label("سه طبقه تا", 50, Color("#f4ead0"), font_black))
        var t2 := _rtl(_label("مرگ", 50, UiKit.RED, font_black))
        title_row.add_child(t1)
        title_row.add_child(t2)
        col.add_child(title_row)

        var msub := _rtl(_label("شهر سقوط کرده؛ یک ساختمانِ نیمه‌کاره، دو بازمانده و شبی که تمام نمی‌شود...",
                14, Color("#c9d3ee"), font_bold))
        msub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        msub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        msub.custom_minimum_size.x = 370
        col.add_child(msub)

        var sp := Control.new()
        sp.custom_minimum_size.y = 16
        col.add_child(sp)

        var btns := VBoxContainer.new()
        btns.add_theme_constant_override("separation", 13)
        col.add_child(btns)

        # دکمهٔ اصلی «شروع داستان» — m23-primary
        var start_btn := UiKit.gold_button("", 26, 18, 78)
        start_btn.name = "BtnStart"
        _add_menu_btn_content(start_btn, "sword", "شروع داستان", "بازی جدید از شب اول",
                26, Color("#4a3005"), UiKit.INK, font_black)
        start_btn.pressed.connect(func() -> void: start_pressed.emit())
        btns.add_child(start_btn)

        # «ادامه‌ی بازی» — m23-cont (مثل مرجع: نمایان ولی غیرفعال بدون سیو)
        continue_btn = Button.new()
        continue_btn.text = ""
        continue_btn.text_direction = Control.TEXT_DIRECTION_RTL
        continue_btn.focus_mode = Control.FOCUS_NONE
        continue_btn.custom_minimum_size = Vector2(0, 78)
        var csb := StyleBoxFlat.new()
        csb.bg_color = UiKit.BLUE_A.lerp(UiKit.BLUE_B, 0.5)
        csb.set_corner_radius_all(18)
        csb.border_color = Color("#3f7a4c")
        csb.set_border_width_all(2)
        csb.content_margin_left = 18
        csb.content_margin_right = 18
        csb.content_margin_top = 10
        csb.content_margin_bottom = 10
        continue_btn.add_theme_stylebox_override("normal", csb)
        var ch := csb.duplicate()
        ch.bg_color = UiKit.BLUE_A.lightened(0.08)
        continue_btn.add_theme_stylebox_override("hover", ch)
        var cp := csb.duplicate()
        cp.bg_color = UiKit.BLUE_A.darkened(0.12)
        continue_btn.add_theme_stylebox_override("pressed", cp)
        var cd := csb.duplicate()
        cd.bg_color = Color(csb.bg_color.r, csb.bg_color.g, csb.bg_color.b, 0.5)
        cd.border_color = Color("#3f7a4c").darkened(0.3)
        continue_btn.add_theme_stylebox_override("disabled", cd)
        continue_btn.add_theme_color_override("font_color", Color("#eaf0ff"))
        continue_btn.add_theme_color_override("font_disabled_color", Color(0.92, 0.94, 1.0, 0.55))
        continue_sub = _rtl(_label("سیوی نیست", 12, Color("#9fc3a8"), font_semi))
        _add_menu_btn_content(continue_btn, "play", "ادامه‌ی بازی", "", 21,
                Color("#9fc3a8"), Color("#eaf0ff"), font_black, continue_sub)
        continue_btn.pressed.connect(func() -> void: continue_pressed.emit())
        btns.add_child(continue_btn)

        # ردیف کوچک: تنظیمات + درباره + خروج
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 13)
        btns.add_child(row)
        var set_btn := UiKit.sec_button("", 17, 16, 60)
        set_btn.custom_minimum_size.x = 132
        _add_menu_btn_content(set_btn, "gear", "تنظیمات", "", 17, Color.WHITE, Color("#e6ecfb"), font_black)
        set_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        set_btn.pressed.connect(func() -> void: _open_settings("menu"))
        row.add_child(set_btn)
        var about_btn := UiKit.sec_button("", 17, 16, 60)
        about_btn.custom_minimum_size.x = 132
        _add_menu_btn_content(about_btn, "info", "درباره", "", 17, Color.WHITE, Color("#e6ecfb"), font_black)
        about_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        about_btn.pressed.connect(func() -> void: _open_about("menu"))
        row.add_child(about_btn)
        var exit_btn := UiKit.danger_button("", 17, 16, 60)
        exit_btn.custom_minimum_size.x = 132
        _add_menu_btn_content(exit_btn, "close", "خروج", "", 17, UiKit.DANGER_TXT, UiKit.DANGER_TXT, font_black)
        exit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        exit_btn.pressed.connect(func() -> void:
                ask_confirm("خروج از بازی؟", "پیشرفتِ ذخیره‌شده حفظ می‌شود و دفعهٔ بعد می‌توانی ادامه بدهی.", false,
                        func() -> void: exit_requested.emit()))
        row.add_child(exit_btn)

        root.add_child(menu_overlay)

        # پایین-چپ: پیل «سازنده» (#devBtn42 مرجع) — فقط در منو، منوی درباره
        var dev := UiKit.sec_button("سازنده", 12, 10, 34)
        dev.name = "BuilderPill"
        dev.custom_minimum_size = Vector2(96, 34)
        dev.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
        dev.grow_horizontal = Control.GROW_DIRECTION_END
        dev.grow_vertical = Control.GROW_DIRECTION_BEGIN
        dev.offset_left = 10
        dev.offset_bottom = -12
        dev.add_theme_color_override("font_color", Color("#cdd8f0"))
        var dsb := StyleBoxFlat.new()
        dsb.bg_color = Color(0.039, 0.055, 0.118, 0.72)
        dsb.set_corner_radius_all(999)
        dsb.border_color = Color(0.549, 0.627, 0.824, 0.35)
        dsb.set_border_width_all(1)
        dsb.content_margin_left = 14
        dsb.content_margin_right = 14
        dev.add_theme_stylebox_override("normal", dsb)
        var dh := dsb.duplicate()
        dh.border_color = UiKit.GOLD_BORDER
        dev.add_theme_stylebox_override("hover", dh)
        dev.pressed.connect(func() -> void: _open_about("menu"))
        menu_overlay.add_child(dev)

        # پایین-راست: چیپ نسخه (#ver42 مرجع) — فقط در منو
        var ver := _label("v0.2.3 — Godot 4", 10, Color(0.627, 0.686, 0.804, 0.55), font_semi)
        ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
        ver.grow_horizontal = Control.GROW_DIRECTION_BEGIN
        ver.grow_vertical = Control.GROW_DIRECTION_BEGIN
        ver.offset_right = -12
        ver.offset_bottom = -14
        ver.mouse_filter = Control.MOUSE_FILTER_IGNORE
        menu_overlay.add_child(ver)

## محتوای دکمه‌های بزرگ منو — v0.2.3: گروهِ آیکون+متن به‌صورت یک واحد وسط کادر؛
## متن‌ها هم داخل گروه مرکزچین‌اند (هیچ لبه‌چسبی/کجی)، فاصلهٔ ثابت استاندارد
func _add_menu_btn_content(b: Button, icon: String, txt: String, small: String,
                txt_size: int, small_col: Color, txt_col: Color,
                txt_font: FontFile, small_label: Label = null) -> void:
        var h := HBoxContainer.new()
        h.layout_direction = Control.LAYOUT_DIRECTION_RTL
        h.set_anchors_preset(Control.PRESET_FULL_RECT)
        h.offset_left = 14
        h.offset_right = -14
        h.offset_top = 10
        h.offset_bottom = -10
        h.add_theme_constant_override("separation", UiKit.ICON_TEXT_SEP + 4)
        h.alignment = BoxContainer.ALIGNMENT_CENTER
        h.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var frame := PanelContainer.new()
        var fsb := StyleBoxFlat.new()
        fsb.bg_color = Color(0, 0, 0, 0.18)
        fsb.set_corner_radius_all(14)
        fsb.border_color = Color(1, 1, 1, 0.15)
        fsb.set_border_width_all(1)
        frame.add_theme_stylebox_override("panel", fsb)
        frame.custom_minimum_size = Vector2(54, 54)
        frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var fc := CenterContainer.new()
        fc.mouse_filter = Control.MOUSE_FILTER_IGNORE
        fc.add_child(_glyph(icon, 27, txt_col, 1.1))
        frame.add_child(fc)
        h.add_child(frame)
        var v := VBoxContainer.new()
        v.add_theme_constant_override("separation", 3)
        v.alignment = BoxContainer.ALIGNMENT_CENTER
        v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        v.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var main := _rtl(_label(txt, txt_size, txt_col, txt_font))
        main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        v.add_child(main)
        var sl := small_label if small_label != null else _rtl(_label(small, 12, small_col, font_semi))
        sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        v.add_child(sl)
        h.add_child(v)
        b.add_child(h)

# ================= توقف (m27) =================
func _build_pause(root: Control) -> void:
        pause_overlay = _overlay(UiKit.OVERLAY_DIM)
        var card := _card(24, UiKit.CARD_BORDER, 430, Vector2(20, 18))
        card.set_anchors_preset(Control.PRESET_CENTER)
        card.grow_horizontal = Control.GROW_DIRECTION_BOTH
        card.grow_vertical = Control.GROW_DIRECTION_BOTH
        pause_overlay.add_child(card)
        var v := VBoxContainer.new()
        v.add_theme_constant_override("separation", 8)
        v.alignment = BoxContainer.ALIGNMENT_CENTER
        card.add_child(v)

        var ic := CenterContainer.new()
        ic.add_child(_icon_circle(70, "pause", UiKit.GOLD))
        v.add_child(ic)
        var title := _rtl(_label("بازی متوقف شد", 21, UiKit.GOLD, font_black))
        title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        v.add_child(title)
        var sub := _rtl(_label("هر وقت آماده بودی ادامه بده", 13, UiKit.SUB, font_semi))
        sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        v.add_child(sub)

        # شبکهٔ ۲ ستونی مرجع (پچ v27): «ادامه بازی» تمام‌عرض + شبکهٔ ۲×۲ بقیه
        # v0.2.3 — همه از استاندارد مشترک آیکون+متنِ وسط‌چین استفاده می‌کنند
        var resume := _icon_text_btn("play", "ادامه بازی", 15, UiKit.INK, "BtnGold")
        resume.pressed.connect(func() -> void: pause_pressed.emit())
        v.add_child(resume)

        var list := GridContainer.new()
        list.columns = 2
        list.add_theme_constant_override("h_separation", 8)
        list.add_theme_constant_override("v_separation", 8)
        list.custom_minimum_size.y = 12
        v.add_child(list)

        var pset := _icon_text_btn("gear", "تنظیمات", 15, UiKit.TXT_SOFT, "Button")
        pset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        pset.pressed.connect(func() -> void: _open_settings("pause"))
        list.add_child(pset)

        var pabout := _icon_text_btn("info", "درباره‌ی بازی", 15, UiKit.TXT_SOFT, "Button")
        pabout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        pabout.pressed.connect(func() -> void: _open_about("pause"))
        list.add_child(pabout)

        var save_exit := _icon_text_btn("save", "ذخیره و خروج", 15, UiKit.TXT_SOFT, "Button")
        save_exit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        save_exit.pressed.connect(func() -> void:
                show_pause(false)
                save_exit_pressed.emit())
        list.add_child(save_exit)

        var restart := _icon_text_btn("restart", "شروع دوباره", 15, UiKit.DANGER_TXT, "BtnDanger")
        restart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        restart.pressed.connect(func() -> void:
                ask_confirm("شروع دوباره؟", "پیشرفتِ ذخیره‌نشدهٔ این شب از دست می‌رود.", true,
                        func() -> void:
                                show_pause(false)
                                restart_pressed.emit()))
        list.add_child(restart)

        root.add_child(pause_overlay)

# ================= تنظیمات =================
func _build_settings(root: Control) -> void:
        settings_overlay = _overlay(UiKit.OVERLAY_DIM)
        var card := _card(24, UiKit.CARD_BORDER, 430, Vector2(18, 16))
        card.set_anchors_preset(Control.PRESET_CENTER)
        card.grow_horizontal = Control.GROW_DIRECTION_BOTH
        card.grow_vertical = Control.GROW_DIRECTION_BOTH
        settings_overlay.add_child(card)
        var v := VBoxContainer.new()
        v.add_theme_constant_override("separation", 10)
        card.add_child(v)

        # سربرگ
        var head := HBoxContainer.new()
        head.add_theme_constant_override("separation", 12)
        head.alignment = BoxContainer.ALIGNMENT_CENTER
        head.add_child(_icon_circle(46, "gear", UiKit.GOLD))
        var ht := VBoxContainer.new()
        ht.add_theme_constant_override("separation", 2)
        var t1 := _rtl(_label("تنظیمات", 21, UiKit.GOLD, font_black))
        t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        ht.add_child(t1)
        var t2 := _rtl(_label("صدا و حس بازی", 13, UiKit.SUB, font_semi))
        t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        ht.add_child(t2)
        head.add_child(ht)
        v.add_child(head)

        var grid := VBoxContainer.new()
        grid.add_theme_constant_override("separation", 8)
        v.add_child(grid)

        var row_sfx := _settings_row("sound", "جلوه‌های صوتی")
        var sw_sfx := _make_toggle(GameConfig.sfx_on)
        sw_sfx.toggled.connect(func(on: bool) -> void:
                GameConfig.sfx_on = on
                GameConfig.apply_audio()
                GameConfig.save_cfg())
        row_sfx.get_meta("slot").add_child(sw_sfx)
        grid.add_child(row_sfx)

        var row_music := _settings_row("music", "موسیقی محیطی")
        var sw_music := _make_toggle(GameConfig.music_on)
        sw_music.toggled.connect(func(on: bool) -> void:
                GameConfig.music_on = on
                GameConfig.apply_audio()
                GameConfig.save_cfg())
        row_music.get_meta("slot").add_child(sw_music)
        grid.add_child(row_music)

        var row_shake := _settings_row("vibrate", "لرزش صفحه")
        var sw_shake := _make_toggle(GameConfig.shake_on)
        sw_shake.toggled.connect(func(on: bool) -> void:
                GameConfig.shake_on = on
                GameConfig.save_cfg())
        row_shake.get_meta("slot").add_child(sw_shake)
        grid.add_child(row_shake)

        var row_vol := _settings_row("volume", "بلندی صدا")
        var slider := _make_volume(GameConfig.volume)
        slider.changed.connect(func(val: float) -> void:
                GameConfig.volume = val
                GameConfig.apply_audio()
                GameConfig.save_cfg())
        row_vol.get_meta("slot").add_child(slider)
        grid.add_child(row_vol)

        var acts := HBoxContainer.new()
        acts.add_theme_constant_override("separation", 10)
        acts.custom_minimum_size.y = 10
        v.add_child(acts)
        var back := UiKit.gold_button("برگرد", 15, 16, 54)
        back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        back.pressed.connect(_close_settings)
        acts.add_child(back)
        var wipe := UiKit.danger_button("پاک‌کردن سیو", 15, 16, 54)
        wipe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        wipe.pressed.connect(func() -> void:
                ask_confirm("پاک‌کردن سیو؟", "همهٔ سکه‌ها، سلاح‌ها و شب‌های ذخیره‌شده پاک می‌شود.", true,
                        func() -> void:
                                wipe_save_requested.emit()
                                _close_settings()))
        acts.add_child(wipe)

        root.add_child(settings_overlay)

func _settings_row(icon: String, txt: String) -> PanelContainer:
        var p := PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(1, 1, 1, 0.05)
        sb.border_color = Color("#33518f")
        sb.set_border_width_all(1)
        sb.set_corner_radius_all(14)
        sb.content_margin_left = 14
        sb.content_margin_right = 14
        sb.content_margin_top = 9
        sb.content_margin_bottom = 9
        p.add_theme_stylebox_override("panel", sb)
        var h := HBoxContainer.new()
        h.layout_direction = Control.LAYOUT_DIRECTION_RTL   # آیکون راست، متن بعد از آن
        h.add_theme_constant_override("separation", UiKit.ICON_TEXT_SEP)
        var g := _glyph(icon, 20, UiKit.GOLD)
        g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        h.add_child(g)
        var l := _rtl(_label(txt, 14, UiKit.TXT_SOFT, font_semi))
        l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        h.add_child(l)
        var slot := Control.new()
        slot.custom_minimum_size = Vector2(160, 26)
        slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        h.add_child(slot)
        p.set_meta("slot", slot)
        p.add_child(h)
        return p

## کلید روشن/خاموش — بازسازی .switch مرجع (۴۶×۲۳، قرص + دستهٔ گرد)
class ToggleSwitch extends Control:
        signal toggled(on: bool)
        var on := true
        func _init(v := true) -> void:
                on = v
                custom_minimum_size = Vector2(46, 23)
                size = custom_minimum_size
        func _gui_input(ev: InputEvent) -> void:
                if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) \
                                or (ev is InputEventScreenTouch and ev.pressed):
                        on = not on
                        queue_redraw()
                        toggled.emit(on)
                        accept_event()
        func _draw() -> void:
                var bg := Color("#2d5a35") if on else Color("#1a2546")
                var border := Color("#4a9a56") if on else Color("#33477c")
                draw_rect(Rect2(Vector2.ZERO, size), bg)
                draw_rect(Rect2(Vector2.ZERO, size), border, false, 1.0)
                # گردکردن با خطوط قوس — ساده: بیضی‌های سر و ته
                draw_circle(Vector2(11.5, size.y / 2), size.y / 2, bg)
                draw_circle(Vector2(size.x - 11.5, size.y / 2), size.y / 2, bg)
                draw_arc(Vector2(11.5, size.y / 2), size.y / 2, PI / 2, PI * 1.5, 10, border, 1.0, true)
                draw_arc(Vector2(size.x - 11.5, size.y / 2), size.y / 2, -PI / 2, PI / 2, 10, border, 1.0, true)
                var kx := size.x - 13.5 if not on else 13.5
                var kc := Color("#8fa3cf") if not on else Color("#7be38a")
                draw_circle(Vector2(kx, size.y / 2), 8.0, kc)

## بلندی صدا — بازسازی input range مرجع (جهت LTR مثل HTML)
class VolSlider extends Control:
        signal changed(v: float)
        var value := 50.0
        var _drag := false
        func _init(v := 50.0) -> void:
                value = v
                custom_minimum_size = Vector2(150, 26)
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
                value = clampf(x / maxf(1.0, size.x) * 100.0, 0, 100)
                queue_redraw()
                changed.emit(value)
        func _draw() -> void:
                var cy := size.y / 2
                draw_rect(Rect2(0, cy - 4, size.x, 8), Color("#1a2546"))
                draw_rect(Rect2(0, cy - 4, size.x, 8), Color("#33477c"), false, 1.0)
                draw_rect(Rect2(0, cy - 4, size.x * value / 100.0, 8), Color("#f0b53c"))
                draw_circle(Vector2(size.x * value / 100.0, cy), 9.0, Color("#ffe9a8"))
                draw_arc(Vector2(size.x * value / 100.0, cy), 9.0, 0, TAU, 16, Color("#b98a1e"), 1.4, true)

func _make_toggle(v: bool) -> ToggleSwitch:
        var t := ToggleSwitch.new(v)
        t.mouse_filter = Control.MOUSE_FILTER_STOP
        return t

func _make_volume(v: float) -> VolSlider:
        var s := VolSlider.new(v)
        s.mouse_filter = Control.MOUSE_FILTER_STOP
        return s

# ================= درباره =================
func _build_about(root: Control) -> void:
        about_overlay = _overlay(UiKit.OVERLAY_DIM)
        var card := _card(24, UiKit.CARD_BORDER, 460, Vector2(18, 16))
        card.set_anchors_preset(Control.PRESET_CENTER)
        card.grow_horizontal = Control.GROW_DIRECTION_BOTH
        card.grow_vertical = Control.GROW_DIRECTION_BOTH
        about_overlay.add_child(card)
        var v := VBoxContainer.new()
        v.add_theme_constant_override("separation", 10)
        card.add_child(v)

        var head := HBoxContainer.new()
        head.add_theme_constant_override("separation", 12)
        head.alignment = BoxContainer.ALIGNMENT_CENTER
        head.add_child(_icon_circle(46, "info", UiKit.GOLD))
        var ht := VBoxContainer.new()
        ht.add_theme_constant_override("separation", 2)
        var t1 := _rtl(_label("درباره‌ی بازی", 21, UiKit.GOLD, font_black))
        t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        ht.add_child(t1)
        var t2 := _rtl(_label("سه طبقه تا مرگ", 13, UiKit.SUB, font_semi))
        t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        ht.add_child(t2)
        head.add_child(ht)
        v.add_child(head)

        var text_box := PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(1, 1, 1, 0.05)
        sb.border_color = Color("#33518f")
        sb.set_border_width_all(1)
        sb.set_corner_radius_all(14)
        sb.content_margin_left = 14
        sb.content_margin_right = 14
        sb.content_margin_top = 12
        sb.content_margin_bottom = 12
        text_box.add_theme_stylebox_override("panel", sb)
        var tv := VBoxContainer.new()
        tv.add_theme_constant_override("separation", 9)
        var paras := [
                "شهر یک‌شبه ساکت شد؛ نه خبری آمد، نه برقی بود — فقط فریادهایی که کم‌کم قطع می‌شدند.",
                "تویی و ارشان که به ساختمان نیمه‌کاره‌ای پناه بردید؛ چون رفتن یعنی مرگ. هر شب صدایشان نزدیک‌تر می‌شود و تخته‌ها می‌شکنند.",
                "اما برج سه‌طبقه هنوز سرپاست — و باید سرپا بماند، تا فردایی که...",
        ]
        for p in paras:
                var l := _rtl(_label(str(p), 13, Color("#cdd8f2"), font_med))
                l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
                l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
                l.custom_minimum_size.x = 400
                tv.add_child(l)
        var credit := _rtl(_label("ساخته شده توسط سهند مرامی", 14, UiKit.GOLD, font_bold))
        credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        tv.add_child(credit)
        text_box.add_child(tv)
        v.add_child(text_box)

        var acts := HBoxContainer.new()
        v.add_child(acts)
        var back := UiKit.gold_button("برگرد", 15, 16, 54)
        back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        back.pressed.connect(_close_about)
        acts.add_child(back)

        root.add_child(about_overlay)

func _open_settings(from: String) -> void:
        _settings_return = from
        settings_overlay.visible = true
func _close_settings() -> void:
        settings_overlay.visible = false
func _open_about(from: String) -> void:
        _settings_return = from
        about_overlay.visible = true
func _close_about() -> void:
        about_overlay.visible = false

# ================= جعبهٔ تأیید (cf) =================
var confirm_title: Label
var confirm_msg: Label
var confirm_yes: Button
var confirm_no: Button
var confirm_icon: PanelContainer

func _build_confirm(root: Control) -> void:
        confirm_overlay = _overlay(Color(0.016, 0.027, 0.07, 0.72))
        var card := _card(22, UiKit.CARD_BORDER, 440, Vector2(20, 16))
        card.set_anchors_preset(Control.PRESET_CENTER)
        card.grow_horizontal = Control.GROW_DIRECTION_BOTH
        card.grow_vertical = Control.GROW_DIRECTION_BOTH
        confirm_overlay.add_child(card)
        var v := VBoxContainer.new()
        v.add_theme_constant_override("separation", 7)
        v.alignment = BoxContainer.ALIGNMENT_CENTER
        card.add_child(v)

        confirm_icon = _icon_circle(66, "warn", UiKit.GOLD)
        var icc := CenterContainer.new()
        icc.add_child(confirm_icon)
        v.add_child(icc)
        confirm_title = _rtl(_label("مطمئنی؟", 19, UiKit.GOLD, font_black))
        confirm_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        v.add_child(confirm_title)
        confirm_msg = _rtl(_label("این کار قابل برگشت نیست.", 15, UiKit.TXT_SOFT, font_med))
        confirm_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        confirm_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        confirm_msg.custom_minimum_size.x = 380
        v.add_child(confirm_msg)

        var acts := HBoxContainer.new()
        acts.add_theme_constant_override("separation", 10)
        acts.custom_minimum_size.y = 10
        v.add_child(acts)
        confirm_no = UiKit.sec_button("نه، برگرد", 15, 14, 54)
        confirm_no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        confirm_no.pressed.connect(func() -> void: confirm_overlay.visible = false)
        acts.add_child(confirm_no)
        confirm_yes = UiKit.gold_button("بله، انجامش بده", 15, 14, 54)
        confirm_yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        acts.add_child(confirm_yes)

        root.add_child(confirm_overlay)

## بازکردن جعبهٔ تأیید — on_yes بعد از «بله» صدا زده می‌شود
func ask_confirm(title: String, msg: String, danger: bool, on_yes: Callable) -> void:
        confirm_title.text = title
        confirm_msg.text = msg
        _confirm_yes = on_yes
        _confirm_danger = danger
        # حالت خطر: دکمهٔ تأیید قرمز می‌شود (CSS: #confirmBox.danger .cf-yes)
        var yes_sb: StyleBoxFlat = confirm_yes.get_theme_stylebox("normal").duplicate()
        if danger:
                yes_sb.bg_color = Color("#d63d2e").lerp(Color("#ff7a6b"), 0.4)
                yes_sb.border_color = Color(0, 0, 0, 0)
        else:
                yes_sb.bg_color = UiKit.CTA_A.lerp(UiKit.CTA_B, 0.5)
                yes_sb.border_color = Color(0, 0, 0, 0)
        confirm_yes.add_theme_stylebox_override("normal", yes_sb)
        confirm_overlay.visible = true

# ================= پیام آموزشی شب — فقط یک‌بار =================
func _build_night_hint(root: Control) -> void:
        night_hint_overlay = _overlay(Color(0.016, 0.027, 0.07, 0.72))
        var card := _card(22, UiKit.CARD_BORDER, 470, Vector2(20, 16))
        card.set_anchors_preset(Control.PRESET_CENTER)
        card.grow_horizontal = Control.GROW_DIRECTION_BOTH
        card.grow_vertical = Control.GROW_DIRECTION_BOTH
        night_hint_overlay.add_child(card)
        var v := VBoxContainer.new()
        v.add_theme_constant_override("separation", 8)
        v.alignment = BoxContainer.ALIGNMENT_CENTER
        card.add_child(v)

        var icc := CenterContainer.new()
        icc.add_child(_icon_circle(66, "moon", UiKit.GOLD))
        v.add_child(icc)
        var title := _rtl(_label("اولین شب در راه است", 19, UiKit.GOLD, font_black))
        title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        v.add_child(title)
        var msg := _rtl(_label("روزها برای خرید و ساختن‌اند. پنل «ساخت‌وساز» در بالا-راست صفحه است —\nبا لمس دکمهٔ ماهِ طلایی (پایین-راست) یا کلید B موج بعد شروع می‌شود.\nدر شب‌های بعد هم همان دکمه فعال است؛ این پیام دیگر تکرار نمی‌شود.",
                15, UiKit.TXT_SOFT, font_med))
        msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        msg.custom_minimum_size.x = 400
        v.add_child(msg)

        var acts := HBoxContainer.new()
        v.add_child(acts)
        var ok := UiKit.gold_button("فهمیدم", 15, 14, 54)
        ok.custom_minimum_size.x = 220
        ok.pressed.connect(func() -> void:
                night_hint_overlay.visible = false
                night_hint_ack.emit())
        var acc := CenterContainer.new()
        acc.add_child(ok)
        acts.add_child(acc)

        root.add_child(night_hint_overlay)

func show_night_hint() -> void:
        night_hint_overlay.visible = true
func night_hint_visible() -> bool:
        return night_hint_overlay != null and night_hint_overlay.visible

# ================= باخت (v15 مرجع) =================
func _build_gameover(root: Control) -> void:
        over_overlay = _overlay(Color(0.07, 0.016, 0.02, 0.9))
        var card := _card(16, UiKit.CARD_BORDER, 400, Vector2(24, 22))
        card.set_anchors_preset(Control.PRESET_CENTER)
        card.grow_horizontal = Control.GROW_DIRECTION_BOTH
        card.grow_vertical = Control.GROW_DIRECTION_BOTH
        over_overlay.add_child(card)
        var v := VBoxContainer.new()
        v.add_theme_constant_override("separation", 9)
        v.alignment = BoxContainer.ALIGNMENT_CENTER
        card.add_child(v)

        var tr := HBoxContainer.new()
        tr.alignment = BoxContainer.ALIGNMENT_CENTER
        tr.add_theme_constant_override("separation", 10)
        tr.add_child(_glyph("skull", 34, Color("#ff8d7a")))
        var h1 := _rtl(_label("باختی!", 29, UiKit.GOLD, font_black))
        tr.add_child(h1)
        v.add_child(tr)

        over_subtitle = _rtl(_label("", 14, UiKit.SUB, font_semi))
        over_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        v.add_child(over_subtitle)
        over_stats = _rtl(_label("", 13, UiKit.SUB, font_med))
        over_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        v.add_child(over_stats)

        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 10)
        row.alignment = BoxContainer.ALIGNMENT_CENTER
        row.custom_minimum_size.y = 8
        v.add_child(row)
        var retry := UiKit.gold_button("تلاش دوباره", 15, 12, 50)
        retry.pressed.connect(func() -> void:
                over_overlay.visible = false
                restart_pressed.emit())
        row.add_child(retry)
        var menu_btn := UiKit.sec_button("منوی اصلی", 14, 11, 50)
        menu_btn.pressed.connect(func() -> void:
                over_overlay.visible = false
                menu_requested.emit())
        row.add_child(menu_btn)

        root.add_child(over_overlay)

# ================= پیروزی فصل ۱ (v19 مرجع — نسخهٔ ساده‌شدهٔ وفادار) =================
func _build_victory(root: Control) -> void:
        win_overlay = _overlay(Color(0.02, 0.05, 0.03, 0.92))
        var card := _card(20, UiKit.CARD_BORDER, 520, Vector2(20, 18))
        card.set_anchors_preset(Control.PRESET_CENTER)
        card.grow_horizontal = Control.GROW_DIRECTION_BOTH
        card.grow_vertical = Control.GROW_DIRECTION_BOTH
        win_overlay.add_child(card)
        var v := VBoxContainer.new()
        v.add_theme_constant_override("separation", 9)
        v.alignment = BoxContainer.ALIGNMENT_CENTER
        card.add_child(v)

        # مدال طلایی
        var medal := PanelContainer.new()
        var msb := StyleBoxFlat.new()
        msb.bg_color = Color("#f0b53c")
        msb.set_corner_radius_all(54)
        msb.border_color = Color("#fff3cf")
        msb.set_border_width_all(3)
        medal.add_theme_stylebox_override("panel", msb)
        medal.custom_minimum_size = Vector2(108, 108)
        var mc := CenterContainer.new()
        mc.add_child(_glyph("trophy", 56, Color("#7c4a08"), 1.15))
        medal.add_child(mc)
        var mwrap := CenterContainer.new()
        mwrap.add_child(medal)
        v.add_child(mwrap)

        var title := _rtl(_label("پیروزی!", 40, UiKit.GOLD, font_black))
        title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        v.add_child(title)

        # روبان
        var ribbon := PanelContainer.new()
        var rsb := StyleBoxFlat.new()
        rsb.bg_color = Color(0.478, 0.282, 0.039, 0.5)
        rsb.set_corner_radius_all(999)
        rsb.border_color = Color("#a8681c")
        rsb.set_border_width_all(1)
        rsb.content_margin_left = 18
        rsb.content_margin_right = 18
        rsb.content_margin_top = 6
        rsb.content_margin_bottom = 6
        ribbon.add_theme_stylebox_override("panel", rsb)
        ribbon.add_child(_rtl(_label("قهرمانِ ۶ شب — فصل اول پاک‌سازی شد", 14, Color("#e8d9b0"), font_bold)))
        var rwrap := CenterContainer.new()
        rwrap.add_child(ribbon)
        v.add_child(rwrap)

        # کارت‌های آمار
        var stats_row := HBoxContainer.new()
        stats_row.add_theme_constant_override("separation", 8)
        win_stat_nums = []
        win_stat_lbls = []
        var stat_defs := [["۰", "کشتار"], ["۰", "سکهٔ کل"], ["۰", "بهترین کمبو"]]
        for i in range(3):
                var cp := PanelContainer.new()
                var csb2 := StyleBoxFlat.new()
                csb2.bg_color = Color(0.102, 0.149, 0.29, 0.92)
                csb2.set_corner_radius_all(12)
                csb2.border_color = UiKit.CARD_BORDER
                csb2.set_border_width_all(1)
                csb2.content_margin_left = 10
                csb2.content_margin_right = 10
                csb2.content_margin_top = 8
                csb2.content_margin_bottom = 8
                cp.add_theme_stylebox_override("panel", csb2)
                cp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
                var cv := VBoxContainer.new()
                cv.add_theme_constant_override("separation", 1)
                var n := _rtl(_label(str(stat_defs[i][0]), 17, UiKit.GOLD, font_black))
                n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
                cv.add_child(n)
                var l := _rtl(_label(str(stat_defs[i][1]), 9, UiKit.TXT_DIM, font_semi))
                l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
                cv.add_child(l)
                cp.add_child(cv)
                win_stat_nums.append(n)
                win_stat_lbls.append(l)
                stats_row.add_child(cp)
        v.add_child(stats_row)

        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 10)
        row.alignment = BoxContainer.ALIGNMENT_CENTER
        row.custom_minimum_size.y = 8
        v.add_child(row)
        var again := UiKit.gold_button("بازی دوباره از شب اول", 15, 12, 50)
        again.pressed.connect(func() -> void:
                win_overlay.visible = false
                restart_pressed.emit())
        row.add_child(again)
        var menu_btn := UiKit.sec_button("منوی اصلی", 14, 11, 50)
        menu_btn.pressed.connect(func() -> void:
                win_overlay.visible = false
                menu_requested.emit())
        row.add_child(menu_btn)

        var next_line := _rtl(_label("سری دوم: «محاصره‌ی پناهگاه» — به‌زودی...", 11, UiKit.TXT_FAINT, font_med))
        next_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        v.add_child(next_line)

        root.add_child(win_overlay)

# ================= به‌روزرسانی (هم‌ارز updateHUD مرجع) =================
func update_hud(ratio: float, hp: int, max_hp: int, coins: int, wave_txt: String) -> void:
        hp_fill.anchor_right = clampf(ratio, 0.0, 1.0)
        hp_fill.color = Color("#2ee06b") if ratio > 0.5 else (Color("#f0b53a") if ratio > 0.25 else Color("#ef4d38"))
        hp_text.text = "%s/%s" % [Gfx.fa_num(hp), Gfx.fa_num(max_hp)]
        coins_label.text = Gfx.fa_num(coins)
        wave_label.text = wave_txt

func coin_target() -> Vector2:
        return coins_label.get_global_rect().get_center()

func announce(big: String, sub: String) -> void:
        ann_big.text = big
        ann_sub.text = sub
        _ann_card.visible = big != "" or sub != ""

func hide_announce() -> void:
        ann_big.text = ""
        ann_sub.text = ""
        _ann_card.visible = false

func toast() -> void:
        if _toast_tw != null and _toast_tw.is_valid():
                _toast_tw.kill()
        toast_panel.modulate.a = 1.0
        _toast_tw = create_tween()
        _toast_tw.tween_interval(1.3)
        _toast_tw.tween_property(toast_panel, "modulate:a", 0.0, 0.4)

func set_weapon(_txt: String) -> void:
        pass  # چیپ سلاح حذف شد (مطابق مرجع) — تعویض با کلید/تب فروشگاه

func show_menu(has_save: bool) -> void:
        menu_overlay.visible = true
        continue_btn.disabled = not has_save
        continue_sub.text = ("شبِ ذخیره‌شده: " + Gfx.fa_num(Economy.load_save_data().get("wave", 0))
                if has_save else "سیوی نیست")
        hide_announce()
        set_menu_mode(true)

func hide_menu() -> void:
        menu_overlay.visible = false
        set_menu_mode(false)

## در حالت منو: HUD و کنترل‌های گیم‌پلی مخفی (CSS: #wrap.menu-mode ...)
func set_menu_mode(v: bool) -> void:
        for n in _topbar_nodes:
                n.visible = not v
        if v:
                arrows_box.visible = false

func show_pause(v: bool) -> void:
        pause_overlay.visible = v
        if pause_glyph != null:
                pause_glyph.kind = "play" if v else "pause"
                pause_glyph.queue_redraw()

func show_gameover(kills: int, max_combo: int, wave: int) -> void:
        over_overlay.visible = true
        over_subtitle.text = "تا مرحلهٔ %s دوام آوردی" % Gfx.fa_num(wave)
        over_stats.text = "کشتار: %s   •   بهترین کمبو: ×%s" % [Gfx.fa_num(kills), Gfx.fa_num(max_combo)]

func show_victory(kills: int, earned: int, max_combo: int, tur_kills: int, hp_left: int) -> void:
        win_overlay.visible = true
        var vals := [Gfx.fa_num(kills), Gfx.fa_num(earned), Gfx.fa_num(max_combo)]
        for i in range(3):
                win_stat_nums[i].text = str(vals[i])

func hide_overlays() -> void:
        over_overlay.visible = false
        win_overlay.visible = false
        pause_overlay.visible = false
        menu_overlay.visible = false
        settings_overlay.visible = false
        about_overlay.visible = false
        confirm_overlay.visible = false
        night_hint_overlay.visible = false
        set_menu_mode(false)

# ================= صدا =================
func _toggle_mute() -> void:
        var master := AudioServer.get_bus_index("Master")
        var muted := AudioServer.is_bus_mute(master)
        AudioServer.set_bus_mute(master, not muted)
        mute_glyph.kind = "sound_off" if not muted else "sound_on"
        mute_glyph.queue_redraw()

# ================= تفکیک PC/لمسی =================
func _apply_input_mode() -> void:
        arrows_box.visible = false          # فقط در _process همگام می‌شود

## همگام‌سازی هر فریم: فلش‌ها فقط روی لمس، در گیم‌پلی، بدون رابط باز؛ رادیو فقط روز موج≥۴
func _process(_delta: float) -> void:
        if menu_overlay.visible:
                return
        var gameplay: bool = world != null and world.can_play() \
                and world.mode != "menu" and not world.paused
        var ui_blocked := shop_panel_open() or ped_dialog_open() \
                or pause_overlay.visible or confirm_overlay.visible \
                or night_hint_overlay.visible or settings_overlay.visible \
                or about_overlay.visible
        if world != null and world.bp_ui != null and world.bp_ui.panel_open():
                ui_blocked = true
        if world != null and world.radio != null and world.radio.panel_open():
                ui_blocked = true
        arrows_box.visible = touch_mode and gameplay and not ui_blocked
        # رادیو: روز، موج ≥۴، حل‌نشده (avail مرجع)
        var radio_avail: bool = gameplay and world.mode == "day" \
                and (world.wave >= 4 or int(world.economy.saved_wave) >= 4) \
                and not bool(world.economy.radio_done)
        radio_btn.visible = radio_avail and not ui_blocked

func shop_panel_open() -> bool:
        return world != null and world.shop != null and world.shop.panel_open()

func ped_dialog_open() -> bool:
        return world != null and world.shop != null and world.shop.ped_dialog_open()
