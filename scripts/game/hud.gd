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
# v0.3.0 — سیستم کنترل جدید: جوی‌استیک مجازی آنالوگ + دکمهٔ شلیک + پله‌ها؛
# سیگنال قدیمی move_changed (دکمه‌های چپ/راست) کامل حذف شد.
signal move_vec_changed(v: float)
signal fire_hold_changed(on: bool)
# v0.4.1 §2 — بردار جهتِ نشانه‌گیری از کشیدن انگشت روی دکمهٔ شلیک (Aim-on-Fire)
signal aim_vec_changed(dir: Vector2)
signal stair_requested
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
# v0.4.4 §3 — دکمهٔ «بعدی / رد کردن» نوار دیالوگ
signal dialogue_advance
# v0.3.5 §1 — سیگنال/دکمهٔ پناهگاه امن حذف شد (دستور حذف کامل خانهٔ امن)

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
# v0.3.5 §2 — قرص سلامتی آرش از نوار بالا حذف شد؛ نمایش سلامتی = نوار کوچک بالای سر شخصیت
var down_card: PanelContainer      # v0.3.2 بخش ۷ — بنر ازپاافتادگی + شمارش معکوس احیا
var down_sub: Label
var over_title: Label              # عنوان صفحهٔ باخت — دو نوع شکست جدا (بخش ۷)
var ann_big: Label
var ann_sub: Label
var continue_btn: TextureButton        # v0.2.4 — دکمهٔ تصویری شیت (TexBtn)
var continue_sub: Label
var version_label: Label
var toast_panel: PanelContainer
var mute_btn: Button
var mute_glyph: UiKit.Glyph
var joystick: GameJoystick
var btn_fire: Button
var btn_stair: Button
var _stair_avail := false
# v0.3.5 §1 — btn_shelter/shelter_banner حذف شدند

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
var backpack_btn: UiKit.TexBtn        # v0.2.4 — آیکون کوله از شیت
var shop_top_btn: UiKit.TexBtn          # v0.2.4 — دکمهٔ فروشگاه نوار بالا (سبد خرید)
var pause_tex_btn: UiKit.TexBtn         # v0.2.4 — توقف/ادامه با آیکون شیت
# v0.4.2 §2 — دکمهٔ «شب شود» (ماه) از پایین-راست به نوار بالا منتقل شد؛
# چهارمین عضو گروه بالا-چپ، دقیقاً ۵۲×۵۲ و با همان فاصلهٔ ۸px سه دکمهٔ دیگر
var night_btn: UiKit.TexBtn
var fire_glyph: UiKit.Glyph             # v0.3.2 بخش ۴ — آیکون نشانه‌گیر دکمهٔ دایره‌ای شلیک
var fire_aim_dot: FireAimDot            # v0.4.1 §2 — نشانگر جهت نشانه‌گیری داخل حلقهٔ دکمهٔ شلیک
# v0.4.1 §2 — وضعیت لمسِ دکمهٔ شلیک؛ ایندکس لمسِ دکمه کاملاً جدا از جوی‌استیک چپ
# نگه داشته می‌شود (touch_focus گودو رویداد هر انگشت را به کنترل خودش می‌رساند)
var _fire_touch_idx := -1               # ایندکس لمسِ فعال روی BtnFire (−۱ = هیچ)
var _fire_mouse_active := false         # جلسهٔ ماوس دسکتاپ (پشتیبان تست)
var _fire_origin := Vector2.ZERO        # نقطهٔ شروع لمس (مختصات داخل دکمه)
var _fire_aim_vec := Vector2.ZERO       # آخرین بردار emit‌شده (لبهٔ کف مرده)
const FIRE_AIM_R := 50.0                # شعاع کامل نشانه‌گیری با کشیدن انگشت
const FIRE_AIM_DEAD := 8.0              # کف مردهٔ کوچک (px) — لمسِ ساکن = جهت خنثی
var radio_btn: Button

# ---------- v0.4.4 §3 — نوار دیالوگ پایین صفحه (کارت گوینده + نام + متن RTL) ----------
var dlg_bar: PanelContainer
var dlg_card_frame: PanelContainer
var dlg_card: TextureRect
var dlg_neutral: Control
var dlg_name: Label
var dlg_text: RichTextLabel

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

## ارتقای خودکار به حالت لمس وقتی رویداد لمس «واقعی» رسید (لپ‌تاپ لمس‌دار)
## v0.3.4 §5 — رفع باگ دسکتاپ: رویداد لمسِ شبیه‌سازی‌شده از ماوس (emulate_touch_from_mouse)
## دیگر حالت لمس را فعال نمی‌کند — فقط دستگاه لمس واقعی (device ≥ ۰) یا موبایل؛
## قبلاً اولین کلیک ماوس روی دسکتاپ کل جریان را لمسی می‌کرد، کلیک = تأیید نصب
## از کار می‌افتاد و جوی‌استیک/شلیک بی‌جا ظاهر می‌شدند.
func _input(ev: InputEvent) -> void:
        if ev is InputEventScreenTouch and ev.pressed and not touch_mode and int(ev.device) >= 0:
                touch_mode = true
                _apply_input_mode()
                set_process_input(false)

## v0.2.7 بخش ۱۰ — دکمهٔ برگشت موبایل در منوی توقف = ادامهٔ بازی
## (این لایه ALWAYS است؛ حتی وقتی دنیا برای مودال متوقف است پاسخ می‌دهد؛
## برای سایر پنجره‌ها خودِ پنجره برگشت را می‌گیرد — رادیو/کوله/دستفروش)
func _unhandled_input(ev: InputEvent) -> void:
        if ev.is_action_pressed("ui_cancel") and pause_overlay != null and pause_overlay.visible:
                pause_pressed.emit()
                get_viewport().set_input_as_handled()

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

        # گروه راست — v0.4.3 §3 — بازطراحی کامل نوار وضعیت: سه قرصِ پراکندهٔ
        # «مرحله / جون برج / سکه» + دکمهٔ فروشگاهِ جدا → «یک» نوار نئونِ پیوستهٔ
        # هم‌خانوادهٔ دکمه‌های آبی بازی (بدنهٔ سرمه‌ای #0a1636 + رینگ آبی #0f86f0 +
        # خط بیرونی تیره — همان لایه‌های icon_frame_style). نام HudRight حفظ شد
        # (پروب ui به مسیر TopBar/HudRight وابسته است)؛ فقط نوع گره از HBox
        # به PanelContainer (قاب نئون) تغییر کرد و بچه‌ها داخل StatusRow نشستند.
        var right_group := PanelContainer.new()
        right_group.name = "HudRight"
        var bar_sb := StyleBoxFlat.new()
        bar_sb.bg_color = Color("#0a1636")
        bar_sb.set_corner_radius_all(14)
        bar_sb.border_color = Color("#0f86f0")          # رینگ آبی نئون — هم‌خانوادهٔ دکمه‌ها
        bar_sb.set_border_width_all(2)
        bar_sb.shadow_color = Color(0, 0, 0, 0.5)
        bar_sb.shadow_size = 6
        bar_sb.content_margin_left = 10
        bar_sb.content_margin_right = 7
        bar_sb.content_margin_top = 4
        bar_sb.content_margin_bottom = 4
        right_group.add_theme_stylebox_override("panel", bar_sb)
        right_group.set_anchors_preset(Control.PRESET_TOP_RIGHT)
        right_group.grow_horizontal = Control.GROW_DIRECTION_BEGIN
        right_group.offset_right = -14
        right_group.offset_top = 0
        right_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
        topbar.add_child(right_group)

        var bar_box := HBoxContainer.new()
        bar_box.name = "StatusRow"
        bar_box.add_theme_constant_override("separation", 9)
        bar_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
        right_group.add_child(bar_box)

        # نشان قرمز مرحله — جمجمه + «مرحلهٔ n» (RTL: جمجمه راست، متن چپ)
        var wave_badge := PanelContainer.new()
        wave_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
        wave_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        var wsb := StyleBoxFlat.new()
        wsb.bg_color = Color("#7e1f14")
        wsb.border_color = Color("#e0503c")
        wsb.set_border_width_all(1)
        wsb.set_corner_radius_all(11)
        wsb.content_margin_left = 9
        wsb.content_margin_right = 9
        wsb.content_margin_top = 5
        wsb.content_margin_bottom = 5
        wave_badge.add_theme_stylebox_override("panel", wsb)
        var wave_box := HBoxContainer.new()
        wave_box.layout_direction = Control.LAYOUT_DIRECTION_RTL
        wave_box.add_theme_constant_override("separation", 6)
        wave_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
        wave_box.add_child(_glyph("skull", 16, Color("#ffd9cf")))
        wave_label = _rtl(_label("مرحله ۱", 14, Color("#ffece6"), font_bold))
        wave_box.add_child(wave_label)
        wave_badge.add_child(wave_box)
        bar_box.add_child(wave_badge)

        # v0.3.5 §2 — قرص سلامتی آرش از نوار بالا حذف شد (دستور: نوار باید بالای سر
 # شخصیت باشد — در PlayerArash._draw رسم می‌شود و با آرش/دوربین حرکت می‌کند)

        # جون برج — v0.4.3 §3 — قلب + نوار سبز + متن؛ مستقیم روی بدنهٔ نوار نئون
        var hp_box := HBoxContainer.new()
        hp_box.layout_direction = Control.LAYOUT_DIRECTION_RTL
        hp_box.add_theme_constant_override("separation", 6)
        hp_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
        hp_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        hp_box.add_child(_glyph("heart", 16, UiKit.HEART_RED))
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
        bar_box.add_child(hp_box)

        # نشان طلایی سکه — v0.4.3 §3 — پس‌زمینهٔ طلایی پرکنتراست + عدد سرمه‌ای (INK)؛
        # گلیف سکه داخل چیپ تیرهٔ کوچک تا روی طلایی بخواند
        var coin_badge := PanelContainer.new()
        coin_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
        coin_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        var csb := StyleBoxFlat.new()
        csb.bg_color = UiKit.GOLD
        csb.border_color = Color("#8a5a12")
        csb.set_border_width_all(1)
        csb.set_corner_radius_all(11)
        csb.content_margin_left = 8
        csb.content_margin_right = 8
        csb.content_margin_top = 4
        csb.content_margin_bottom = 4
        coin_badge.add_theme_stylebox_override("panel", csb)
        var coin_box := HBoxContainer.new()
        coin_box.layout_direction = Control.LAYOUT_DIRECTION_RTL
        coin_box.add_theme_constant_override("separation", 6)
        coin_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
        # v0.4.4 §4 — بیضی تیرهٔ پشت آیکون سکه حذف شد؛ گلیف سکه مستقیم روی نشان طلایی
        # (رنگ تیره تا روی بدنهٔ طلایی بخواند)
        coin_box.add_child(_glyph("coin", 15, Color("#3a2504")))
        # عدد سکه — v0.4.4 §4: طلایی روشن با outline تیرهٔ نازک (بدون قرص تیره)
        coins_label = _rtl(_label("۰", 16, Color("#ffe9a8"), font_black))
        coins_label.add_theme_constant_override("outline_size", 4)
        coins_label.add_theme_color_override("font_outline_color", Color(0.10, 0.06, 0.02, 0.92))
        coins_label.custom_minimum_size.x = 40
        coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        coin_box.add_child(coins_label)
        coin_badge.add_child(coin_box)
        bar_box.add_child(coin_badge)

        # دکمهٔ فروشگاه/ساخت‌وساز — انتهای راست نوار؛ v0.4.3 §4: آیکون تازهٔ
        # آبی‌نئون «آچار و چکش» (icon_shop_build.png) جای سبد خرید قدیمی؛
        # ۵۲×۵۲ محدودهٔ لمس مناسب انگشت (v0.3.2 بخش ۲) حفظ شد
        # v0.4.4 §4 — تک‌دکمهٔ ساخت‌وساز: آیکون آچاروچکشِ درون نوار و دکمهٔ متنی
        # «ساخت‌وساز» هر دو حذف شدند؛ تنها icon_shop_build.png زیرِ لبهٔ نوار بالا
        shop_top_btn = UiKit.icon_tex_button("icon_shop_build.png", 52, "ShopTopBtn")
        shop_top_btn.tooltip_text = "فروشگاه و ساخت‌وساز (B)"
        shop_top_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
        shop_top_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
        shop_top_btn.offset_right = -14
        shop_top_btn.offset_top = 78
        shop_top_btn.pressed.connect(func() -> void:
                if world != null and world.shop != null:
                        world.audio.click()
                        world.shop.toggle_from_key())
        topbar.add_child(shop_top_btn)

        # گروه چپ (لبهٔ چپ فیزیکی، LTR تا لنگر قرینه نشود) — v0.2.6 بند ۸:
        # [کوله‌پشتی] [صدا] [توقف] — همه ۴۶×۴۶، فاصلهٔ ۸ یکسان؛ دکمهٔ فروشگاه به سمت راست منتقل شد
        var left_group := HBoxContainer.new()
        left_group.name = "HudLeft"
        left_group.add_theme_constant_override("separation", 8)
        left_group.alignment = BoxContainer.ALIGNMENT_BEGIN
        left_group.set_anchors_preset(Control.PRESET_TOP_LEFT)
        left_group.offset_left = 14
        left_group.offset_top = 0
        left_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
        topbar.add_child(left_group)

        # دکمهٔ آیکونی کوله‌پشتی — آیکون شیت (v0.3.2 بخش ۲: ۵۲×۵۲ لمس‌پذیر)
        backpack_btn = UiKit.icon_tex_button("icon_backpack.png", 52, "BackpackBtn")
        backpack_btn.tooltip_text = "کوله‌پشتی"
        backpack_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        backpack_btn.pressed.connect(func() -> void: backpack_pressed.emit())
        left_group.add_child(backpack_btn)

        # صدا — گلیف برداری داخل قاب هم‌سبکِ آیکون‌های شیت (۵۲×۵۲ لمس‌پذیر)
        # v0.4.2 §1 — بازسازی لایه‌های رینگ نشان‌های شیت: خط بیرونی تیره → رینگ آبی
        # → خط درخشش داخلی + بدنهٔ تیره (Panel درونی) — قاب یکسان با کوله/توقف/شب
        mute_btn = UiKit.icon_button(52, 12, false)
        mute_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        mute_btn.add_theme_stylebox_override("normal", UiKit.icon_frame_style())
        mute_btn.add_theme_stylebox_override("hover", UiKit.icon_frame_style())
        var mp := UiKit.icon_frame_style()
        mp.bg_color = Color("#0b6bc4")
        mute_btn.add_theme_stylebox_override("pressed", mp)
        var sheen := Panel.new()
        sheen.name = "FrameInner"
        sheen.set_anchors_preset(Control.PRESET_FULL_RECT)
        sheen.offset_left = 6
        sheen.offset_top = 6
        sheen.offset_right = -6
        sheen.offset_bottom = -6
        sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
        sheen.add_theme_stylebox_override("panel", UiKit.icon_frame_inner_style())
        mute_btn.add_child(sheen)
        mute_glyph = _glyph("sound_on", 26, Color("#eaf2ff"))
        mute_btn.add_child(UiKit.centered(mute_glyph))
        mute_btn.pressed.connect(_toggle_mute)
        left_group.add_child(mute_btn)

        # توقف — آیکون شیت؛ هنگام توقف به آیکون «شروع» تبدیل می‌شود (۵۲×۵۲ لمس‌پذیر)
        pause_tex_btn = UiKit.icon_tex_button("icon_pause.png", 52, "PauseTopBtn")
        pause_tex_btn.tooltip_text = "توقف بازی (P)"
        pause_tex_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        pause_tex_btn.pressed.connect(func() -> void: pause_pressed.emit())
        left_group.add_child(pause_tex_btn)

        # v0.4.2 §2 — دکمهٔ «شب شود» (ماه) — از پایین-راست (کنار دکمهٔ شلیک) به
        # نوار بالا منتقل شد تا پایین-راست فقط برای دکمهٔ شلیک خلوت بماند.
        # عضو چهارم گروه بالا-چپ: ۵۲×۵۲، فاصلهٔ ۸، سیگنال night_pressed که
        # world از قبل به _on_night_pressed وصل کرده است (v0.4.2: مسیر قدیمی
        # shop.night_requested حذف شد). نمایانی/مخفی‌اش در _process همگام می‌شود.
        night_btn = UiKit.icon_tex_button("icon_night.png", 52, "BpNight")
        night_btn.tooltip_text = "شب شود — شروع موج بعد"
        night_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        night_btn.visible = false
        night_btn.pressed.connect(func() -> void:
                world.audio.click()
                night_pressed.emit())
        left_group.add_child(night_btn)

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
        # v0.3.1 بخش ۱۷.۶ — کادر پیام از «مرکز ساختمان» (که درِ برج و شخصیت‌ها را
        # می‌پوشاند) به زیر نوار وضعیتِ بالای صفحه منتقل شد: فقط آسمان را می‌گیرد،
        # با رزولوشن‌های مختلف جابه‌جا نمی‌شود (لنگر مرکز-بالا) و هرگز روی جوی‌استیک/
        # دکمهٔ شلیک/زیرنویس نمی‌نشیند. هر پیام قبلی قبل از نمایش بعدی پاک می‌شود
        # (announce تکی است — چند کادر هم‌زمان ساختنی نیست).
        ann_card.offset_top = 46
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

        # ---------- v0.3.2 بخش ۷ — بنر ازپاافتادگی آرش + شمارش معکوس احیا ----------
        # زیر کادر پیام، مرکز-بالا؛ روی شخصیت/در برج/جوی‌استیک نمی‌نشیند؛
        # با پایان احیا یا شکست پنهان می‌شود
        down_card = PanelContainer.new()
        down_card.name = "PlayerDownCard"
        var dsb := StyleBoxFlat.new()
        dsb.bg_color = Color(0.24, 0.05, 0.05, 0.93)
        dsb.set_corner_radius_all(14)
        dsb.border_color = Color(0.95, 0.42, 0.36, 0.85)
        dsb.set_border_width_all(2)
        dsb.content_margin_left = 18
        dsb.content_margin_right = 18
        dsb.content_margin_top = 9
        dsb.content_margin_bottom = 9
        dsb.shadow_color = Color(0, 0, 0, 0.5)
        dsb.shadow_size = 10
        down_card.add_theme_stylebox_override("panel", dsb)
        down_card.set_anchors_preset(Control.PRESET_CENTER_TOP)
        down_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
        down_card.offset_top = 112
        down_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
        down_card.visible = false
        var dv := VBoxContainer.new()
        dv.add_theme_constant_override("separation", 2)
        dv.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var down_big := _rtl(_label("آرش از پا افتاد!", 17, Color("#ffb3ab"), font_black))
        down_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        down_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
        dv.add_child(down_big)
        down_sub = _rtl(_label("", 12, Color("#ffe3de"), font_semi))
        down_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        down_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
        dv.add_child(down_sub)
        down_card.add_child(dv)
        root.add_child(down_card)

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

        # ---------- v0.3.0 — کنترل‌های لمسی جدید (بازسازی کنترل حرکت) ----------
        # جوی‌استیک مجازی پایین-چپ (آنالوگ، چندلمسی) — جایگزین کامل دکمه‌های چپ/راست
        # v0.3.4 §6 — حاشیهٔ مناسب از لبهٔ صفحه + فاصله از ناحیهٔ زیرنویس
        joystick = GameJoystick.new()
        root.add_child(joystick)
        # v0.3.9 — جوی‌استیک به اولِ ترتیب بچه‌های root منتقل می‌شود (زیرترین ترتیب
        # رسم/ورودی) تا به هیچ‌وجه نتواند ورودی دکمه‌های بالا-چپ (BackpackBtn/
        # mute_btn/PauseTopBtn/RadioBtn) را بگیرد؛ جای خودش هم دیگر کاملاً
        # پایین-چپ است (anchor/offset در GameJoystick._ready صریح قفل شده‌اند —
        # دیگر اینجا هیچ آفستی بازنویسی نمی‌شود که مستطیل لمس را به بالا بکشد).
        root.move_child(joystick, 0)
        joystick.visible = false
        joystick.move_vec_changed.connect(func(v: float) -> void: move_vec_changed.emit(v))

        # ---------- v0.3.2 بخش ۴ — دکمهٔ شلیک دایره‌ای شوتر (پایین-راست) ----------
        # دایرهٔ کامل ۱۰۸×۱۰۸ با آیکون نشانه‌گیر؛ محدودهٔ لمس بزرگ برای شست؛
        # بازخورد تصویری فشار: پس‌زمینه روشن + آیکون سفید؛ نگه‌داشتن = شلیک پیوسته
        # (سلاح خودکار) / تک‌شلیک (نیمه‌خودکار — منطق در world.gd)
        btn_fire = Button.new()
        btn_fire.name = "BtnFire"
        btn_fire.text = ""
        btn_fire.focus_mode = Control.FOCUS_NONE
        btn_fire.custom_minimum_size = Vector2(108, 108)
        btn_fire.modulate.a = 0.94
        var fsb := StyleBoxFlat.new()
        fsb.bg_color = Color(0.086, 0.129, 0.243, 0.94)
        fsb.set_corner_radius_all(54)                      # دایرهٔ کامل
        fsb.border_color = Color(1.0, 0.784, 0.353, 0.9)
        fsb.set_border_width_all(3)
        fsb.shadow_color = Color(0, 0, 0, 0.45)
        fsb.shadow_size = 8
        btn_fire.add_theme_stylebox_override("normal", fsb)
        var fh := fsb.duplicate()
        fh.bg_color = Color(0.13, 0.19, 0.36, 0.96)
        fh.border_color = Color("#ffd873")
        btn_fire.add_theme_stylebox_override("hover", fh)
        var fp := fsb.duplicate()
        fp.bg_color = Color(0.17, 0.24, 0.45, 0.98)
        fp.border_color = Color("#fff2c8")
        fp.set_border_width_all(4)
        btn_fire.add_theme_stylebox_override("pressed", fp)
        btn_fire.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
        fire_glyph = _glyph("crosshair", 48, UiKit.GOLD, 1.15)
        fire_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
        btn_fire.add_child(UiKit.centered(fire_glyph))
        # v0.4.1 §2 — نشانگر جهت نشانه‌گیری داخل حلقهٔ دکمه (روی آیکون رسم می‌شود)
        fire_aim_dot = FireAimDot.new()
        btn_fire.add_child(fire_aim_dot)
        btn_fire.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
        btn_fire.grow_vertical = Control.GROW_DIRECTION_BEGIN
        btn_fire.grow_horizontal = Control.GROW_DIRECTION_BEGIN
        btn_fire.offset_right = -16.0
        btn_fire.offset_bottom = -78.0
        btn_fire.visible = false
        btn_fire.button_down.connect(func() -> void:
                fire_glyph.col = Color("#ffffff")
                fire_glyph.queue_redraw()
                fire_hold_changed.emit(true))
        btn_fire.button_up.connect(func() -> void:
                fire_glyph.col = UiKit.GOLD
                fire_glyph.queue_redraw()
                fire_hold_changed.emit(false))
        # v0.4.1 §2 — ورودی خام لمس/درگ روی دکمه = Aim-on-Fire (کشیدن انگشت =
        # نشانه‌گیری زندهٔ بالا/پایین/چپ/راست؛ ماوس هم برای تست دسکتاپ پشتیبانی می‌شود)
        btn_fire.gui_input.connect(_on_fire_gui_input)
        root.add_child(btn_fire)

        # دکمهٔ پله‌ها — فقط وقتی آرش در زون درِ پله‌ها/دریچهٔ بام است (توسط World)
        btn_stair = UiKit.sec_button(TFTD.STAIR_MSG_UP, 15, 14)
        btn_stair.name = "BtnStair"
        btn_stair.custom_minimum_size = Vector2(190, 46)
        btn_stair.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
        btn_stair.grow_vertical = Control.GROW_DIRECTION_BEGIN
        btn_stair.grow_horizontal = Control.GROW_DIRECTION_BOTH
        btn_stair.offset_bottom = -96.0
        btn_stair.visible = false
        btn_stair.pressed.connect(func() -> void: stair_requested.emit())
        root.add_child(btn_stair)

        # v0.3.5 §1 — دکمه/بنر پناهگاه حذف شد (حذف کامل خانهٔ امن)

        _build_menu(_over_root)
        _build_pause(_over_root)
        _build_settings(_over_root)
        _build_about(_over_root)
        _build_confirm(_over_root)
        _build_night_hint(_over_root)
        _build_gameover(_over_root)
        _build_victory(_over_root)
        _build_dialogue_bar()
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
        btns.name = "MenuBtns"
        btns.add_theme_constant_override("separation", 12)
        col.add_child(btns)

        # ---------- v0.2.4 — دکمه‌های تصویری شیت کاربر (متن حک‌شده، بدون Label) ----------
        # «شروع داستان» — دکمهٔ اصلی
        # v0.4.0 §2 — SHRINK_CENTER: کنترل دکمه به عرضِ «خود تصویر» جمع می‌شود؛
        # قبلاً VBoxContainer دکمه را تا عرض ستون (۴۲۳px) می‌کشید در حالی که تصویر
        # مرئی ~۳۲۸px است — نوار لمسی نامرئی ~۴۷px کنار هر دکمه، لمسِ «پس‌زمینه» را
        # به شروع بازی تبدیل می‌کرد (گزارش کاربر). موقعیت تصویر مرئی هم‌چون قبل مرکز است.
        var start_btn := UiKit.tex_button("btn_start_story.png", 96, "BtnStart")
        start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        start_btn.pressed.connect(func() -> void: start_pressed.emit())
        btns.add_child(start_btn)

        # «ادامه‌ی بازی» — نمایان ولی غیرفعال بدون سیو (مثل مرجع)
        continue_btn = UiKit.tex_button("btn_continue.png", 96, "BtnContinue")
        continue_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        continue_sub = _rtl(_label("سیوی نیست", 12, Color("#9fc3a8"), font_semi))
        continue_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        continue_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
        continue_btn.pressed.connect(func() -> void: continue_pressed.emit())
        btns.add_child(continue_btn)
        btns.add_child(continue_sub)

        # ردیف کوچک: تنظیمات + درباره + خروج — هم‌ارتفاع، حفظ نسبت تصویر
        var row := HBoxContainer.new()
        row.alignment = BoxContainer.ALIGNMENT_CENTER
        row.add_theme_constant_override("separation", 10)
        btns.add_child(row)
        var set_btn := UiKit.tex_button("btn_settings.png", 40, "BtnSettings")
        set_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        set_btn.pressed.connect(func() -> void: _open_settings("menu"))
        row.add_child(set_btn)
        var about_btn := UiKit.tex_button("btn_about.png", 40, "BtnAbout")
        about_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        about_btn.pressed.connect(func() -> void: _open_about("menu"))
        row.add_child(about_btn)
        var exit_btn := UiKit.tex_button("btn_exit.png", 40, "BtnExit")
        exit_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        exit_btn.pressed.connect(func() -> void:
                ask_confirm("خروج از بازی؟", "پیشرفتِ ذخیره‌شده حفظ می‌شود و دفعهٔ بعد می‌توانی ادامه بدهی.", false,
                        func() -> void: exit_requested.emit()))
        row.add_child(exit_btn)

        root.add_child(menu_overlay)

        # v0.2.6 بند ۳ — پیل «سازنده» از منوی اصلی حذف شد (دربارهٔ بازی فقط با دکمهٔ خودش)

        # پایین-راست: چیپ نسخه (#ver42 مرجع) — فقط در منو
        var ver := _label("v0.4.1 — Godot 4", 10, Color(0.627, 0.686, 0.804, 0.55), font_semi)
        ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
        ver.grow_horizontal = Control.GROW_DIRECTION_BEGIN
        ver.grow_vertical = Control.GROW_DIRECTION_BEGIN
        ver.offset_right = -12
        ver.offset_bottom = -14
        ver.mouse_filter = Control.MOUSE_FILTER_IGNORE
        menu_overlay.add_child(ver)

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

        # ---------- v0.2.4 — دکمه‌های تصویری شیت کاربر (متن حک‌شده) ----------
        # v0.2.6 بند ۴ — منوی توقف خلوت شد: «دربارهٔ بازی» و «شروع دوباره» حذف؛
        # تمرکز فقط روی ادامهٔ بازی و تنظیمات ضروری (ذخیره و خروج باقی می‌ماند)
        var resume := UiKit.tex_button("btn_continue.png", 64, "PauseResume")
        resume.pressed.connect(func() -> void: pause_pressed.emit())
        v.add_child(resume)

        var grid := HBoxContainer.new()
        grid.alignment = BoxContainer.ALIGNMENT_CENTER
        grid.add_theme_constant_override("separation", 10)
        v.add_child(grid)

        var pset := UiKit.tex_button("btn_settings.png", 52, "PauseSettings")
        pset.pressed.connect(func() -> void: _open_settings("pause"))
        grid.add_child(pset)

        var save_exit := UiKit.tex_button("btn_save.png", 52, "PauseSaveExit")
        save_exit.pressed.connect(func() -> void:
                show_pause(false)
                save_exit_pressed.emit())
        grid.add_child(save_exit)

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

        # v0.3.7 §1 — «نمایش دکمه‌های کنترل (جوی‌استیک و شلیک)» — تنظیم ذخیره‌شدنی:
        # دکمهٔ دایره‌ای شلیک + جوی‌استیک حرکت هرگز از صفحه حذف نمی‌شوند؛ روی دسکتاپ
        # هم با این کلید قابل فعال‌سازی است (پیش‌فرض روشن — درخواست بازیکن محترم است)
        var row_ctrl := _settings_row("crosshair", "نمایش دکمه‌های کنترل (جوی‌استیک و شلیک)")
        var sw_ctrl := _make_toggle(GameConfig.touch_controls_on)
        sw_ctrl.toggled.connect(func(on: bool) -> void:
                GameConfig.touch_controls_on = on
                GameConfig.save_cfg())
        row_ctrl.get_meta("slot").add_child(sw_ctrl)
        grid.add_child(row_ctrl)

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
        acts.alignment = BoxContainer.ALIGNMENT_CENTER
        v.add_child(acts)
        # v0.2.4 — دکمهٔ تصویری «بازگشت»
        var back := UiKit.tex_button("btn_back.png", 52, "SettingsBack")
        back.pressed.connect(_close_settings)
        acts.add_child(back)
        # v0.2.6 بند ۵ — دکمهٔ «پاک‌کردن سیو» از تنظیمات حذف شد.
        # توجه: فقط دکمه حذف شده؛ هیچ فایل یا اطلاعاتی از ذخیرهٔ بازی پاک نمی‌شود
        # و مسیر ذخیره‌سازی عادی (ذخیره/ادامهٔ بازی) دست‌نخورده باقی است.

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

# ================= v0.4.1 §2 — Aim-on-Fire: نشانه‌گیری با کشیدن انگشت روی دکمهٔ شلیک =================
## قبلاً BtnFire فقط button_down/button_up داشت (نگه‌داشتن = شلیک روی قفلِ خودکارِ
## زامبی و بازیکن نمی‌توانست نشانه را بالا/پایین ببرد — گزارش کاربر). حالا درگِ خام
## لمس روی همان دکمه بردار جهت (بالا/پایین/چپ/راست) می‌سازد:
##  · ایندکس لمسِ دکمه جدا از جوی‌استیک چپ نگه داشته می‌شود (touch_focus گودو)
##  · شعاع ۵۰px + کف مردهٔ ۸px؛ بردار با طول ≤۱ emit می‌شود
##  · رها کردن = fire_hold_changed(false) + aim_vec_changed(Vector2.ZERO)
##  · رویدادهای شبیه‌سازی‌شده (device=−۱) نادیده — همان مرز v0.4.0 §1 جوی‌استیک
##  · ماوس دسکتاپ هم پشتیبانی می‌شود (تست با ماوس)
func _on_fire_gui_input(ev: InputEvent) -> void:
        if ev.device == InputEvent.DEVICE_ID_EMULATION:
                return
        if ev is InputEventScreenTouch:
                if ev.pressed:
                        if _fire_touch_idx == -1:
                                _fire_touch_idx = ev.index
                                _fire_origin = ev.position
                                _fire_aim_vec = Vector2.ZERO
                                _fire_start_hold()
                elif ev.index == _fire_touch_idx:
                        _fire_release()
                # v0.4.1 — accept_event روی خودِ کنترل (Control.accept_event) — از
                # متد Hud صدا زده می‌شود چون اینجا به سیگنال gui_input وصلیم؛
                # مانع نشتِ لمسِ دکمه به مسیر نشانه‌گیریِ صحنه در world.gd
                btn_fire.accept_event()
        elif ev is InputEventScreenDrag and ev.index == _fire_touch_idx:
                _fire_update_drag(ev.position)
                btn_fire.accept_event()
        elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
                # پشتیبان دسکتاپ — emulate_touch_from_mouse رویداد لمسیِ شبیه‌سازی‌شده
                # هم می‌سازد که در گارد بالا نادیده می‌شود؛ فقط ماوسِ واقعی این‌جا می‌آید
                if ev.pressed and _fire_touch_idx == -1:
                        _fire_touch_idx = 255
                        _fire_mouse_active = true
                        _fire_origin = ev.position
                        _fire_aim_vec = Vector2.ZERO
                        _fire_start_hold()
                elif not ev.pressed and _fire_mouse_active:
                        _fire_release()
        elif ev is InputEventMouseMotion and _fire_mouse_active:
                _fire_update_drag(ev.position)

func _fire_start_hold() -> void:
        fire_glyph.col = Color("#ffffff")
        fire_glyph.queue_redraw()
        fire_hold_changed.emit(true)

func _fire_update_drag(pos: Vector2) -> void:
        var d := pos - _fire_origin
        var len_ := d.length()
        if len_ > FIRE_AIM_R:
                d = d / len_ * FIRE_AIM_R
        fire_aim_dot.set_dir(d / FIRE_AIM_R)          # بازخورد بصری داخل حلقه
        if len_ > FIRE_AIM_DEAD:
                _fire_aim_vec = d / FIRE_AIM_R         # بردار جهت (طول ≤ ۱)
        elif _fire_aim_vec != Vector2.ZERO:
                _fire_aim_vec = Vector2.ZERO           # بازگشت داخل کف مرده = خنثی
        aim_vec_changed.emit(_fire_aim_vec)

func _fire_release() -> void:
        if _fire_touch_idx == -1:
                return                                 # نشستِ فعالی نیست — بی‌اثر
        _fire_touch_idx = -1
        _fire_mouse_active = false
        _fire_aim_vec = Vector2.ZERO
        fire_aim_dot.set_dir(Vector2.ZERO)
        fire_glyph.col = UiKit.GOLD
        fire_glyph.queue_redraw()
        fire_hold_changed.emit(false)
        aim_vec_changed.emit(Vector2.ZERO)

## نشانگر دایره‌ای کوچک داخل حلقهٔ BtnFire — حین درگ به سمت جهت نشانه می‌لغزد
## تا بازیکن بازخورد بصری واضحی از جهت هدف داشته باشد (فرزند تمام‌صفحهٔ BtnFire)
class FireAimDot extends Control:
        var dir := Vector2.ZERO

        func _init() -> void:
                mouse_filter = Control.MOUSE_FILTER_IGNORE
                set_anchors_preset(Control.PRESET_FULL_RECT)

        func set_dir(d: Vector2) -> void:
                dir = d
                queue_redraw()

        func _draw() -> void:
                if dir.length_squared() < 0.0004:
                        return
                var c := size / 2.0
                var p := c + dir * 32.0
                draw_line(c, p, Color(1.0, 0.85, 0.45, 0.30), 2.0, true)
                draw_circle(p, 5.5, Color("#ffd873"))
                draw_arc(p, 5.5, 0, TAU, 16, Color("#8a6a1a"), 1.3, true)

## کلید روشن/خاموش — بازطراحی کامل v0.2.6 بند ۵ (سبک هم‌سو با دکمه‌های بازی):
##  · قرصِ شیشه‌ای با قاب دوخطی: روشن = سبزِ برج با لبهٔ طلایی، خاموش = سرمه‌ای با لبهٔ فولادی
##  · دستهٔ گردِ گرادیانی + برق مشخصه + سایهٔ نرم — نشانگر دقیقاً وسط سر و تهِ قرص
##  · انیمیشن کوتاه و روانِ جابه‌جایی دسته (۰٫۱۴ ثانیه)
##  · اندازهٔ یکنواخت ۵۶×۳۰ برای همهٔ کلیدها؛ حالت روشن/خاموش کاملاً تفکیک‌پذیر
class ToggleSwitch extends Control:
        signal toggled(on: bool)
        var on := true
        var _knob_x := 0.0          # موقعیت فعلی دسته (انیمیشن‌شده)
        var _blend := 1.0           # v0.4.1 §1 — ۰=خاموش، ۱=روشن؛ رنگ‌ها بین دو حالت لرپ می‌شوند
        var _tw: Tween
        # v0.3.6 §8 — ضد دوبار‌تغییر: روی دستگاه لمسی گودو بعد از InputEventScreenTouch
        # یک InputEventMouseButton شبیه‌سازی‌شدهٔ «در همان فریم» هم می‌فرستد؛ با هر دو
        # رویداد، کلید دو بار toggle می‌شد و «با اولین لمس کار نمی‌کرد» (گزارش کاربر)
        var _last_touch_frame := -1
        const W := 56.0
        const H := 30.0
        const PAD := 5.0

        func _init(v := true) -> void:
                on = v
                custom_minimum_size = Vector2(W, H)
                size = custom_minimum_size
                _knob_x = _target_x()
                _blend = 1.0 if on else 0.0

        func _target_x() -> float:
                # RTL: روشن = دسته نزدیک لبهٔ چپ (مثل کلیدهای فارسی)
                return PAD + (H - PAD * 2.0) / 2.0 if on else W - PAD - (H - PAD * 2.0) / 2.0

        func _flip() -> void:
                on = not on
                _animate()
                toggled.emit(on)

        func _gui_input(ev: InputEvent) -> void:
            # v0.4.0 §3 — رویداد شبیه‌سازی‌شده (device = −۱) نادیده: روی اندروید ماوسِ
            # شبیه‌سازی‌شده «قبل از» لمس واقعی می‌رسد و با گارد هم‌فریم قبلی دوبار-flip
            # می‌شد (خالصِ صفر = به‌نظر کاربر کلید کار نمی‌کند). حالا فقط رویداد واقعی
            # (لمس اندروید یا ماوس دسکتاپ) یک بار تغییر می‌دهد.
            if ev.device == InputEvent.DEVICE_ID_EMULATION:
                return
            if ev is InputEventScreenTouch:
                if ev.pressed:
                    _last_touch_frame = Engine.get_process_frames()
                    _flip()
                accept_event()
            elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
                # رویداد موسِ شبیه‌سازی‌شدهٔ همان لمس — نادیده (یک بار پردازش شد)
                if _last_touch_frame == Engine.get_process_frames():
                    return
                _flip()
                accept_event()

        func _animate() -> void:
                if _tw != null and _tw.is_valid():
                        _tw.kill()
                # v0.3.6 §8 — انیمیشن حتی حین مکث مودال جریان دارد (تنظیمات داخل
                # منوی توقف باز می‌شود؛ تویینِ پیش‌فرضِ متوقف‌شدنی دسته را می‌خواباند)
                # v0.4.1 §1 — tween_method روی setter: در هر فریمِ انیمیشن (۰٫۱۴ ثانیه)
                # _set_knob_x/_set_blend صدا زده می‌شود که queue_redraw می‌زنند؛
                # قبلاً فقط پراپرتی تغییر می‌کرد و هیچ دوباره‌رسمی در حین انیمیشن رخ
                # نمی‌داد (دسته و رنگ کلید «یک‌دفعه‌ای» عوض می‌شد — گزارش کاربر)
                var from_x := _knob_x
                var from_b := _blend
                var to_b := 1.0 if on else 0.0
                _tw = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT) \
                        .set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
                _tw.tween_method(_set_knob_x, from_x, _target_x(), 0.14)
                _tw.parallel().tween_method(_set_blend, from_b, to_b, 0.14)

        ## v0.4.1 §1 — ستترهای کمکی: علاوه بر تغییر مقدار، دوباره‌رسم هر فریم
        func _set_knob_x(val: float) -> void:
                _knob_x = val
                queue_redraw()

        func _set_blend(val: float) -> void:
                _blend = val
                queue_redraw()

        func _draw() -> void:
                var cy := size.y / 2.0
                var r := (H - PAD * 2.0) / 2.0
                # v0.4.1 §1 — همهٔ رنگ‌ها با _blend بین روشن/خاموش لرپ می‌شوند تا
                # گذر رنگ هم‌گام با حرکت دسته نرم و پیوسته باشد
                var t := _blend
                # بدنهٔ قرص — گرادیان عمودیِ ملایم + قاب دوخطی
                var body_a := Color("#2a3c6e").lerp(Color("#3ec46b"), t)
                var body_b := Color("#141d3c").lerp(Color("#1e7a42"), t)
                var sb := StyleBoxFlat.new()
                sb.bg_color = body_a.lerp(body_b, 0.5)
                sb.set_corner_radius_all(H / 2.0)
                sb.border_color = Color("#5b79c4").lerp(Color("#ffd873"), t)
                sb.set_border_width_all(2)
                sb.border_color.a = lerpf(0.75, 0.9, t)
                sb.shadow_color = Color(0, 0, 0, 0.45)
                sb.shadow_size = 4
                sb.shadow_offset = Vector2(0, 2)
                draw_style_box(sb, Rect2(Vector2.ZERO, size))
                # نوار برق شیشه‌ای بالای قرص — حس هم‌سبکی با دکمه‌های آبی
                var gloss := Color(1, 1, 1, lerpf(0.10, 0.16, t))
                var gr := H / 2.0 - 4.0
                draw_rect(Rect2(4.0, 3.0, size.x - 8.0, gr), gloss)
                # نشانگر حالت: دو خط کوچک داخل بدنه — محو شدن نرم بین دو حالت
                if t > 0.01:
                        draw_circle(Vector2(size.x - PAD - r, cy), 2.2, Color("#eafff0", t))
                        draw_circle(Vector2(size.x - PAD - r - 6.0, cy), 2.2, Color("#eafff0", 0.55 * t))
                if t < 0.99:
                        draw_circle(Vector2(PAD + r, cy), 2.2, Color("#9fb2dd", 0.5 * (1.0 - t)))
                        draw_circle(Vector2(PAD + r + 6.0, cy), 2.2, Color("#9fb2dd", 0.28 * (1.0 - t)))
                # هالهٔ زیر دسته — روشن/خاموش کاملاً تفکیک‌پذیر
                var halo := Color(0.12, 0.16, 0.3, 0.4).lerp(Color(0.35, 0.95, 0.55, 0.35), t)
                draw_circle(Vector2(_knob_x, cy), r + 1.5, halo)
                # دستهٔ گرادیانی با سایه و برق
                draw_circle(Vector2(_knob_x, cy + 1.2), r - 0.5, Color(0, 0, 0, 0.4))
                draw_circle(Vector2(_knob_x, cy), r - 1.0, Color("#c2cede").lerp(Color("#f2f6ff"), t))
                draw_circle(Vector2(_knob_x, cy - r * 0.34), r * 0.55, Color(1, 1, 1, 0.5))
                draw_arc(Vector2(_knob_x, cy), r - 1.0, 0, TAU, 20,
                        Color("#485a7d").lerp(Color("#b98a1e"), t), 1.2, true)

## بلندی صدا — بازطراحی هم‌سبک با کلیدهای جدید v0.2.6 (ارتفاع یکسان، جهت LTR مثل HTML)
## v0.3.6 §8 — لمس واقعی: کشیدن انگشت = InputEventScreenDrag (قبلاً نادیده گرفته
## می‌شد و اسلایدر «گیر می‌کرد»)؛ رویداد موسِ شبیه‌سازی‌شدهٔ همان لمس هم نادیده است
class VolSlider extends Control:
        signal changed(v: float)
        var value := 50.0
        var _drag := false
        var _last_touch_frame := -1
        func _init(v := 50.0) -> void:
                value = v
                custom_minimum_size = Vector2(150, 30)
                size = custom_minimum_size
        func _gui_input(ev: InputEvent) -> void:
            # v0.4.0 §3 — مرز رویدادهای شبیه‌سازی‌شده (توضیح در ToggleSwitch)
            if ev.device == InputEvent.DEVICE_ID_EMULATION:
                return
            if ev is InputEventScreenTouch:
                _last_touch_frame = Engine.get_process_frames()
                _drag = ev.pressed
                if ev.pressed:
                    _set_from_x(ev.position.x)
                accept_event()
            elif ev is InputEventScreenDrag:
                _set_from_x(ev.position.x)
                accept_event()
            elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
                if ev.pressed and _last_touch_frame == Engine.get_process_frames():
                    return          # موسِ شبیه‌سازی‌شدهٔ همان لمس — نادیده
                _drag = ev.pressed
                if ev.pressed:
                    _set_from_x(ev.position.x)
                    accept_event()
            elif ev is InputEventMouseMotion and _drag:
                _set_from_x(ev.position.x)
                accept_event()
        func _set_from_x(x: float) -> void:
                value = clampf(x / maxf(1.0, size.x) * 100.0, 0, 100)
                queue_redraw()
                changed.emit(value)
        func _draw() -> void:
                var cy := size.y / 2
                # ریل فرورفته با قاب — هم‌سبک کلیدها
                var rail := StyleBoxFlat.new()
                rail.bg_color = Color("#141d3c")
                rail.set_corner_radius_all(7)
                rail.border_color = Color("#5b79c4")
                rail.set_border_width_all(1)
                draw_style_box(rail, Rect2(0, cy - 6, size.x, 12))
                draw_rect(Rect2(3, cy - 3.5, (size.x - 6) * value / 100.0, 7), Color("#f0b53c"))
                draw_circle(Vector2(size.x * value / 100.0, cy), 9.5, Color("#ffe9a8"))
                draw_arc(Vector2(size.x * value / 100.0, cy), 9.5, 0, TAU, 16, Color("#b98a1e"), 1.4, true)
                draw_circle(Vector2(size.x * value / 100.0, cy - 3.0), 3.6, Color(1, 1, 1, 0.55))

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
        acts.alignment = BoxContainer.ALIGNMENT_CENTER
        v.add_child(acts)
        # v0.2.4 — دکمهٔ تصویری «بازگشت»
        var back := UiKit.tex_button("btn_back.png", 52, "AboutBack")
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
        # v0.3.4 §7 — رفع باگ: دکمهٔ «بله» هیچ‌جا وصل نبود و اورلی باز می‌ماند
        confirm_yes.pressed.connect(_on_confirm_yes)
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

## v0.3.4 §7 — اجرای callback «بله» + بستن اورلی (قبلاً دکمه وصل نبود و اورلی گیر می‌کرد)
func _on_confirm_yes() -> void:
        confirm_overlay.visible = false
        if _confirm_yes.is_valid():
                var cb := _confirm_yes
                _confirm_yes = Callable()
                cb.call()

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
        over_title = h1                      # v0.3.2 بخش ۷ — عنوان بین دو نوع شکست عوض می‌شود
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
        # v0.2.4 — دکمه‌های تصویری شیت
        var retry := UiKit.tex_button("btn_restart.png", 54, "OverRetry")
        retry.pressed.connect(func() -> void:
                over_overlay.visible = false
                restart_pressed.emit())
        row.add_child(retry)
        var menu_btn := UiKit.tex_button("btn_back.png", 54, "OverMenu")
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
        # v0.2.4 — دکمه‌های تصویری شیت
        var again := UiKit.tex_button("btn_restart.png", 54, "WinAgain")
        again.pressed.connect(func() -> void:
                win_overlay.visible = false
                restart_pressed.emit())
        row.add_child(again)
        var menu_btn := UiKit.tex_button("btn_back.png", 54, "WinMenu")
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

## v0.3.5 §2 — قرص سلامتی آرش حذف شد؛ این تابع دیگر رابطی به‌روز نمی‌کند
## (سلامتی روی نوار بالای سر شخصیت در PlayerArash._draw نمایش داده می‌شود)
func update_player_hp(_hp: float, _mx: float) -> void:
        pass

## v0.3.2 بخش ۷ — بنر ازپاافتادگی: نمایش/پنهان‌سازی
func show_player_down(on: bool, total: float) -> void:
        if down_card == null:
                return
        down_card.visible = on
        if on:
                update_player_down(total)

## v0.3.2 بخش ۷ — شمارش معکوس زندهٔ احیا (هر فریم از World)
func update_player_down(left: float) -> void:
        if down_sub == null or not down_card.visible:
                return
        var ms := maxi(0, int(round(left * 10.0)))
        down_sub.text = "احیا با آیتم درمان از کوله • %s٫%s ثانیه" % [
                Gfx.fa_num(ms / 10), Gfx.fa_num(ms % 10)]

func coin_target() -> Vector2:
        return coins_label.get_global_rect().get_center()

## v0.3.0 — پرامپت پله‌ها (توسط World در هر فریم به‌روز می‌شود)
func set_stair_prompt(on: bool, label: String) -> void:
        _stair_avail = on
        if label != "":
                btn_stair.text = label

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
        # v0.2.4 — دکمهٔ تصویری ادامه: حالت غیرفعالِ ظریف
        continue_btn.disabled = not has_save
        continue_btn.set_enabled(has_save)
        continue_sub.text = ("شبِ ذخیره‌شده: " + Gfx.fa_num(Economy.load_save_data().get("wave", 0))
                if has_save else "سیوی نیست")
        continue_sub.visible = has_save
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
                # v0.4.0 §1 — اگر انگشتی روی جوی‌استیک مانده، وضعیتِ نگه‌داشتن پاک شود
                joystick.reset()
                # v0.4.1 §2 — نشستِ درگِ نشانه‌گیریِ دکمهٔ شلیک هم پاک شود
                _fire_release()
                joystick.visible = false
                btn_fire.visible = false
                btn_stair.visible = false

func show_pause(v: bool) -> void:
        pause_overlay.visible = v
        # v0.2.4 — آیکون توقف/شروع از شیت کاربر
        if pause_tex_btn != null:
                pause_tex_btn.texture_normal = UiKit.btn_tex("icon_play.png" if v else "icon_pause.png")

func show_gameover(kills: int, max_combo: int, wave: int) -> void:
        over_overlay.visible = true
        # v0.3.2 بخش ۷ — عنوان استاندارد = تخریب ساختمان
        if over_title != null:
                over_title.text = "باختی!"
        over_subtitle.text = "تا مرحلهٔ %s دوام آوردی" % Gfx.fa_num(wave)
        over_stats.text = "کشتار: %s   •   بهترین کمبو: ×%s" % [Gfx.fa_num(kills), Gfx.fa_num(max_combo)]

## v0.3.2 بخش ۷ — شکست جداگانهٔ «از دست رفتن آرش» (بدون تخریب ساختمان)
func show_gameover_arash(kills: int, max_combo: int, wave: int) -> void:
        over_overlay.visible = true
        if over_title != null:
                over_title.text = "آرش از پا افتاد!"
        over_subtitle.text = "کسی از دفاع برج نماند — تا مرحلهٔ %s" % Gfx.fa_num(wave)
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
        # v0.3.4 §7 — همگام‌سازی کامل وضعیت توقف: آیکون نوار بالا هم به pause برمی‌گردد
        if pause_tex_btn != null:
                pause_tex_btn.texture_normal = UiKit.btn_tex("icon_pause.png")

# ================= صدا =================
func _toggle_mute() -> void:
        var master := AudioServer.get_bus_index("Master")
        var muted := AudioServer.is_bus_mute(master)
        AudioServer.set_bus_mute(master, not muted)
        mute_glyph.kind = "sound_off" if not muted else "sound_on"
        mute_glyph.queue_redraw()

# ================= تفکیک PC/لمسی =================
func _apply_input_mode() -> void:
        joystick.visible = false            # فقط در _process همگام می‌شود
        btn_fire.visible = false
        btn_stair.visible = false

## همگام‌سازی هر فریم: فلش‌ها فقط روی لمس، در گیم‌پلی، بدون رابط باز
## v0.3.4 §10 — رادیو: روزِ موج≥۴، یا شبِ موج≥۴ وقتی تصمیم شب ۳ «بررسی همان امشب» بوده
func _process(_delta: float) -> void:
        if menu_overlay.visible:
                return
        var gameplay: bool = world != null and world.can_play() \
                and world.mode != "menu" and not world.paused
        var ui_blocked := shop_panel_open() or ped_dialog_open() \
                or pause_overlay.visible or confirm_overlay.visible \
                or night_hint_overlay.visible or settings_overlay.visible \
                or about_overlay.visible
        # v0.4.4 §2/§3 — حین دیالوگ داستانی، کنترل‌های جوی‌استیک/شلیک موقتاً غیرفعال
        if world != null and world.story != null and world.story.busy():
                ui_blocked = true
        if world != null and world.bp_ui != null and world.bp_ui.panel_open():
                ui_blocked = true
        if world != null and world.radio != null and world.radio.panel_open():
                ui_blocked = true
        # v0.3.0 — کنترل‌های لمسی: جوی‌استیک/شلیک در گیم‌پلی بدون رابط باز؛
        # دکمهٔ پله‌ها مستقل از touch_mode است (دسکتاپ هم دارد — با کلید F)
        # v0.3.7 §1 — «نمایش دکمه‌های کنترل»: علاوه بر دستگاه لمسی، با تنظیم
        # ذخیره‌شدنی GameConfig.touch_controls_on روی هر پلتفرمی فعال می‌ماند تا
        # جوی‌استیک و دکمهٔ شلیک از صفحه حذف نشوند (گزارش کاربر)
        var touch_ui := (touch_mode or GameConfig.touch_controls_on) and gameplay and not ui_blocked
        # v0.4.0 §1 — رفتن از «نمایان» به «مخفی» (توقف/فروشگاه/کوله/دیالوگ): وضعیت
        # نگه‌داشتنِ جوی‌استیک باید پاک شود؛ کنترلِ مخفی رویداد رهاییِ انگشت را هرگز
        # نمی‌گیرد و پس از بازگشت به بازی، آراش با آخرین سرعت خودش راه می‌رفت.
        if joystick.visible and not touch_ui:
                joystick.reset()
        # v0.4.1 §2 — مخفی‌شدن دکمهٔ شلیک (توقف/فروشگاه/کوله/دیالوگ): نشستِ درگِ
        # نشانه‌گیری پاک شود؛ کنترلِ مخفی رویداد رهاییِ انگشت را هرگز نمی‌گیرد و
        # بدون این ریست، بردارِ نشانه‌گیریِ کهنه پس از بازگشت به بازی می‌ماند
        if btn_fire.visible and not touch_ui:
                _fire_release()
        joystick.visible = touch_ui
        btn_fire.visible = touch_ui
        btn_stair.visible = _stair_avail and gameplay and not ui_blocked
        # v0.4.4 §1/§2 — رادیو فقط در بازهٔ داستانیِ معما دیده می‌شود (بعد از خط ۰۷۳
        # تا حل ۱۰۴٫۵) — نه قبل از رسیدن داستان به آن و نه بعد از حل شدن
        var radio_mode: bool = world.mode == "day" or \
                (world.mode == "playing" and str(world.economy.d1_choice) == "probe")
        var radio_avail: bool = gameplay and radio_mode \
                and world.story != null and world.story.radio_puzzle_active()
        radio_btn.visible = radio_avail and not ui_blocked
        # v0.4.4 §4 — دکمهٔ ساخت‌وساز تنها وقتی مخفی که پنل خودش باز است (جای هم نمی‌گیرند)
        if shop_top_btn != null:
                shop_top_btn.visible = gameplay and not ui_blocked \
                        and not (world != null and world.shop != null and world.shop.is_panel_visible())
        # v0.4.2 §2 — دکمهٔ «شب شود» در نوار بالا: فقط روز، بدون گذار شب،
        # بدون هیچ رابط باز (فروشگاه باز/دستفروش/پیام آموزشی شب/توقف/کوله/رادیو)
        # — همان شرط قبلی دکمهٔ شناور پایین-راست در shop_ui
        night_btn.visible = gameplay and world.mode == "day" \
                and not world.going_night and not ui_blocked

func shop_panel_open() -> bool:
        return world != null and world.shop != null and world.shop.panel_open()

func ped_dialog_open() -> bool:
        return world != null and world.shop != null and world.shop.ped_dialog_open()

# ================= v0.4.4 §3 — نوار دیالوگ پایین صفحه =================
## چیدمان (دستور کاربر): HBoxContainer با separation=۱۲ و حاشیهٔ داخلی ۱۲ بالا/پایین
## و ۱۶ چپ/راست تا هیچ عکس و متنی روی هم نیفتد:
##   · سمت راست (RTL): قاب مربعی ثابت ۸۴×۸۴ (custom_minimum_size + clip_contents)
##     برای کارت عکس گوینده — TextureRect با STRETCH_KEEP_ASPECT_CENTERED
##   · وسط/چپ: VBox (SIZE_EXPAND_FILL) = نام گوینده با رنگ متمایز + متن راست‌چین
##     (RTL + AUTOWRAP_WORD_SMART)
##   · دکمهٔ کوچک «بعدی / رد کردن» در گوشهٔ بیرونی نوار (انتهای چپ)
## حین دیالوگ داستانی جوی‌استیک/شلیک مخفی می‌شوند (hud._process — ui_blocked)
func _build_dialogue_bar() -> void:
        dlg_bar = PanelContainer.new()
        dlg_bar.name = "DialogueBar"
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color("#0a1636")                     # هم‌خانوادهٔ نوار نئون بالا
        sb.set_corner_radius_all(16)
        sb.border_color = Color("#0f86f0")
        sb.set_border_width_all(2)
        sb.shadow_color = Color(0, 0, 0, 0.55)
        sb.shadow_size = 10
        sb.content_margin_left = 16
        sb.content_margin_right = 16
        sb.content_margin_top = 12
        sb.content_margin_bottom = 12
        dlg_bar.add_theme_stylebox_override("panel", sb)
        dlg_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
        dlg_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
        dlg_bar.offset_left = 12
        dlg_bar.offset_right = -12
        dlg_bar.offset_bottom = -10
        dlg_bar.visible = false
        add_child(dlg_bar)

        var row := HBoxContainer.new()
        row.name = "DlgRow"
        row.layout_direction = Control.LAYOUT_DIRECTION_RTL   # اولین فرزند = سمت راست
        row.add_theme_constant_override("separation", 12)
        dlg_bar.add_child(row)

        # کارت عکس گوینده — مربع ثابت ۸۴×۸۴ با بریدن لبه‌ها
        dlg_card_frame = PanelContainer.new()
        dlg_card_frame.name = "DlgCardFrame"
        dlg_card_frame.clip_contents = true
        var fsb := StyleBoxFlat.new()
        fsb.bg_color = Color("#08122a")
        fsb.set_corner_radius_all(12)
        fsb.border_color = Color("#3d5aa8")
        fsb.set_border_width_all(1)
        fsb.set_content_margin_all(2)
        dlg_card_frame.add_theme_stylebox_override("panel", fsb)
        dlg_card_frame.custom_minimum_size = Vector2(84, 84)
        dlg_card_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        row.add_child(dlg_card_frame)
        dlg_card = TextureRect.new()
        dlg_card.name = "DlgCardTex"
        dlg_card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        dlg_card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        dlg_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
        dlg_card.visible = false
        dlg_card_frame.add_child(dlg_card)
        # قاب خنثی تا وقتی پرترهٔ اختصاصی گوینده موجود نیست (دستور: قاب/آیکون خنثی تمیز)
        dlg_neutral = DlgNeutral.new()
        dlg_neutral.set_anchors_preset(Control.PRESET_FULL_RECT)
        dlg_neutral.mouse_filter = Control.MOUSE_FILTER_IGNORE
        dlg_card_frame.add_child(dlg_neutral)

        # نام گوینده + متن دیالوگ — راست‌چین با شکست واژه‌ای
        var v := VBoxContainer.new()
        v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        v.add_theme_constant_override("separation", 3)
        row.add_child(v)
        dlg_name = _rtl(_label("", 14, Color("#eaf2ff"), font_black))
        v.add_child(dlg_name)
        dlg_text = RichTextLabel.new()
        dlg_text.name = "DlgText"
        dlg_text.bbcode_enabled = true
        dlg_text.scroll_active = false
        dlg_text.fit_content = true
        dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        dlg_text.text_direction = Control.TEXT_DIRECTION_RTL
        dlg_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
        dlg_text.custom_minimum_size = Vector2(0, 40)
        dlg_text.add_theme_font_override("normal_font", font_bold)
        dlg_text.add_theme_font_override("bold_font", font_bold)
        dlg_text.add_theme_font_size_override("normal_font_size", 15)
        dlg_text.add_theme_font_size_override("bold_font_size", 15)
        dlg_text.add_theme_color_override("default_color", Color("#fdf7e3"))
        v.add_child(dlg_text)

        # دکمهٔ «بعدی / رد کردن» — گوشهٔ بیرونی (انتهای چپ در RTL) و کوچک
        var next_b := UiKit.sec_button("بعدی ›", 13, 10, 40)
        next_b.name = "DlgNext"
        next_b.custom_minimum_size = Vector2(84, 40)
        next_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        next_b.pressed.connect(func() -> void: dialogue_advance.emit())
        row.add_child(next_b)

## نمایش یک خط — who/name/color/card از DialogueData؛ کارت نبود → قاب خنثی
func dialogue_show(who: String, text: String, col: Color, card_path: String) -> void:
        if dlg_bar == null:
                return
        dlg_name.text = who
        dlg_name.add_theme_color_override("font_color", col.lightened(0.25))
        dlg_text.text = "[color=#fdf7e3]" + text.replace("[", "［").replace("]", "］") + "[/color]"
        if card_path != "" and ResourceLoader.exists(card_path):
                dlg_card.texture = load(card_path)
                dlg_card.visible = true
                dlg_neutral.visible = false
        else:
                dlg_card.texture = null
                dlg_card.visible = false
                dlg_neutral.visible = true
        dlg_bar.visible = true

func dialogue_hide() -> void:
        if dlg_bar != null:
                dlg_bar.visible = false

func dialogue_bar_visible() -> bool:
        return dlg_bar != null and dlg_bar.visible

## قاب خنثی تمیز — نیم‌تنهٔ سادهٔ هم‌رنگ رابط (بدون ادعای پرترهٔ شخصیت)
class DlgNeutral extends Control:
        func _draw() -> void:
                var cx := size.x / 2.0
                var cy := size.y / 2.0
                var c1 := Color(0.55, 0.62, 0.78, 0.55)
                var c2 := Color(0.55, 0.62, 0.78, 0.40)
                draw_circle(Vector2(cx, cy - size.y * 0.16), size.x * 0.18, c1)
                draw_colored_polygon(PackedVector2Array([
                        Vector2(cx - size.x * 0.33, cy + size.y * 0.40),
                        Vector2(cx - size.x * 0.24, cy + size.y * 0.06),
                        Vector2(cx + size.x * 0.24, cy + size.y * 0.06),
                        Vector2(cx + size.x * 0.33, cy + size.y * 0.40)]), c2)
