class_name UiKit
extends RefCounted
## ابزار مشترک رابط کاربری فاز ۲٫۱ — بازسازی استایل نسخهٔ HTML مرجع (v43)
## منبع هندسه و رنگ‌ها: بلوک <style> فایل مرجع (خطوط ۱۴..۱۰۴۳) — بدون ساخت تصویر جدید؛
## گرادیان‌ها با GradientTexture2D و آیکون‌ها با ترسیم برداری داخل Godot ساخته می‌شوند.

# ---------- پالت CSS مرجع ----------
const GOLD := Color("#ffd873")                 # طلایی متن/لبه‌های مهم
const GOLD_HOVER := Color("#ffe9a8")
const GOLD_DEEP := Color("#eda93c")            # انتهای گرادیان دکمهٔ اصلی
const INK := Color("#141a2e")                  # متن روی دکمهٔ طلایی
const RED := Color("#ff6a52")                  # واژهٔ «مرگ» در عنوان
const DANGER_TXT := Color("#ff9c8e")           # متن دکمهٔ خطرناک
const TXT := Color("#e8ecf5")
const TXT_SOFT := Color("#dbe5fa")
const TXT_DIM := Color("#9fb2dd")
const TXT_FAINT := Color("#7d88a8")
const SUB := Color("#b7c5e6")
const CARD_A := Color("#1d2b54")               # بالای گرادیان کارت m27
const CARD_B := Color("#0d1530")               # پایین کارت
const CARD_BORDER := Color("#4d6aa8")
const BTN_A := Color("#28355c")                # دکمهٔ ثانویه — بالا
const BTN_B := Color("#1a2546")                # دکمهٔ ثانویه — پایین
const BTN_BORDER := Color("#46609e")
const DANGER_A := Color("#2e1f33")
const DANGER_B := Color("#231727")
const DANGER_BORDER := Color("#7c4050")
const HUD_A := Color(0.078, 0.125, 0.259, 0.94)      # .hud-item بالا
const HUD_B := Color(0.039, 0.067, 0.149, 0.94)
const HUD_BORDER := Color("#3d548c")
const HUD_PAUSE_A := Color(0.204, 0.235, 0.337, 0.97)  # .hud-pause
const HUD_PAUSE_B := Color(0.102, 0.118, 0.188, 0.97)
const GOLD_BORDER := Color("#e8b54a")
const PANEL_A := Color("#1a2648")              # .panel
const PANEL_B := Color("#0c1329")
const BUILD_A := Color("#101a36")              # buildPanel
const BUILD_B := Color("#090f22")
const BUILD_BORDER := Color("#6f8fd4")         # قاب مرئی‌تر (v23)
const TILE_A := Color("#1a2850")               # .bp-tile
const TILE_B := Color("#0c142c")
const TILE_BORDER := Color("#46609e")
const TAB_A := Color("#0d1630")                # .bp-tab
const TAB_B := Color("#0a1024")
const TAB_BORDER := Color("#4d6cb4")
const CTA_A := Color("#f7cd4e")                # m23-primary
const CTA_B := Color("#c77e12")
const NIGHT_A := Color("#ffd873")              # bpNight
const NIGHT_B := Color("#f0b53c")
const BLUE_A := Color("#1d2c52")               # m23-cont
const BLUE_B := Color("#15203e")
const SMALL_A := Color("#1c2642")              # m23-small
const SMALL_B := Color("#0f162a")
const PED_A := Color("#160a2a")                # peddlerPanel
const PED_B := Color("#0c0918")
const PED_BORDER := Color("#6a52a0")
const PED_ITEM_A := Color("#1e1634")
const PED_ITEM_B := Color("#141024")
const PED_ITEM_BORDER := Color("#56427c")
const OVERLAY_DIM := Color(0.016, 0.027, 0.07, 0.8)   # .overlay
const PED_DIM := Color(0.016, 0.027, 0.063, 0.45)     # #peddlerBox
const GREEN_OK := Color("#7be389")
const BLUE_INFO := Color("#8fd6ff")
const PRICE_RED := Color("#e06a5a")
const HEART_RED := Color("#ff6d61")

static var _grad_cache := {}

# ============================================================
# دکمه‌های تصویری v0.2.4 — بخش ۱ درخواست کاربر
# شیت دکمهٔ کاربر: ۱۵ دکمهٔ افقی + ۸ آیکون مربعی (assets/images/ui)
#   · متن فارسی داخل تصاویر «حک شده» — روی آن‌ها Label نوشته نمی‌شود
#   · نسبت طول/عرض هر تصویر حفظ می‌شود (STRETCH_KEEP_ASPECT_CENTERED) —
#     دکمه کشیده/فشرده نمی‌شود؛ چون متن داخل تصویر است NinePatch هم به‌کار
#     نمی‌رود (کشیدگی وسط تصویر، متن را خراب می‌کرد)
#   · حالت hover/pressed/disabled با تغییرِ ظریفِ روشنایی/شفافیت ساخته می‌شود
# ============================================================
const BTN_DIR := "res://assets/images/ui/"
static var _btn_tex_cache := {}

static func btn_tex(file: String) -> Texture2D:
        var key := BTN_DIR + file
        if _btn_tex_cache.has(key):
                return _btn_tex_cache[key]
        var t: Texture2D = load(key)
        _btn_tex_cache[key] = t
        return t

## دکمهٔ تصویری افقی (متن حک‌شده) — ارتفاع داده‌شده، عرض = متناسب تصویر
static func tex_button(file: String, height: float, id := "") -> TexBtn:
        var b := TexBtn.new()
        if id != "":
                b.name = id
        var t: Texture2D = btn_tex(file)
        b.texture_normal = t
        b.ignore_texture_size = true
        b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
        var aspect := 3.4
        if t != null and t.get_width() > 0:
                aspect = float(t.get_width()) / float(t.get_height())
        b.custom_minimum_size = Vector2(ceilf(height * aspect), floorf(height))
        b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
        b.focus_mode = Control.FOCUS_NONE
        b._wire_states()
        return b

## دکمهٔ آیکون مربعی — برای کنترل‌های کوچک گیم‌پلی (نوار بالا/بستن پنجره‌ها)
## v0.4.2 §1 — پرکردن کامل کادر مربع: قبلاً STRETCH_KEEP_ASPECT_CENTERED بود و
## چون هنرِ شیت ~۱٫۰۹ نسبت‌دار است (۱۲۰۰×۱۰۹۶)، نشانِ آیکون ۵۲×۴۷٫۵ رسم می‌شد و
## «کوچک‌تر از قابِ برداری هم‌ردیف» دیده می‌شد (گزارش کاربر). با STRETCH_SCALE
## نشان دقیقاً side×side می‌شود و هر سه دکمهٔ بالا-چپ هم‌قاب و هم‌اندازه‌اند.
static func icon_tex_button(file: String, side: float, id := "") -> TexBtn:
        var b := tex_button(file, side, id)
        # مربع‌سازی کادر — هنر داخل کادر تا لبه پر می‌شود (نسبت نزدیک مربع است)
        b.custom_minimum_size = Vector2(side, side)
        b.stretch_mode = TextureButton.STRETCH_SCALE
        return b

## قاب هم‌سبک با آیکون‌های شیت — برای گلیف‌های برداری (مثل صدا) تا نوار بالا یکدست بماند
## v0.4.2 §1 — بازسازی لایه‌لایهٔ رینگ نشان‌های شیت (نمونه‌برداری پیکسلی از
## «icon_backpack.png» در زوم ×۵): خط بیرونی تیرهٔ ۲px → رینگ آبیِ #0f86f0 →
## (خط درخشش و بدنهٔ تیره با «sheen_panel» در محل استفاده اضافه می‌شود)
## شعاع ۱۲ هم‌ارز شعاع نشان‌های شیت در ۵۲px است.
static func icon_frame_style() -> StyleBoxFlat:
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color("#0f86f0")          # رینگ آبی — بیرونی‌ترین بدنه
        sb.set_corner_radius_all(12)
        sb.border_color = Color("#02071c")      # خط بیرونی تیرهٔ نشان‌ها
        sb.set_border_width_all(2)
        sb.shadow_color = Color(0, 0, 0, 0.45)
        sb.shadow_size = 5
        return sb

## بدنهٔ تیرهٔ داخلی + خط درخشش — تکمیل‌کنندهٔ icon_frame_style برای شبیه‌سازی
## کامل نشان‌های شیت؛ یک Panel با این استایل، داخل دکمه با حاشیهٔ ۶px می‌نشیند.
static func icon_frame_inner_style() -> StyleBoxFlat:
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color("#0a1636")          # بدنهٔ سرمهٔ تیره (وسط نشان)
        sb.set_corner_radius_all(8)
        sb.border_color = Color(0.42, 0.72, 1.0, 0.5)   # خط درخشش داخلی روشن
        sb.set_border_width_all(1)
        return sb

class TexBtn extends TextureButton:
        ## دکمهٔ تصویری با حالت‌های ظریف: hover روشن‌تر، pressed تیره‌تر، disabled کم‌رنگ
        var _base := Color(1, 1, 1, 1)
        var _disabled_tint := Color(0.62, 0.62, 0.66, 0.62)   # پیش‌فرض: خاکستری ملایم

        func _wire_states() -> void:
                mouse_entered.connect(func() -> void:
                        if not disabled:
                                self_modulate = Color(1.12, 1.12, 1.06, 1.0))
                mouse_exited.connect(func() -> void:
                        if not disabled:
                                self_modulate = _base)
                button_down.connect(func() -> void:
                        self_modulate = Color(0.82, 0.82, 0.88, 1.0))
                button_up.connect(func() -> void:
                        self_modulate = Color(1.12, 1.12, 1.06, 1.0) if is_hovered() else _base)

        ## حالت غیرفعال — ظریف و بدون «سیاه‌شدن»: رنگ دکمه حفظ و فقط کمی ته‌رنگ می‌گیرد.
        ## tint سفارشی برای دکمه‌های سبز خرید (بند ۶ v0.2.6): سبزِ قابل‌تشخیص، نه لکهٔ سیاه
        func set_enabled(v: bool, tint: Color = Color(0, 0, 0, 0)) -> void:
                disabled = not v
                if tint.a > 0.0:
                        _disabled_tint = tint
                if disabled:
                        self_modulate = _disabled_tint
                else:
                        self_modulate = _base

# ============================================================
# تم مشترک رابط — بخش ۱ درخواست v0.2.3
# یک Theme واحد برای همهٔ دکمه‌ها/برچسب‌ها؛ هر CanvasLayer ریشهٔ خودش را
# با apply_theme() ست می‌کند و دکمه‌ها فقط «variation» می‌گیرند.
# هیچ موقعیتِ دستیِ متن/آیکون در دکمه‌ها وجود ندارد؛ ترکیب آیکون+متن همیشه
# با HBoxContainer استانداردِ full-rect و چینش مرکزی ساخته می‌شود.
# ============================================================
static var _shared_theme: Theme = null
const ICON_TEXT_SEP := 10               # فاصلهٔ استاندارد آیکون از نوشته (دکمه‌های هم‌نوع)

static func shared_theme() -> Theme:
        if _shared_theme != null:
                return _shared_theme
        var th := Theme.new()
        # سلسله‌مراتب وزن فونت (بند ۴ v0.2.5): متن معمولی = Regular؛ برچسب = Medium؛
        # دکمه‌ها/عناوین = SemiBold/Bold/Black (هرجا لازم است صریحاً ست می‌شود)
        var f_semi: FontFile = load("res://assets/fonts/ttf/Vazirmatn-SemiBold.ttf")
        var f_bold: FontFile = load("res://assets/fonts/ttf/Vazirmatn-Bold.ttf")
        var f_reg: FontFile = load("res://assets/fonts/ttf/Vazirmatn-Regular.ttf")
        var f_med: FontFile = load("res://assets/fonts/ttf/Vazirmatn-Medium.ttf")
        th.default_font = f_reg
        th.default_font_size = 14
        th.set_font("font", "Label", f_med)
        th.set_font("normal_font", "RichTextLabel", f_med)
        th.set_font("bold_font", "RichTextLabel", f_bold)
        # ---------- دکمهٔ پایه (ثانویهٔ تیره) ----------
        _style_button(th, "Button", BTN_A, BTN_B, BTN_BORDER, 11, TXT_SOFT, Color.WHITE, 0.10, 0.16)
        # ---------- واریشن‌ها ----------
        _style_button(th, "BtnGold", CTA_A, CTA_B, Color(0, 0, 0, 0), 12, INK, INK, 0.10, 0.14)
        _style_button(th, "BtnDanger", DANGER_A, DANGER_B, DANGER_BORDER, 11, DANGER_TXT, Color("#ffb3ab"), 0.10, 0.16)
        _style_button(th, "BtnBlue", BLUE_A, BLUE_B, Color("#3f7a4c"), 18, Color("#eaf0ff"), Color("#eaf0ff"), 0.08, 0.12)
        _style_button(th, "BtnGhost", Color(0.086, 0.129, 0.243, 0.97), Color(0.086, 0.129, 0.243, 0.97),
                Color(0.47, 0.627, 1.0, 0.5), 15, Color("#e8ecf5"), Color("#e8ecf5"), 0.10, 0.16, true)
        _style_button(th, "BtnIconGold", Color(0.204, 0.235, 0.337, 0.97), Color(0.204, 0.235, 0.337, 0.97),
                Color("#e8b54a"), 15, Color("#e8ecf5"), Color("#e8ecf5"), 0.10, 0.15, true, 4)
        # برچسب پایه
        th.set_color("font_color", "Label", TXT)
        _shared_theme = th
        return th

## استایل کامل یک دکمه در تم — بدون سایهٔ سنگین؛ حاشیهٔ هم‌نوع یکسان
static func _style_button(th: Theme, variation: String, a: Color, b: Color, border: Color,
                radius: int, col: Color, hover_col: Color, lighten := 0.10, darken := 0.14,
                flat_border_on_hover := false, margin := 0) -> void:
        var mid := a.lerp(b, 0.5)
        var sb := StyleBoxFlat.new()
        sb.bg_color = mid
        sb.set_corner_radius_all(radius)
        if border.a > 0.01:
                sb.border_color = border
                sb.set_border_width_all(1 if variation == "BtnGhost" or variation == "BtnIconGold" else 2)
        sb.content_margin_left = 18 if margin == 0 else float(margin)
        sb.content_margin_right = 18 if margin == 0 else float(margin)
        sb.content_margin_top = 10 if margin == 0 else float(margin)
        sb.content_margin_bottom = 10 if margin == 0 else float(margin)
        var key := "Button" if variation == "Button" else variation
        th.set_stylebox("normal", key, sb)
        var h := sb.duplicate()
        h.bg_color = mid.lightened(lighten)
        if flat_border_on_hover:
                h.border_color = GOLD_BORDER
        elif border.a > 0.01:
                h.border_color = border.lightened(0.25)
        th.set_stylebox("hover", key, h)
        var p := sb.duplicate()
        p.bg_color = mid.darkened(darken)
        th.set_stylebox("pressed", key, p)
        var d := sb.duplicate()
        d.bg_color = Color(mid.r, mid.g, mid.b, 0.55)
        th.set_stylebox("disabled", key, d)
        th.set_color("font_color", key, col)
        th.set_color("font_hover_color", key, hover_col)
        th.set_color("font_pressed_color", key, col)
        th.set_color("font_disabled_color", key, Color(col.r, col.g, col.b, 0.45))
        th.set_font("font", key, load("res://assets/fonts/ttf/Vazirmatn-SemiBold.ttf"))

## اعمال تم مشترک روی ریشهٔ یک CanvasLayer/Control
static func apply_theme(root: Control) -> void:
        root.theme = shared_theme()

## دکمهٔ استاندارد با واریشن تم — متن مرکزی، RTL
static func themed_button(txt: String, variation := "Button", size := 15, min_h := 0.0) -> Button:
        var b := Button.new()
        b.text = txt
        b.theme_type_variation = variation
        b.text_direction = Control.TEXT_DIRECTION_RTL
        b.alignment = HORIZONTAL_ALIGNMENT_CENTER
        b.focus_mode = Control.FOCUS_NONE
        b.add_theme_font_size_override("font_size", size)
        if min_h > 0:
                b.custom_minimum_size.y = min_h
        return b

## دکمهٔ ترکیبی آیکون+نوشته — بخش ۱ درخواست v0.2.3:
##   · آیکون و نوشته یک گروه واحد داخل HBoxContainer استاندارد
##   · گروه دقیقاً وسط کادر؛ تراز عمودی یکسان (SHRINK_CENTER)
##   · فاصلهٔ آیکون-متن ثابت ICON_TEXT_SEP؛ چیدمان RTL (آیکون راستِ متن)
##   · هیچ موقعیت دستی‌ای تنظیم نمی‌شود
static func icon_text_button(txt: String, icon_kind: String, col: Color,
                size := 15, icon_px := 20.0, variation := "Button", min_h := 54.0) -> Button:
        var b := themed_button("", variation, size, min_h)
        var h := HBoxContainer.new()
        h.name = "Content"
        h.set_anchors_preset(Control.PRESET_FULL_RECT)
        h.offset_left = 12
        h.offset_right = -12
        h.offset_top = 8
        h.offset_bottom = -8
        h.alignment = BoxContainer.ALIGNMENT_CENTER
        h.add_theme_constant_override("separation", ICON_TEXT_SEP)
        h.mouse_filter = Control.MOUSE_FILTER_IGNORE
        # RTL — آیکون در سمت راستِ متن، مثل بقیهٔ دکمه‌های فارسی بازی
        h.layout_direction = Control.LAYOUT_DIRECTION_RTL
        var g := new_glyph(icon_kind, icon_px, col)
        g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        h.add_child(g)
        var l := label(txt, size, col)
        l.text_direction = Control.TEXT_DIRECTION_RTL
        l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        h.add_child(l)
        b.add_child(h)
        return b

## محتوا را داخل یک دکمه وسط‌چین می‌کند (برای آیکون‌های تنها)
static func centered(child: Control) -> CenterContainer:
        var c := CenterContainer.new()
        c.set_anchors_preset(Control.PRESET_FULL_RECT)
        c.mouse_filter = Control.MOUSE_FILTER_IGNORE
        c.add_child(child)
        return c

# ---------- گرادیان عمودی به‌صورت تکسچر (بدون فایل جدید) ----------
static func grad_tex(a: Color, b: Color) -> GradientTexture2D:
        var key := a.to_html() + ">" + b.to_html()
        if _grad_cache.has(key):
                return _grad_cache[key]
        var g := Gradient.new()
        g.colors = PackedColorArray([a, b])
        g.offsets = PackedFloat32Array([0.0, 1.0])
        var t := GradientTexture2D.new()
        t.gradient = g
        t.fill_from = Vector2(0, 0)
        t.fill_to = Vector2(0, 1)
        t.width = 8
        t.height = 64
        _grad_cache[key] = t
        return t

## پس‌زمینهٔ گرادیان نیمه‌شفاف — مثلا پردهٔ منوی اصلی مرجع
static func grad_rect(a: Color, b: Color, stops: Array = []) -> TextureRect:
        var g := Gradient.new()
        var cols := PackedColorArray([a, b])
        var offs := PackedFloat32Array([0.0, 1.0])
        if stops.size() > 0:
                cols = PackedColorArray()
                offs = PackedFloat32Array()
                for st in stops:
                        cols.append(st[1])
                        offs.append(float(st[0]))
        g.colors = cols
        g.offsets = offs
        var t := GradientTexture2D.new()
        t.gradient = g
        t.fill_from = Vector2(0, 0)
        t.fill_to = Vector2(0, 1)
        t.width = 16
        t.height = 256
        var tr := TextureRect.new()
        tr.texture = t
        tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
        return tr

# ---------- دکمه‌ها ----------
static func _btn() -> Button:
        var b := Button.new()
        b.text_direction = Control.TEXT_DIRECTION_RTL
        b.focus_mode = Control.FOCUS_NONE
        return b

## دکمهٔ طلایی اصلی (btn-main / m23-primary) — v0.2.3: از واریشن تم مشترک
static func gold_button(txt: String, size: int, radius := 12, min_h := 0.0) -> Button:
        var b := themed_button(txt, "BtnGold", size, min_h)
        return b

## دکمهٔ ثانویهٔ تیره (btn-sec / m27-btn) — v0.2.3: از واریشن تم مشترک
static func sec_button(txt: String, size: int, radius := 11, min_h := 0.0) -> Button:
        var b := themed_button(txt, "Button", size, min_h)
        return b

## دکمهٔ خطرناک (m27-danger) — v0.2.3: از واریشن تم مشترک
static func danger_button(txt: String, size: int, radius := 11, min_h := 0.0) -> Button:
        var b := themed_button(txt, "BtnDanger", size, min_h)
        return b

## دکمهٔ آیکونی HUD (ctl-btn) — v0.2.3: از واریشن تم؛ محتوا باید با UiKit.centered وسط باشد
static func icon_button(side: float, radius: float, gold_border := false) -> Button:
        var b := _btn()
        b.custom_minimum_size = Vector2(side, side)
        var sb: StyleBoxFlat = shared_theme().get_stylebox("normal", "BtnIconGold" if gold_border else "BtnGhost").duplicate()
        sb.set_corner_radius_all(int(radius))
        if gold_border:
                sb.set_border_width_all(2)
        b.add_theme_stylebox_override("normal", sb)
        var h: StyleBoxFlat = shared_theme().get_stylebox("hover", "BtnIconGold" if gold_border else "BtnGhost").duplicate()
        h.set_corner_radius_all(int(radius))
        b.add_theme_stylebox_override("hover", h)
        var p: StyleBoxFlat = shared_theme().get_stylebox("pressed", "BtnIconGold" if gold_border else "BtnGhost").duplicate()
        p.set_corner_radius_all(int(radius))
        b.add_theme_stylebox_override("pressed", p)
        return b

static func _apply_grad_states(b: Button, a: Color, bb: Color, radius: int,
                border: Color, bw: int, lighten := 0.10, darken := 0.14) -> void:
        var mid := a.lerp(bb, 0.5)
        var sb := StyleBoxFlat.new()
        sb.bg_color = mid
        sb.set_corner_radius_all(radius)
        if bw > 0:
                sb.border_color = border
                sb.set_border_width_all(bw)
        sb.content_margin_left = 18
        sb.content_margin_right = 18
        sb.content_margin_top = 10
        sb.content_margin_bottom = 10
        sb.shadow_color = Color(0, 0, 0, 0.35)
        sb.shadow_size = 8
        b.add_theme_stylebox_override("normal", sb)
        var h := sb.duplicate()
        h.bg_color = mid.lightened(lighten)
        if bw > 0:
                h.border_color = border.lightened(0.25)
        b.add_theme_stylebox_override("hover", h)
        var p := sb.duplicate()
        p.bg_color = mid.darkened(darken)
        b.add_theme_stylebox_override("pressed", p)
        var d := sb.duplicate()
        d.bg_color = Color(mid.r, mid.g, mid.b, 0.55)
        b.add_theme_stylebox_override("disabled", d)

## قرص HUD (hud-item) — اندازهٔ نهایی v43: شعاع ۱۴، لبهٔ ۱px آبی‌گری
static func hud_pill(radius := 14) -> PanelContainer:
        var p := PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = HUD_A.lerp(HUD_B, 0.5)
        sb.set_corner_radius_all(radius)
        sb.border_color = Color(0.369, 0.486, 0.769, 0.55)
        sb.set_border_width_all(1)
        sb.content_margin_left = 12
        sb.content_margin_right = 12
        sb.content_margin_top = 6
        sb.content_margin_bottom = 6
        sb.shadow_color = Color(0, 0, 0, 0.5)
        sb.shadow_size = 6
        p.add_theme_stylebox_override("panel", sb)
        return p

## قرص کوچک کم‌رنگ (bpk-cap)
static func cap_pill() -> PanelContainer:
        var p := PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(0.055, 0.09, 0.19, 0.92)
        sb.set_corner_radius_all(9)
        sb.border_color = BTN_BORDER
        sb.set_border_width_all(1)
        sb.content_margin_left = 9
        sb.content_margin_right = 9
        sb.content_margin_top = 4
        sb.content_margin_bottom = 4
        p.add_theme_stylebox_override("panel", sb)
        return p

static var _font_med: FontFile = null

static func label(txt: String, size: int, col: Color, font: FontFile = null) -> Label:
        var l := Label.new()
        l.text = txt
        # پیش‌فرض برچسب‌ها = Medium (بند ۴ v0.2.5) — نه همه‌چیز Bold؛ عناوین صریحاً فونت خود را می‌گیرند
        if font != null:
                l.add_theme_font_override("font", font)
        else:
                if _font_med == null:
                        _font_med = load("res://assets/fonts/ttf/Vazirmatn-Medium.ttf")
                l.add_theme_font_override("font", _font_med)
        l.add_theme_font_size_override("font_size", size)
        l.add_theme_color_override("font_color", col)
        l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
        l.add_theme_constant_override("outline_size", 4)
        return l

static func rtl(l: Label) -> Label:
        l.text_direction = Control.TEXT_DIRECTION_RTL
        return l

# ---------- آیکون‌های برداری (هم‌ارز ICO مرجع — بدون تصویر جدید) ----------
class Glyph extends Control:
        var kind := ""
        var col := Color.WHITE
        var weight := 1.0

        func _draw() -> void:
                if kind == "":
                        return
                draw_set_transform(Vector2(size.x / 2.0, size.y / 2.0))
                var s := minf(size.x, size.y) / 32.0 * weight
                draw_glyph(s)
                draw_set_transform_matrix(Transform2D())

        func draw_glyph(s: float) -> void:
                var c := self
                match kind:
                        "pause":
                                c.draw_rect(Rect2(-8 * s, -9 * s, 5.4 * s, 18 * s), col)
                                c.draw_rect(Rect2(2.6 * s, -9 * s, 5.4 * s, 18 * s), col)
                        "play":
                                var pts := PackedVector2Array([Vector2(-6 * s, -9 * s), Vector2(-6 * s, 9 * s), Vector2(9 * s, 0)])
                                c.draw_colored_polygon(pts, col)
                        "gear":
                                # چرخ‌دندهٔ واقعی: ۸ دندانهٔ مستطیلی + حلقه + سوراخ مرکز
                                var ctr := Vector2(c.size.x / 2.0, c.size.y / 2.0)
                                for i in range(8):
                                        var a := TAU * i / 8.0 + 0.39
                                        var dir := Vector2(cos(a), sin(a))
                                        c.draw_set_transform_matrix(Transform2D(a, ctr + dir * 8.6 * s))
                                        c.draw_rect(Rect2(-1.7 * s, -2.9 * s, 3.4 * s, 5.8 * s), col)
                                c.draw_set_transform(ctr)
                                c.draw_arc(Vector2.ZERO, 8.6 * s, 0, TAU, 24, col, 4.2 * s, true)
                                c.draw_circle(Vector2.ZERO, 4.0 * s, col)
                                c.draw_circle(Vector2.ZERO, 2.4 * s, Color(0.05, 0.08, 0.16, 0.95))
                        "info":
                                c.draw_circle(Vector2.ZERO, 11 * s, col)
                                c.draw_circle(Vector2(0, -5.5 * s), 1.9 * s, Color(0.07, 0.1, 0.2))
                                c.draw_rect(Rect2(-1.7 * s, -2 * s, 3.4 * s, 9 * s), Color(0.07, 0.1, 0.2))
                        "save":
                                # فلاپی دیسک خوانا: بدنه + گوشهٔ بریده + پردهٔ بالا + برچسب
                                c.draw_colored_polygon(PackedVector2Array([
                                        Vector2(-9 * s, -9 * s), Vector2(5.2 * s, -9 * s), Vector2(9 * s, -5.2 * s),
                                        Vector2(9 * s, 9 * s), Vector2(-9 * s, 9 * s)]), col)
                                c.draw_rect(Rect2(-4.4 * s, -9 * s, 8.8 * s, 5.6 * s), Color(0.08, 0.12, 0.22))
                                c.draw_rect(Rect2(2.2 * s, -7.4 * s, 1.8 * s, 2.6 * s), col)
                                c.draw_rect(Rect2(-5.6 * s, 0.6 * s, 11.2 * s, 8.4 * s), Color(0.08, 0.12, 0.22))
                                c.draw_rect(Rect2(-3.4 * s, 3.4 * s, 6.8 * s, 1.6 * s), col)
                                c.draw_rect(Rect2(-3.4 * s, 6.2 * s, 4.4 * s, 1.6 * s), col)
                        "restart":
                                # فلش چرخشی ↻ — قوس بزرگ + سرِ پهن که جهت را نشان می‌دهد
                                c.draw_arc(Vector2.ZERO, 7.6 * s, -2.4, 2.4, 26, col, 3.4 * s, true)
                                var tip := Vector2(cos(-2.4) * 7.6 * s, sin(-2.4) * 7.6 * s)
                                var tan := Vector2(-sin(-2.4), cos(-2.4))
                                var pts := PackedVector2Array([
                                        tip + tan * 5.6 * s, tip + Vector2(4.6 * s, -1.8 * s),
                                        tip + Vector2(-4.4 * s, -1.8 * s)])
                                c.draw_colored_polygon(pts, col)
                        "warn":
                                var tri := PackedVector2Array([Vector2(0, -11 * s), Vector2(11.5 * s, 9.5 * s), Vector2(-11.5 * s, 9.5 * s)])
                                c.draw_colored_polygon(tri, col)
                                c.draw_rect(Rect2(-1.6 * s, -5 * s, 3.2 * s, 8 * s), Color(0.1, 0.05, 0.03))
                                c.draw_circle(Vector2(0, 6 * s), 1.7 * s, Color(0.1, 0.05, 0.03))
                        "close":
                                c.draw_line(Vector2(-7 * s, -7 * s), Vector2(7 * s, 7 * s), col, 3.2 * s)
                                c.draw_line(Vector2(7 * s, -7 * s), Vector2(-7 * s, 7 * s), col, 3.2 * s)
                        "moon":
                                var pts := PackedVector2Array()
                                for i in range(15):
                                        var a := PI * 0.62 + (PI * 1.76) * i / 14.0
                                        pts.append(Vector2(cos(a), sin(a)) * 11 * s)
                                for i in range(14, -1, -1):
                                        var a2 := PI * 0.62 + (PI * 1.76) * i / 14.0
                                        pts.append(Vector2(cos(a2), sin(a2)) * 11 * s * 0.55 + Vector2(3.6 * s, -1.2 * s))
                                c.draw_colored_polygon(pts, col)
                        "tools":
                                c.draw_line(Vector2(-8 * s, 8 * s), Vector2(2 * s, -2 * s), col, 3.4 * s)
                                c.draw_rect(Rect2(2 * s, -10 * s, 4 * s, 12 * s), col)
                                c.draw_rect(Rect2(-1 * s, -11 * s, 10 * s, 4 * s), col)
                        "chev_down":
                                c.draw_polyline(PackedVector2Array([Vector2(-7 * s, -4 * s), Vector2(0, 4 * s), Vector2(7 * s, -4 * s)]), col, 3.0 * s, true)
                        "chev_up":
                                c.draw_polyline(PackedVector2Array([Vector2(-7 * s, 4 * s), Vector2(0, -4 * s), Vector2(7 * s, 4 * s)]), col, 3.0 * s, true)
                        "sound_on":
                                var sp := PackedVector2Array([Vector2(-10 * s, -4 * s), Vector2(-4 * s, -4 * s), Vector2(2 * s, -10 * s), Vector2(2 * s, 10 * s), Vector2(-4 * s, 4 * s), Vector2(-10 * s, 4 * s)])
                                c.draw_colored_polygon(sp, col)
                                c.draw_arc(Vector2(4 * s, 0), 6 * s, -PI * 0.42, PI * 0.42, 10, col, 2.4 * s, true)
                                c.draw_arc(Vector2(4 * s, 0), 10 * s, -PI * 0.42, PI * 0.42, 12, col, 2.2 * s, true)
                        "sound_off":
                                var sp2 := PackedVector2Array([Vector2(-10 * s, -4 * s), Vector2(-4 * s, -4 * s), Vector2(2 * s, -10 * s), Vector2(2 * s, 10 * s), Vector2(-4 * s, 4 * s), Vector2(-10 * s, 4 * s)])
                                c.draw_colored_polygon(sp2, col)
                                c.draw_line(Vector2(5 * s, -6 * s), Vector2(11 * s, 6 * s), col, 2.6 * s)
                                c.draw_line(Vector2(11 * s, -6 * s), Vector2(5 * s, 6 * s), col, 2.6 * s)
                        "coin":
                                c.draw_circle(Vector2.ZERO, 10 * s, Color("#e8a41f"))
                                c.draw_circle(Vector2(-2 * s, -2 * s), 8 * s, Color("#ffe9a8"))
                                c.draw_circle(Vector2.ZERO, 9 * s, Color("#f5c542"))
                                c.draw_arc(Vector2.ZERO, 5.5 * s, 0, TAU, 18, Color(0.42, 0.28, 0.05, 0.7), 1.8 * s, true)
                        "heart":
                                var h := PackedVector2Array()
                                for i in range(21):
                                        var t := TAU * i / 20.0
                                        var x := 11.0 * pow(sin(t), 3)
                                        var y := -(10.0 * cos(t) - 4.0 * cos(2 * t) - 2.4 * cos(3 * t) - 0.8 * cos(4 * t)) * 0.82
                                        h.append(Vector2(x * s, y * s))
                                c.draw_colored_polygon(h, col)
                        "skull":
                                c.draw_circle(Vector2(0, -2.5 * s), 9.5 * s, col)
                                c.draw_rect(Rect2(-5.5 * s, 4 * s, 11 * s, 6.5 * s), col)
                                c.draw_circle(Vector2(-3.6 * s, -3 * s), 2.5 * s, Color(0.07, 0.1, 0.2))
                                c.draw_circle(Vector2(3.6 * s, -3 * s), 2.5 * s, Color(0.07, 0.1, 0.2))
                                for i in range(3):
                                        c.draw_rect(Rect2((-4 + i * 3.4) * s, 7.5 * s, 1.6 * s, 3 * s), Color(0.07, 0.1, 0.2))
                        "trophy":
                                c.draw_rect(Rect2(-7 * s, -10 * s, 14 * s, 4 * s), col)
                                c.draw_rect(Rect2(-5 * s, -7 * s, 10 * s, 7 * s), col)
                                c.draw_arc(Vector2(-8.5 * s, -6 * s), 4 * s, -PI * 0.6, PI * 0.6, 8, col, 2.4 * s, true)
                                c.draw_arc(Vector2(8.5 * s, -6 * s), 4 * s, PI * 0.4, PI * 1.6, 8, col, 2.4 * s, true)
                                c.draw_rect(Rect2(-2 * s, 0, 4 * s, 5 * s), col)
                                c.draw_rect(Rect2(-6 * s, 5 * s, 12 * s, 3.4 * s), col)
                        "music":
                                c.draw_circle(Vector2(-4 * s, 6 * s), 3.4 * s, col)
                                c.draw_circle(Vector2(5 * s, 4.5 * s), 3.4 * s, col)
                                c.draw_line(Vector2(-1 * s, 6 * s), Vector2(-1 * s, -8 * s), col, 2.2 * s)
                                c.draw_line(Vector2(8 * s, 4.5 * s), Vector2(8 * s, -9 * s), col, 2.2 * s)
                                c.draw_line(Vector2(-1 * s, -8 * s), Vector2(8 * s, -9 * s), col, 2.2 * s)
                        "vibrate":
                                c.draw_rect(Rect2(-4.5 * s, -10 * s, 9 * s, 20 * s), col)
                                c.draw_line(Vector2(-8 * s, -6 * s), Vector2(-8 * s, 6 * s), col, 1.8 * s)
                                c.draw_line(Vector2(8 * s, -6 * s), Vector2(8 * s, 6 * s), col, 1.8 * s)
                        "volume":
                                var sp3 := PackedVector2Array([Vector2(-11 * s, -4 * s), Vector2(-5 * s, -4 * s), Vector2(0, -9 * s), Vector2(0, 9 * s), Vector2(-5 * s, 4 * s), Vector2(-11 * s, 4 * s)])
                                c.draw_colored_polygon(sp3, col)
                                c.draw_arc(Vector2(2 * s, 0), 5 * s, -PI * 0.42, PI * 0.42, 8, col, 2.2 * s, true)
                                c.draw_arc(Vector2(2 * s, 0), 9 * s, -PI * 0.42, PI * 0.42, 10, col, 2 * s, true)
                        "backpack":
                                # کوله‌پشتی واقعی: بدنهٔ گرد + درِ بالا + جیب جلو + بندها
                                c.draw_rect(Rect2(-8 * s, -5 * s, 16 * s, 14 * s), col)
                                c.draw_arc(Vector2(0, -5 * s), 5.5 * s, PI, TAU, 10, col, 2.8 * s, true)
                                c.draw_rect(Rect2(-8 * s, -5 * s, 16 * s, 2.4 * s), Color(1, 1, 1, 0.28))
                                # جیب جلو
                                c.draw_rect(Rect2(-4.5 * s, 1.5 * s, 9 * s, 6.5 * s), Color(0.07, 0.1, 0.18, 0.65))
                                c.draw_line(Vector2(-4.5 * s, 1.5 * s), Vector2(4.5 * s, 1.5 * s), Color(0.07, 0.1, 0.18, 0.8), 1.4 * s, true)
                                c.draw_circle(Vector2(0, 4.4 * s), 1.3 * s, Color("#ffe9a8"))
                                # بندهای عمودی
                                c.draw_line(Vector2(-4 * s, -5 * s), Vector2(-4 * s, 1.2 * s), Color(0.07, 0.1, 0.18, 0.55), 1.6 * s, true)
                                c.draw_line(Vector2(4 * s, -5 * s), Vector2(4 * s, 1.2 * s), Color(0.07, 0.1, 0.18, 0.55), 1.6 * s, true)
                        "lock":
                                c.draw_rect(Rect2(-6 * s, -1 * s, 12 * s, 9 * s), col)
                                c.draw_arc(Vector2(0, -1 * s), 4.5 * s, PI, TAU, 10, col, 2.4 * s, true)
                                c.draw_circle(Vector2(0, 3.2 * s), 1.8 * s, Color(0.07, 0.1, 0.2))
                        "bag":
                                c.draw_rect(Rect2(-7 * s, -4 * s, 14 * s, 12 * s), col)
                                c.draw_arc(Vector2(0, -4 * s), 5 * s, PI, TAU, 10, col, 2.4 * s, true)
                                c.draw_circle(Vector2(0, 2 * s), 3.6 * s, Color("#ffe9a8"))
                        "crosshair":
                                # نشانه‌گیر شوتر — دایره + چهار خط + نقطهٔ مرکز (دکمهٔ شلیک v0.3.2)
                                c.draw_arc(Vector2.ZERO, 8.5 * s, 0, TAU, 28, col, 2.6 * s, true)
                                c.draw_line(Vector2(0, -12 * s), Vector2(0, -5.5 * s), col, 2.6 * s)
                                c.draw_line(Vector2(0, 5.5 * s), Vector2(0, 12 * s), col, 2.6 * s)
                                c.draw_line(Vector2(-12 * s, 0), Vector2(-5.5 * s, 0), col, 2.6 * s)
                                c.draw_line(Vector2(5.5 * s, 0), Vector2(12 * s, 0), col, 2.6 * s)
                                c.draw_circle(Vector2.ZERO, 2.2 * s, col)
                        "shield":
                                # v0.3.4 §3 — سپر پناهگاه: بدنهٔ سپر + تیک امنیت
                                var shp := PackedVector2Array([
                                        Vector2(0, -10 * s), Vector2(8.6 * s, -6.4 * s),
                                        Vector2(7.4 * s, 4.4 * s), Vector2(0, 10.4 * s),
                                        Vector2(-7.4 * s, 4.4 * s), Vector2(-8.6 * s, -6.4 * s)])
                                c.draw_colored_polygon(shp, col)
                                c.draw_line(Vector2(-3.4 * s, 0.2 * s), Vector2(-1.0 * s, 3.2 * s),
                                        Color(0.06, 0.12, 0.1), 2.0 * s, true)
                                c.draw_line(Vector2(-1.0 * s, 3.2 * s), Vector2(3.8 * s, -3.6 * s),
                                        Color(0.06, 0.12, 0.1), 2.0 * s, true)
                        "person":
                                # سر و تنه — قرص سلامتی آرش (متمایز از قلبِ برج)
                                c.draw_circle(Vector2(0, -6.2 * s), 4.6 * s, col)
                                var body_p := PackedVector2Array([
                                        Vector2(-7 * s, 10 * s), Vector2(-6 * s, 1.5 * s),
                                        Vector2(-3 * s, -1.6 * s), Vector2(3 * s, -1.6 * s),
                                        Vector2(6 * s, 1.5 * s), Vector2(7 * s, 10 * s)])
                                c.draw_colored_polygon(body_p, col)
                                c.draw_arc(Vector2(0, 2 * s), 3.6 * s, 0, TAU, 12, Color("#b98a1e"), 1.4 * s, true)
                        "sword":
                                c.draw_line(Vector2(-7 * s, 7 * s), Vector2(6 * s, -6 * s), col, 3.2 * s)
                                c.draw_line(Vector2(4 * s, -8 * s), Vector2(8 * s, -4 * s), col, 2.6 * s)
                                c.draw_line(Vector2(-4 * s, 2 * s), Vector2(-8 * s, 6 * s), col, 2.6 * s)
                                c.draw_rect(Rect2(-9 * s, 5 * s, 4 * s, 4 * s), col)
                        "home":
                                var hp := PackedVector2Array([Vector2(-9 * s, 0), Vector2(0, -9 * s), Vector2(9 * s, 0)])
                                c.draw_colored_polygon(hp, col)
                                c.draw_rect(Rect2(-6 * s, 0, 12 * s, 8 * s), col)
                        "radio":
                                # بی‌سیم قدیمی — بدنه + بلندگو + صفحهٔ فرکانس + آنتن
                                c.draw_rect(Rect2(-11 * s, -6 * s, 22 * s, 14 * s), col)
                                c.draw_rect(Rect2(-8.5 * s, -3.5 * s, 11 * s, 9 * s), Color(0.08, 0.1, 0.18, 0.85))
                                for i in range(4):
                                        c.draw_line(Vector2(-6 * s, (-2 + i * 2.4) * s), Vector2(1.5 * s, (-2 + i * 2.4) * s), Color(0.55, 0.62, 0.8, 0.9), 1.0 * s, true)
                                c.draw_circle(Vector2(7 * s, 1 * s), 3.4 * s, Color("#2a2f3a"))
                                c.draw_circle(Vector2(7 * s, 1 * s), 1.4 * s, Color("#ffb03c"))
                                c.draw_line(Vector2(9 * s, -6 * s), Vector2(14 * s, -13 * s), col, 1.6 * s, true)
                        "check":
                                c.draw_polyline(PackedVector2Array([Vector2(-7 * s, 0), Vector2(-2 * s, 6 * s), Vector2(8 * s, -7 * s)]), col, 3.0 * s, true)
                        "cart":
                                # سبد خرید — هم‌معنای آیکون شیت؛ برای دکمهٔ فروشگاه دستفروش (v0.2.6)
                                c.draw_line(Vector2(-11 * s, -8 * s), Vector2(-7 * s, -8 * s), col, 2.2 * s)
                                c.draw_line(Vector2(-7 * s, -8 * s), Vector2(-4 * s, 2 * s), col, 2.2 * s)
                                c.draw_polyline(PackedVector2Array([
                                        Vector2(-6 * s, -6 * s), Vector2(8 * s, -6 * s),
                                        Vector2(5.6 * s, 2 * s), Vector2(-4 * s, 2 * s)]), col, 2.0 * s, false)
                                c.draw_circle(Vector2(-2 * s, 7 * s), 2.4 * s, col)
                                c.draw_circle(Vector2(4 * s, 7 * s), 2.4 * s, col)
                        _:
                                pass

## سازندهٔ ثابت گلیف — برای جاهایی که یک آیکون مستقل لازم است
static func new_glyph(kind: String, px: float, col: Color, weight := 1.0) -> Glyph:
        var g := Glyph.new()
        g.kind = kind
        g.col = col
        g.weight = weight
        g.custom_minimum_size = Vector2(px, px)
        g.mouse_filter = Control.MOUSE_FILTER_IGNORE
        return g

static func new_backpack(px: float, col: Color) -> Glyph:
        return new_glyph("backpack", px, col)

static func new_close(px: float, col: Color) -> Glyph:
        return new_glyph("close", px, col)

static func new_check(px: float, col: Color) -> Glyph:
        return new_glyph("check", px, col)

static func new_radio(px: float, col: Color) -> Glyph:
        return new_glyph("radio", px, col)
