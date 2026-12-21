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
# v0.4.2 §2 — سیگنال night_requested حذف شد: دکمهٔ «شب شود» به نوار بالای hud
# منتقل شد و از سیگنال hud.night_pressed استفاده می‌کند (یک مسیر واحد)

var world: Node = null
var font_black: FontFile
var font_semi: FontFile
var font_med: FontFile
var font_bold: FontFile

var root: Control
var panel: PanelContainer
var head_btn: Button
var head_chev: UiKit.Glyph
# v0.4.2 §2 — night_btn حذف شد: «شب شود» حالا در نوار بالای hud است (hud.night_btn)
var tabs_box: GridContainer
var grid: GridContainer
var scroll: ScrollContainer
var status_label: Label
var tiles := {}                 # kind → Button (کاشی‌های فروشگاه)
var ped_rows: Array = []        # کارت‌های کالای دیالوگ دستفروش (v0.2.4)
var tab := "up"
var collapsed := true
var _was_night := false
var _ped_coins_sync := -1       # آخرین سکه‌های دیده‌شده در دیالوگ فروشنده — برای تازه‌سازی دکمهٔ خرید
# v0.3.5 §3 — ماشین وضعیت باز/بستهٔ پنل: سیگنال‌های opened/closed دقیقاً از
# وضعیت واقعیِ panel.visible+collapsed مشتق می‌شوند (تک‌مرجع؛ ضد سیگنالِ فراموش‌شده)
var _ui_open := false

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
var ped_scroll: ScrollContainer      # v0.2.4 — ارتفاع متناسب کارت‌ها

# پیل بازگشایی دستفروش (شیار ۲ ستون چپ مرجع)
var ped_reopen: Button

# v0.2.9 بند ۶ — نوار تأیید/لغو نصب برجک (پایین وسط): برجک انتخابی + قیمت +
# دلیل زندهٔ مجاز/غیرمجاز + دو دکمهٔ کاملاً مشخص؛ لمس = فقط پیش‌نمایش، تأیید صریح
var place_bar: PanelContainer
var place_icon: TextureRect
var place_name: Label
var place_price: Label
var place_reason: Label
var place_ok_btn: Button
var place_no_btn: Button
var place_kind := ""
var _place_last_valid := false
var _place_last_reason := ""
var _place_shown := false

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
        _build_ped_dialog()
        _build_ped_reopen()
        _build_placement_bar()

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
        UiKit.apply_theme(root)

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
        # v0.3.6 §3 — جایگاه پنل زیر «نوار بالایی» اصلاح شد (گزارش کاربر:
        # هم‌پوشانی سربرگ ساخت‌وساز با قرص‌های نوار بالا). نوار بالا تا y=74 می‌رسد
        # (topbar offset_top=10 + offset_bottom=74)؛ پنل قبلاً از y=60 شروع می‌شد و
        # سربرگش روی مرحله/جون/سکه/دکمهٔ فروشگاه می‌افتاد. حالا از y=86 (۱۲px زیر
        # نوار بالا) با حاشیهٔ راست هم‌سان دکمه‌ها (−۱۴) شروع می‌شود؛ در حالت باز و
        # جمع‌شده هر دو کاملاً جدا و خوانا هستند.
        panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
        panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
        panel.grow_vertical = Control.GROW_DIRECTION_END
        panel.offset_right = -14
        panel.offset_top = 86
        panel.visible = false
        root.add_child(panel)

        var v := VBoxContainer.new()
        v.name = "PV"
        v.add_theme_constant_override("separation", 0)
        panel.add_child(v)

        # سربرگ جمع‌شونده (bp-head) — v0.2.6 بند ۷: عنوان فضای مستقل دارد؛
        # ارتفاع سربرگ صریح است تا متن/آیکون هرگز از قاب بیرون نزنند یا کوتاه نشوند
        head_btn = Button.new()
        head_btn.name = "BpHead"
        head_btn.text = ""
        head_btn.focus_mode = Control.FOCUS_NONE
        head_btn.text_direction = Control.TEXT_DIRECTION_RTL
        head_btn.custom_minimum_size = Vector2(0, 52)   # ارتفاع مستقل سربرگ — تیتر کاملاً وسط
        var hsb := StyleBoxFlat.new()
        hsb.bg_color = Color(0.102, 0.149, 0.29, 0.95)
        hsb.set_corner_radius_all(16)
        hsb.border_color = Color("#e8b54a", 0.55)
        hsb.set_border_width_all(1)
        hsb.content_margin_left = 18
        hsb.content_margin_right = 18
        hsb.content_margin_top = 8
        hsb.content_margin_bottom = 8
        head_btn.add_theme_stylebox_override("normal", hsb)
        var hh := hsb.duplicate()
        hh.bg_color = Color(0.14, 0.2, 0.37, 0.95)
        head_btn.add_theme_stylebox_override("hover", hh)
        head_btn.add_theme_stylebox_override("pressed", hh)
        head_btn.add_theme_stylebox_override("disabled", hsb)
        var hh2 := HBoxContainer.new()
        hh2.set_anchors_preset(Control.PRESET_FULL_RECT)
        hh2.offset_left = 14
        hh2.offset_right = -14
        hh2.offset_top = 4
        hh2.offset_bottom = -4
        hh2.add_theme_constant_override("separation", 8)   # v0.3.9 §4 — فاصلهٔ ۸px آیکون/متن/فلش تا فلش نچسبد و بریده نشود
        hh2.alignment = BoxContainer.ALIGNMENT_CENTER
        hh2.mouse_filter = Control.MOUSE_FILTER_IGNORE
        # RTL سربرگ مثل مرجع — کل گروه (آیکون + عنوان + فلش) یک واحد وسط سربرگ
        hh2.layout_direction = Control.LAYOUT_DIRECTION_RTL
        var head_glyph := _glyph("tools", 20, UiKit.GOLD)
        head_glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        hh2.add_child(head_glyph)
        var head_lbl := _rtl(_label("ساخت‌وساز", 18, UiKit.GOLD, font_bold))
        head_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        head_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        hh2.add_child(head_lbl)
        head_chev = _glyph("chev_down", 14, UiKit.TXT_DIM, 1.2)
        head_chev.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        hh2.add_child(head_chev)
        head_btn.add_child(hh2)
        head_btn.pressed.connect(toggle_panel)
        v.add_child(head_btn)

## v0.4.2 §2 — دکمهٔ آیکونی «ماه» از این لایه حذف شد و به نوار بالای hud رفت
## (عضو چهارم گروه بالا-چپ، ۵۲×۵۲) — پایین-راست فقط برای دکمهٔ شلیک خلوت ماند.

        # بدنهٔ بازشو: تب‌ها + کاشی‌ها + خط وضعیت
        var body := VBoxContainer.new()
        body.name = "Body"
        body.add_theme_constant_override("separation", 0)
        v.add_child(body)

        tabs_box = GridContainer.new()
        tabs_box.name = "BpTabs"
        tabs_box.layout_direction = Control.LAYOUT_DIRECTION_RTL
        tabs_box.columns = 4                   # v0.2.4 — تب دستفروش حذف شد (فقط پنجرهٔ خودش)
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
        # v0.3.2 بخش ۵/۹ — پنل جمع‌وجورتر: ۲۵۰px (۲۶٪ صفحه) — فضای دید میدان نصب
        # بیشتر می‌شود؛ فهرست همچنان اسکرول‌شونده و خوانا است
        scroll.custom_minimum_size = Vector2(250, 0)
        var scroll_pad := MarginContainer.new()
        scroll_pad.add_theme_constant_override("margin_left", 6)
        scroll_pad.add_theme_constant_override("margin_right", 6)
        scroll_pad.add_theme_constant_override("margin_top", 4)
        scroll_pad.add_theme_constant_override("margin_bottom", 4)
        scroll_pad.add_child(scroll)
        body.add_child(scroll_pad)
        grid = GridContainer.new()
        grid.layout_direction = Control.LAYOUT_DIRECTION_RTL
        grid.columns = 2                       # v0.2.4 — ۲ ستون کارتِ بزرگ‌ترِ هم‌اندازه
        grid.add_theme_constant_override("h_separation", 6)
        grid.add_theme_constant_override("v_separation", 6)
        grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        scroll.add_child(grid)

        status_label = _rtl(_label("", 11, Color("#d7e0f5"), font_med))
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
        b.alignment = HORIZONTAL_ALIGNMENT_CENTER   # v0.2.3 — متنِ زبانه دقیقاً وسط
        b.focus_mode = Control.FOCUS_NONE
        b.add_theme_font_override("font", font_bold)
        b.add_theme_font_size_override("font_size", 11)
        b.custom_minimum_size = Vector2(0, 40)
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
## v0.2.4 بخش ۵ — عرض باز ۳۴۰px؛ سقف ارتفاع کاشی‌ها = دو ردیف، بقیه با اسکرول
func _apply_collapsed() -> void:
        var body: VBoxContainer = null
        if panel.has_node("PV/Body"):
                body = panel.get_node("PV/Body")
        if body != null:
                body.visible = not collapsed
        head_chev.kind = "chev_up" if collapsed else "chev_down"
        head_chev.queue_redraw()
        # v0.3.2 بخش ۵/۹ — عرض جمع‌وجور
        # v0.3.9 §4 — ۱۵۰ → ۱۹۰: در ۱۵۰px محتوای سربرگ (آیکون آچار + «ساخت‌وساز»
        # + فلش باز/بسته) جا نمی‌شد و فلش head_chev به نوشته می‌چسبید/بریده می‌شد.
        panel.custom_minimum_size.x = 190 if collapsed else 250
        _sync_open_state()

## v0.3.5 §3 — همگام‌سازی سیگنال باز/بسته با وضعیت واقعی پنل (ضدتکرار):
## · جمع‌شدن با سربرگ/شروع نصب = closed → قفل SHOP_OPEN آزاد (ریشهٔ هنگِ پس از خرید)
## · باز شدن از هر مسیر = opened → قفل گرفته می‌شود (فروشگاه مودال واقعی می‌ماند)
func _sync_open_state() -> void:
        var open_now := panel != null and is_instance_valid(panel) and panel.visible and not collapsed
        if open_now == _ui_open:
                return
        _ui_open = open_now
        if open_now:
                opened.emit()
        else:
                closed.emit()

func toggle_panel() -> void:
        collapsed = not collapsed
        _apply_collapsed()

func open_panel(for_tab: String) -> void:
        # انحصار رابط‌ها (بخش ۶): باز شدن پنل = بستن درست دیالوگ دستفروش
        # v0.3.4 §7 — قبلاً ped_dialog.visible=false بود بدون آزادسازی قفل مودال
        # «ped» → درخت برای همیشه متوقف می‌ماند و همهٔ دکمه‌ها «از کار می‌افتادند»
        if ped_dialog.visible:
                close_ped_dialog()
        if for_tab != "":
                tab = for_tab
        collapsed = false
        panel.visible = true
        _apply_collapsed()
        refresh()
        _sync_open_state()

func _on_close() -> void:
        ## بستن مثل مرجع = جمع‌شدن به قرص سربرگ (پنل در گیم‌پلی همیشه هست)
        collapsed = true
        _apply_collapsed()      # → _sync_open_state → closed (آزادسازی قفل فروشگاه)
        _sync_open_state()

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

# ================= کوله‌پشتی — v0.2.2 =================
## نوار پایین حذف شد: قرص «کوله خالی» و اسلات‌های Q..U دیگر همیشه‌نمایش نیستند.
## موجودی از دکمهٔ آیکونی نوار بالا → پنجرهٔ BackpackUi (بخش ۴) دیده می‌شود.
func refresh_backpack() -> void:
        pass  # جایگزین شده با پنجرهٔ کوله‌پشتی — بدون نوشتهٔ دائمی پایین صفحه


# ================= دیالوگ دستفروش — بازطراحی کامل v0.2.4 (بخش ۳ درخواست) =================
## چیدمان جمع‌وجورِ سمت راست:
##   سربرگ: تصویر فروشنده در قاب مشخص + نام فروشنده + دکمهٔ بستن (آیکون شیت)
##   کارت هر کالا: تصویر کالا دقیقاً وسط + نام + توضیحات خوانا + قیمت مشخص +
##                 دکمهٔ «خرید» تصویری داخل محدودهٔ کارت (نه نوار جدا) +
##                 پیام وضعیت (خریداری شد / سکهٔ کافی نداری / کوله پر است)
## پنجره بخش زیادی از برج و شخصیت‌ها را نمی‌پوشاند (۳۳۰px، لبهٔ راست).
func _build_ped_dialog() -> void:
        ped_dialog = Control.new()
        ped_dialog.name = "PeddlerBox"
        ped_dialog.set_anchors_preset(Control.PRESET_FULL_RECT)
        ped_dialog.mouse_filter = Control.MOUSE_FILTER_PASS
        ped_dialog.visible = false
        var dim := ColorRect.new()
        dim.color = UiKit.PED_DIM
        dim.set_anchors_preset(Control.PRESET_FULL_RECT)
        dim.mouse_filter = Control.MOUSE_FILTER_PASS
        ped_dialog.add_child(dim)
        root.add_child(ped_dialog)

        ped_panel = PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = UiKit.PED_A.lerp(UiKit.PED_B, 0.4)
        sb.set_corner_radius_all(20)
        sb.border_color = UiKit.PED_BORDER
        sb.set_border_width_all(1)
        sb.content_margin_left = 10
        sb.content_margin_right = 10
        sb.content_margin_top = 10
        sb.content_margin_bottom = 10
        sb.shadow_color = Color(0, 0, 0, 0.7)
        sb.shadow_size = 18
        ped_panel.add_theme_stylebox_override("panel", sb)
        ped_panel.custom_minimum_size = Vector2(330, 0)
        ped_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
        ped_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
        ped_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
        ped_panel.offset_right = -16
        ped_dialog.add_child(ped_panel)

        var v := VBoxContainer.new()
        v.add_theme_constant_override("separation", 6)
        ped_panel.add_child(v)

        # ---------- سربرگ: قاب تصویر + نام فروشنده + بستن ----------
        var head := HBoxContainer.new()
        head.layout_direction = Control.LAYOUT_DIRECTION_RTL
        head.add_theme_constant_override("separation", 9)
        v.add_child(head)
        var face_frame := PanelContainer.new()
        var fsb := StyleBoxFlat.new()
        fsb.bg_color = Color("#0a0818")
        fsb.set_corner_radius_all(14)
        fsb.border_color = Color("#4a3a6a")
        fsb.set_border_width_all(2)
        fsb.content_margin_left = 3
        fsb.content_margin_right = 3
        fsb.content_margin_top = 3
        fsb.content_margin_bottom = 3
        face_frame.add_theme_stylebox_override("panel", fsb)
        face_frame.custom_minimum_size = Vector2(66, 66)
        ped_face = TextureRect.new()
        ped_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        ped_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        ped_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
        face_frame.add_child(ped_face)
        head.add_child(face_frame)

        var ped_titles := VBoxContainer.new()
        ped_titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        ped_titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        ped_titles.add_theme_constant_override("separation", 1)
        head.add_child(ped_titles)
        var title := _rtl(_label("دستفروشِ مرموز", 16, Color("#e4d9ff"), font_black))
        ped_titles.add_child(title)
        var ped_name := _rtl(_label("...", 12, Color("#cbbfa8"), font_semi))
        ped_name.name = "PedName"
        ped_titles.add_child(ped_name)

        var close_b := UiKit.icon_tex_button("icon_close.png", 42, "PedClose")
        close_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        close_b.pressed.connect(close_ped_dialog)
        head.add_child(close_b)

        # ---------- کارت‌های کالا — با اسکرول در صورت نیاز ----------
        ped_scroll = ScrollContainer.new()
        ped_scroll.name = "PedScroll"
        ped_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
        ped_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
        v.add_child(ped_scroll)
        ped_stock_box = VBoxContainer.new()
        ped_stock_box.add_theme_constant_override("separation", 7)
        ped_scroll.add_child(ped_stock_box)

## کارت کالای دستفروش — خرید فقط از دکمهٔ تصویری داخل کارت
func _make_ped_card(i: int) -> PanelContainer:
        var it: Dictionary = world.peddler_stock[i]
        var id := str(it.id)
        var def: Dictionary = TFTD.BLUEPRINTS[id] if it.get("bp", false) else TFTD.RARE[id]
        var tex_path: String = str(TFTD.TILE_TEX.get(id, ""))
        var vec := ""
        if tex_path == "":
                vec = ("bp" + id) if it.get("bp", false) else id

        var card := PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = UiKit.PED_ITEM_A.lerp(UiKit.PED_ITEM_B, 0.4)
        sb.set_corner_radius_all(12)
        sb.border_color = UiKit.PED_ITEM_BORDER
        sb.set_border_width_all(1)
        sb.content_margin_left = 10
        sb.content_margin_right = 10
        sb.content_margin_top = 9
        sb.content_margin_bottom = 9
        card.add_theme_stylebox_override("panel", sb)

        var cv := VBoxContainer.new()
        cv.add_theme_constant_override("separation", 4)
        cv.alignment = BoxContainer.ALIGNMENT_CENTER
        card.add_child(cv)

        # تصویر کالا — دقیقاً وسط کارت
        var ic_holder := CenterContainer.new()
        ic_holder.custom_minimum_size = Vector2(0, 56)
        ic_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
        cv.add_child(ic_holder)
        if tex_path != "":
                var ic := TextureRect.new()
                ic.texture = _tex(tex_path)
                ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
                ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
                ic.custom_minimum_size = Vector2(56, 56)
                ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
                ic_holder.add_child(ic)
        else:
                var vi := VecIcon.new()
                vi.kind = vec
                vi.custom_minimum_size = Vector2(56, 56)
                vi.mouse_filter = Control.MOUSE_FILTER_IGNORE
                ic_holder.add_child(vi)

        # نام کالا
        var nm := _rtl(_label(str(def.name), 13, Color(str(def.color)) if def.has("color") else Color("#eef1fa"), font_bold))
        nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        cv.add_child(nm)

        # نشان «تازه!» برای نقشهٔ ساخت
        if it.get("bp", false):
                var badge_row := HBoxContainer.new()
                badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
                var new_b := PanelContainer.new()
                var nsb := StyleBoxFlat.new()
                nsb.bg_color = Color("#2fae55")
                nsb.set_corner_radius_all(6)
                nsb.border_color = Color("#7be389")
                nsb.set_border_width_all(1)
                nsb.content_margin_left = 7
                nsb.content_margin_right = 7
                nsb.content_margin_top = 1
                nsb.content_margin_bottom = 2
                new_b.add_theme_stylebox_override("panel", nsb)
                new_b.add_child(_rtl(_label("نقشهٔ ساخت — تازه!", 10, Color("#ffffff"), font_bold)))
                badge_row.add_child(new_b)
                cv.add_child(badge_row)

        # توضیحات خوانا
        var desc := _rtl(_label(str(def.get("desc", "")), 11, Color("#c9bfe8"), font_med))
        desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        desc.custom_minimum_size.x = 280
        cv.add_child(desc)

        # قیمت مشخص — قرص طلایی با سکه
        var price_row := HBoxContainer.new()
        price_row.alignment = BoxContainer.ALIGNMENT_CENTER
        var pill := UiKit.cap_pill()
        var pw := HBoxContainer.new()
        pw.add_theme_constant_override("separation", 5)
        pw.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var coin_dot := UiKit.Glyph.new()
        coin_dot.kind = "coin"
        coin_dot.col = Color.WHITE
        coin_dot.custom_minimum_size = Vector2(13, 13)
        coin_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
        pw.add_child(coin_dot)
        var pl := _rtl(_label("", 13, UiKit.GOLD, font_bold))
        pl.name = "price"
        pw.add_child(pl)
        pill.add_child(pw)
        price_row.add_child(pill)
        cv.add_child(price_row)

        # دکمهٔ خرید تصویری — داخل محدودهٔ کارت، وسط‌چین
        var buy_row := HBoxContainer.new()
        buy_row.alignment = BoxContainer.ALIGNMENT_CENTER
        var buy := UiKit.tex_button("btn_buy.png", 44, "PedBuy" + str(i))
        # حالت غیرفعالِ سبز — v0.2.6 بند ۶: دیگر خاکستری/سیاه نمی‌شود؛
        # ته‌رنگ سبزِ روشنِ یکنواخت روی خود دکمه می‌نشیند و نوشتهٔ وضعیت دلیل را می‌گوید
        buy.set_enabled(true, Color(0.62, 0.86, 0.68, 1.0))
        buy.pressed.connect(func() -> void: peddler_buy_requested.emit(i))
        buy_row.add_child(buy)
        cv.add_child(buy_row)

        # پیام وضعیت (غیرفعالی/خریداری‌شده)
        var st_lbl := _rtl(_label("", 10.5, Color("#ffb9a8"), font_semi))
        st_lbl.name = "status"
        st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        st_lbl.custom_minimum_size.y = 14
        cv.add_child(st_lbl)

        card.set_meta("price_label", pl)
        card.set_meta("buy_btn", buy)
        card.set_meta("status", st_lbl)
        card.set_meta("def", def)
        card.set_meta("idx", i)
        return card

func open_ped_dialog() -> void:
        if world == null or world.peddler_stock.is_empty():
                return
        # انحصار رابط‌ها (بخش ۶): پنل ساخت‌وساز بسته + دکمهٔ ماه مخفی
        # v0.3.5 §3 — قبلاً panel.visible=false قبل از چکِ سیگنال بود و قفل
        # SHOP_OPEN می‌ماند → بعد از بستن دیالوگ، دنیا برای همیشه متوقف می‌ماند
        collapsed = true
        panel.visible = false
        _apply_collapsed()          # → _sync_open_state → closed → آزادسازی قفل shop
        for c in ped_stock_box.get_children():
                ped_stock_box.remove_child(c)
                c.queue_free()
        ped_rows = []
        for i in range(world.peddler_stock.size()):
                var card := _make_ped_card(i)
                ped_stock_box.add_child(card)
                ped_rows.append(card)
        _refresh_ped_rows()
        # نام و چهرهٔ فروشنده از اسپرایت‌های موجود کاربر
        if world.peddler != null and world.peddler.frames.size() > 0:
                ped_face.texture = world.peddler.frames[0]
        _set_ped_name(world.peddler.look_name() if world.peddler != null else "...")
        _ped_coins_sync = int(world.coins)
        _fit_ped_scroll()
        ped_dialog.visible = true
        # v0.2.7 بخش ۱۰ — پنجرهٔ دستفروش هم مودال است: دنیا متوقف می‌شود اما
        # دیالوگِ خودِ تعامل (خداحافظی ملاقات ۱) اجازهٔ فعالیت دارد (keep_subs)
        if world != null and world.gate != null:
                world.gate.enter("ped", false)

## ارتفاع ناحیهٔ کارت‌ها متناسب محتوا — تا دو کارت کامل؛ بیشتر از آن با اسکرول
func _fit_ped_scroll() -> void:
        await get_tree().process_frame
        if ped_scroll == null or not is_instance_valid(ped_scroll):
                return
        var total := 0.0
        var n := 0
        for c in ped_stock_box.get_children():
                total += c.get_combined_minimum_size().y
                n += 1
        total += maxf(0, n - 1) * 7.0
        ped_scroll.custom_minimum_size.y = clampf(total, 90.0, 352.0)

## یافتن برچسب نام سربرگ و تنظیم نام ظاهر فروشنده
func _set_ped_name(nm: String) -> void:
        var v := ped_panel.get_child(0) if ped_panel.get_child_count() > 0 else null
        if v == null:
                return
        var head := v.get_child(0) if v.get_child_count() > 0 else null
        if head == null or head.get_child_count() < 2:
                return
        var titles := head.get_child(1)
        for t in titles.get_children():
                if t.name == "PedName":
                        t.text = nm

func close_ped_dialog() -> void:
        var was_open := ped_dialog != null and ped_dialog.visible
        ped_dialog.visible = false
        # v0.2.7 بخش ۱۰ — پایان مودال دستفروش؛ اگر مودال دیگری (مکث) باز است
        # توقف حفظ می‌شود، وگرنه دنیا از همان وضعیت ادامه پیدا می‌کند
        if was_open and world != null and world.gate != null:
                world.gate.exit("ped")

func ped_dialog_open() -> bool:
        return ped_dialog != null and ped_dialog.visible

## v0.2.7 بخش ۱۰ — برگشت موبایل/Esc پنجرهٔ دستفروش را می‌بندد، حتی وقتی
## دنیا برای همین تعامل متوقف است (این لایه ALWAYS است)
func _unhandled_input(event: InputEvent) -> void:
        if ped_dialog == null or not ped_dialog.visible:
                return
        if event.is_action_pressed("ui_cancel"):
                close_ped_dialog()
                get_viewport().set_input_as_handled()

## تازه‌سازی کارت‌ها — قیمت/وضعیت + فعال‌بودن دکمهٔ خرید (بخش ۳ و ۴):
##   · خریداری‌شده → غیرفعال + «خریداری شد»
##   · سکهٔ ناکافی → غیرفعال + پیام مناسب
##   · کالای کوله‌ای و کولهٔ پر → غیرفعال + «کوله‌پشتی پر است»
func _refresh_ped_rows() -> void:
        for i in range(ped_rows.size()):
                var card: PanelContainer = ped_rows[i]
                var it: Dictionary = world.peddler_stock[i] if i < world.peddler_stock.size() else {}
                if it.is_empty():
                        continue
                var def: Dictionary = card.get_meta("def")
                var pl: Label = card.get_meta("price_label")
                var buy: UiKit.TexBtn = card.get_meta("buy_btn")
                var st_lbl: Label = card.get_meta("status")
                var bought: bool = it.get("bought", false)
                var price := int(def.price)
                pl.text = Gfx.fa_num(price)
                st_lbl.text = ""
                var can := true
                if bought:
                        can = false
                        pl.add_theme_color_override("font_color", UiKit.GREEN_OK)
                        st_lbl.text = "این کالا خریداری شد"
                        st_lbl.add_theme_color_override("font_color", UiKit.GREEN_OK)
                elif int(world.coins) < price:
                        can = false
                        pl.add_theme_color_override("font_color", UiKit.PRICE_RED)
                        st_lbl.text = "سکهٔ کافی نداری — قیمت: " + Gfx.fa_num(price)
                        st_lbl.add_theme_color_override("font_color", Color("#ffb9a8"))
                elif not it.get("bp", false) and is_consumable(str(it.id)) and not world.economy.has_free_slot():
                        can = false
                        st_lbl.text = "کوله‌پشتی پر است — اول جا خالی کن"
                        st_lbl.add_theme_color_override("font_color", Color("#ffd77a"))
                else:
                        pl.add_theme_color_override("font_color", UiKit.GOLD)
                buy.set_enabled(can)
                buy.tooltip_text = "خرید " + str(def.name)
                # v0.2.6 بند ۶ — کارتِ خریداری‌شده دیگر کل خاکستری/سیاه نمی‌شود:
                # کارت با رنگ اصلی می‌ماند و فقط دکمهٔ خرید غیرفعالِ سبزِ قابل‌تشخیص می‌شود
                card.modulate = Color.WHITE

## فقط مصرف‌شدنی‌های کوله‌ای به جای خالی نیاز دارند (نقشه/جلیقه/کلاه/طلایی نه)
func is_consumable(id: String) -> bool:
        return id in ["airstrike", "freezeBomb", "adrenaline", "battery", "canned", "medkit"]

# ================= پیل بازگشایی دست‌فروش — دکمهٔ مستقل سبز (بند ۶ v0.2.6) =================
## دکمهٔ ورود به فروشگاه دست‌فروش: قاب سبزِ هم‌سو با دکمه‌های خرید شیت،
## v0.4.3 §4 — آیکون تازهٔ کاربر «icon_peddler.png» (نئون سبز، دوره‌گردِ
## شنل‌پوش با فانوس) جای گلیف برداری کیسه — اندازهٔ درست‌نسبت داخل قاب ۵۶×۴۴
func _build_ped_reopen() -> void:
        ped_reopen = Button.new()
        ped_reopen.name = "PedReopenBtn"
        ped_reopen.text = ""
        ped_reopen.focus_mode = Control.FOCUS_NONE
        ped_reopen.custom_minimum_size = Vector2(56, 44)
        ped_reopen.tooltip_text = "فروشگاه دست‌فروش مرموز"
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color("#1f9e46").lerp(Color("#0f6b2c"), 0.35)   # سبزِ دکمهٔ خرید شیت
        sb.set_corner_radius_all(12)
        sb.border_color = Color("#7be389")
        sb.set_border_width_all(2)
        sb.shadow_color = Color(0, 0, 0, 0.55)
        sb.shadow_size = 7
        sb.content_margin_left = 8
        sb.content_margin_right = 8
        ped_reopen.add_theme_stylebox_override("normal", sb)
        var h := sb.duplicate()
        h.bg_color = Color("#27b854").lerp(Color("#12803a"), 0.35)
        h.border_color = Color("#aef2b6")
        ped_reopen.add_theme_stylebox_override("hover", h)
        var hp := sb.duplicate()
        hp.bg_color = Color("#0d5c26")
        ped_reopen.add_theme_stylebox_override("pressed", hp)
        var hv := CenterContainer.new()
        hv.set_anchors_preset(Control.PRESET_FULL_RECT)
        hv.mouse_filter = Control.MOUSE_FILTER_IGNORE
        # v0.4.3 §4 — هنر واقعی دوره‌گرد (۴۳۱×۳۸۹) در قاب سبز؛ KEEP_ASPECT_CENTERED
        # تا نسبت تصویر حفظ شود — هنر پس‌زمینهٔ شفاف دارد و روی سبز می‌نشیند
        var ped_icon := TextureRect.new()
        ped_icon.texture = UiKit.btn_tex("icon_peddler.png")
        # EXPAND_IGNORE_SIZE ضروری است: پیش‌فرض EXPAND_KEEP_SIZE حداقلِ
        # اندازهٔ بافت (۴۳۱×۳۸۹) را تحمیل می‌کرد و آیکون تمام‌صفحه می‌شد!
        ped_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        ped_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        ped_icon.custom_minimum_size = Vector2(36, 32)
        ped_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
        hv.add_child(ped_icon)
        ped_reopen.add_child(hv)
        ped_reopen.set_anchors_preset(Control.PRESET_TOP_LEFT)
        ped_reopen.offset_left = 12
        ped_reopen.offset_top = 138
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
                # v0.2.4 — مقایسهٔ بدون حساسیت به حروف (پیشوند bp + شناسه)
                var k := kind.to_lower()
                if k == "battery":
                        c.draw_rect(Rect2(-11, -6, 20, 12), Color("#3a4150"))
                        c.draw_rect(Rect2(9, -3, 4, 6), Color("#7be389"))
                        c.draw_rect(Rect2(-8, -3.5, 12, 7), Color("#7be389"))
                elif k == "canned":
                        c.draw_rect(Rect2(-9, -9, 18, 18), Color("#9aa4ae"))
                        c.draw_rect(Rect2(-9, -9, 18, 4.5), Color("#c6ced6"))
                        c.draw_rect(Rect2(-9, -3, 18, 6), Color("#e8a13c"))
                        c.draw_rect(Rect2(-9, -3, 18, 6), Color(0, 0, 0, 0.18), false, 1.0)
                        c.draw_rect(Rect2(-9, -9, 18, 18), Color("#5d6570"), false, 1.2)
                elif k == "tesla" or k == "bptesla":
                        c.draw_rect(Rect2(-10, 2, 20, 10), Color("#2c3440"))
                        for k2 in range(4):
                                c.draw_line(Vector2(-7, -k2 * 3), Vector2(7, -k2 * 3), Color("#b0793c"), 2.0, true)
                        c.draw_circle(Vector2.ZERO, 7, Color(0.753, 0.302, 1.0, 0.4))
                        c.draw_circle(Vector2.ZERO, 4.5, Color("#c04dff"))
                        c.draw_circle(Vector2.ZERO, 2, Color("#e8c3ff"))
                elif k == "missile" or k == "bpmissile":
                        c.draw_rect(Rect2(-9, 4, 18, 8), Color("#3a4150"))
                        c.draw_set_transform(Vector2(c.size.x / 2.0, c.size.y / 2.0 - 2), -0.6)
                        Gfx.rr_fill(c, -4, -8, 8, 16, 3, Color("#c9542e"))
                        c.draw_circle(Vector2(0, -8), 2.6, Color("#ffd873"))
                        Gfx.rr_fill(c, -7, 4, 4, 5, 1.5, Color("#e8b54a"))
                elif k == "flame" or k == "bpflame":
                        c.draw_rect(Rect2(-10, 2, 20, 10), Color("#6e2a22"))
                        c.draw_circle(Vector2(0, -4), 6, Color(1, 0.5, 0.15, 0.5))
                        c.draw_circle(Vector2(0, -6), 4, Color("#ffb347"))
                        c.draw_circle(Vector2(0, -8), 2.4, Color("#ffe9a8"))
                draw_set_transform_matrix(Transform2D())

# ================= کاشی فروشگاه — v0.2.4 بخش ۵: کارتِ هم‌اندازه، آیکون دقیقاً مرکز،
# نام و قیمت زیر آیکون با فاصلهٔ مشخص (۲ ستون در عرض ۳۰۰ — بند ۴ v0.2.5 جمع‌وجورتر)
func _make_tile(kind: String, tex_path: String, vec_kind: String) -> Button:
        var b := Button.new()
        b.name = "tile_" + kind
        b.text = ""
        b.focus_mode = Control.FOCUS_NONE
        b.text_direction = Control.TEXT_DIRECTION_RTL
        b.custom_minimum_size = Vector2(112, 110)
        b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
        v.offset_left = 5
        v.offset_top = 6
        v.offset_right = -5
        v.offset_bottom = -5
        v.alignment = BoxContainer.ALIGNMENT_CENTER
        v.add_theme_constant_override("separation", 4)
        v.mouse_filter = Control.MOUSE_FILTER_IGNORE
        b.add_child(v)
        var ic_holder := CenterContainer.new()
        ic_holder.custom_minimum_size = Vector2(0, 44)
        ic_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
        v.add_child(ic_holder)
        if tex_path != "":
                var ic := TextureRect.new()
                ic.texture = _tex(tex_path)
                ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
                ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
                ic.custom_minimum_size = Vector2(40, 40)
                ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
                ic_holder.add_child(ic)
        else:
                var vi := VecIcon.new()
                vi.kind = vec_kind
                vi.custom_minimum_size = Vector2(40, 40)
                vi.mouse_filter = Control.MOUSE_FILTER_IGNORE
                ic_holder.add_child(vi)
        var nm := _rtl(_label("", 12, Color("#eef1fa"), font_semi))
        nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        nm.autowrap_mode = TextServer.AUTOWRAP_OFF
        nm.clip_text = true
        nm.custom_minimum_size = Vector2(0, 19)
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
## v0.2.4 — تب «دستفروش» حذف شد: کالاهای فروشنده فقط در پنجرهٔ خودش دیده می‌شوند؛
## هیچ کالای خریداری‌نشده‌ای از پیشنهادهای فروشنده در فروشگاه اصلی ظاهر نمی‌شود.
func refresh() -> void:
        for t in TFTD.BP_TABS:
                var b: Button = tabs_box.get_node("tab_" + str(t.id))
                var on := tab == str(t.id)
                var sb: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate()
                if on:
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

## ارتفاع ناحیهٔ کاشی‌ها متناسب محتوا — ۲ ستون؛ سقف = دو ردیف کارت،
## بقیه با اسکرول (نه بزرگ‌شدن پنل) تا برج و شخصیت‌ها دیده شوند
func _fit_scroll() -> void:
        var rows := int(ceil(grid.get_child_count() / 2.0))
        # v0.3.2 بخش ۵/۹ — کاشی جمع‌وجور ۱۱۰px؛ سقف ارتفاع ۲۴۰ تا میدان مبارزه دیده شود
        scroll.custom_minimum_size.y = clampf(rows * 110.0 + maxf(0, rows - 1) * 6.0 + 8.0, 0.0, 240.0)

## متن نام/قیمت/وضعیت همهٔ کاشی‌های فروشگاه (هم‌ارز tileStatus مرجع — خط ۲۰۰۹۲)
## توضیح اولین کالای زبانه به‌صورت پیش‌فرض در خط وضعیت می‌ماند (خوانا روی موبایل)
func _refresh_tile_texts() -> void:
        var eco: Economy = world.economy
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
        # پیش‌فرضِ خط وضعیت: توضیح اولین کالای زبانه (لمس/اشاره بعداً جایگزین می‌کند)
        var first_kind := ""
        for d2 in TFTD.BUILD_DEFS:
                if str(d2.tab) == tab and tiles.has(str(d2.kind)):
                        first_kind = str(d2.kind)
                        break
        if first_kind != "":
                show_status(_tile_status(first_kind).tip)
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
## v0.3.4 §5 — وضعیت کاشی مین/تیغ (قیمت/سقف/تعداد فعال)
        if kind == "mine" or kind == "blade":
                var tr_max := int(TFTD.BALANCE.mine_max) if kind == "mine" else int(TFTD.BALANCE.blade_max)
                var tr_price := int(TFTD.BALANCE.mine_price) if kind == "mine" else int(TFTD.BALANCE.blade_price)
                var tr_have := 0
                for tr in world.traps:
                        if is_instance_valid(tr) and tr.ttype == kind:
                                tr_have += 1
                if tr_have >= tr_max:
                        out.price_txt = "سقف پر"
                        out.color = Color(0.8, 0.82, 0.9)
                        out.tip = str(bd_name(kind)) + " — حداکثر " + Gfx.fa_num(tr_max) + " روی نقشه"
                else:
                        out.price_txt = Gfx.fa_num(tr_price)
                        out.tip = (Gfx.fa_num(tr_have) + " عدد فعال • " if tr_have > 0 else "") + str(bd_name(kind)) + " — کلیک = انتخاب محل روی جاده"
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
        # v0.3.4 §4 — رفع باگ اصلی خرید: قبلاً همهٔ سلاح‌ها به weapon_selected می‌رفتند
        # و select_weapon برای سلاحِ ناخریده بی‌صدا return می‌کرد — خرید هرگز از UI
        # انجام نمی‌شد. حالا: مالِ خودت = تجهیز؛ نخریده = خرید (با پیام/گارد پول)
        if kind == "pistol" or kind == "shotgun" or kind == "mg":
                if world != null and world.economy != null and bool(world.economy.weapon_owned.get(kind, false)):
                        weapon_selected.emit(kind)
                else:
                        buy_requested.emit(kind)
                return
        if kind == "mine" or kind == "blade":
                placement_requested.emit(kind)
                return
        if TFTD.TURRETS.has(kind):
                placement_requested.emit(kind)
                return
        buy_requested.emit(kind)

## نام کاشی از BUILD_DEFS — برای وضعیت تله‌ها
func bd_name(kind: String) -> String:
        for d in TFTD.BUILD_DEFS:
                if str(d.kind) == kind:
                        return str(d.name)
        return kind

# ================= افکت‌ها =================
## لرزش/قرمز شدن کاشی هنگام نداشتن پول کافی (هم‌ارز denyBPItem مرجع)
func deny_tile(kind: String) -> void:
        var b: Button = null
        if tiles.has(kind):
                b = tiles[kind]
        if b != null:
                _deny_anim(b)

func deny_stock(idx: int) -> void:
        # v0.2.4 — کارت کالای دستفروش را قرمز/لرزش می‌کند (پنل تکی برای هر کالا)
        if idx >= 0 and idx < ped_rows.size():
                _deny_anim_card(ped_rows[idx])

func _deny_anim(b: Button) -> void:
        b.modulate = Color(1, 0.45, 0.4)
        var tw := create_tween()
        tw.tween_property(b, "modulate", Color(1, 1, 1), 0.5)

func _deny_anim_card(card: Control) -> void:
        card.modulate = Color(1, 0.45, 0.4)
        var tw := create_tween()
        tw.tween_property(card, "modulate", Color(1, 1, 1), 0.5)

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
# ================= همگام‌سازی هر فریم =================
func _process(_delta: float) -> void:
        if world == null:
                return
        var m: String = world.mode
        # پنل فقط در جریان بازی — در منو/باخت/پیروزی مخفی (menu-mode مرجع)
        var gameplay := m == "playing" or m == "intermission" or m == "day"
        # کل لایهٔ فروشگاه در منو مخفی: پنل + کوله + حباب + دکمهٔ شب (menu-mode مرجع)
        root.visible = gameplay
        # v0.3.5 §3 — بستن دیالوگ دستفروش بیرون از گیم‌پلی = آزادسازی درست قفل مودال
        if not gameplay and ped_dialog.visible:
                close_ped_dialog()
        # v0.4.2 §2 — دکمهٔ شب حالا در نوار بالای hud است (hud.night_btn)؛
        # شرط نمایانی‌اش در hud._process همگام می‌شود. اینجا فقط پیل بازگشایی
        # دستفروش — فقط روز، وقتی دیالوگ بسته است
        var ped: Peddler = world.peddler
        ped_reopen.visible = (m == "day" and bool(world.economy.peddler.here)
                and ped.phase == "stay" and not ped_dialog.visible)
        # تازه‌سازی دکمهٔ خرید دیالوگ فروشنده وقتی سکه‌ها عوض شد (غیرفعالی به‌موقع)
        if ped_dialog.visible and int(world.coins) != _ped_coins_sync:
                _ped_coins_sync = int(world.coins)
                _refresh_ped_rows()

## بستن همهٔ رابط‌های شناور (شروع دوبارهٔ بازی)
# ---------- v0.2.9 بند ۶: نوار نصب برجک ----------
func _build_placement_bar() -> void:
        place_bar = PanelContainer.new()
        place_bar.name = "PlacementBar"
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(0.07, 0.11, 0.22, 0.96)
        sb.set_corner_radius_all(14)
        sb.border_color = Color("#e8b54a", 0.6)
        sb.set_border_width_all(1)
        sb.content_margin_left = 12
        sb.content_margin_right = 12
        sb.content_margin_top = 8
        sb.content_margin_bottom = 8
        sb.shadow_color = Color(0, 0, 0, 0.5)
        sb.shadow_size = 8
        place_bar.add_theme_stylebox_override("panel", sb)
        place_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
        place_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
        place_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
        place_bar.offset_bottom = -12
        place_bar.visible = false
        root.add_child(place_bar)

        var h := HBoxContainer.new()
        h.layout_direction = Control.LAYOUT_DIRECTION_RTL
        h.add_theme_constant_override("separation", 10)
        place_bar.add_child(h)

        place_icon = TextureRect.new()
        place_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        place_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        place_icon.custom_minimum_size = Vector2(44, 44)
        h.add_child(place_icon)

        var info := VBoxContainer.new()
        info.add_theme_constant_override("separation", 2)
        info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        h.add_child(info)
        var top := HBoxContainer.new()
        top.add_theme_constant_override("separation", 8)
        info.add_child(top)
        place_name = _rtl(_label("", 13, Color("#eef1fa"), font_bold))
        top.add_child(place_name)
        var pw := HBoxContainer.new()
        pw.add_theme_constant_override("separation", 3)
        var coin_dot := UiKit.Glyph.new()
        coin_dot.kind = "coin"
        coin_dot.col = Color.WHITE
        coin_dot.custom_minimum_size = Vector2(9, 9)
        pw.add_child(coin_dot)
        place_price = _rtl(_label("", 12, UiKit.GOLD, font_bold))
        pw.add_child(place_price)
        top.add_child(pw)
        place_reason = _rtl(_label("", 11, Color("#9fe08a"), font_med))
        place_reason.clip_text = false
        info.add_child(place_reason)

        place_ok_btn = _button("تأیید نصب", 13, UiKit.GREEN_OK.darkened(0.35), Color.WHITE)
        place_ok_btn.custom_minimum_size = Vector2(96, 40)
        place_ok_btn.pressed.connect(func() -> void:
                if world != null:
                        world.audio.click()
                        world.confirm_placement())
        h.add_child(place_ok_btn)

        place_no_btn = _button("انصراف", 13, Color(0.32, 0.2, 0.18), Color("#f3c9c4"))
        place_no_btn.custom_minimum_size = Vector2(78, 40)
        place_no_btn.pressed.connect(func() -> void:
                if world != null:
                        world.audio.click()
                        world.cancel_placement(true))
        h.add_child(place_no_btn)

## گام ۳..۴ — برجک/تله انتخاب شد؛ نوار با نام/قیمت/آیکون ظاهر می‌شود
## v0.3.5 §6 — مین/تیغ هم نوار تأیید/انصراف دارند (قبلاً زود-return می‌شد و روی
## دستگاه لمسی هیچ دکمهٔ تأییدی برای تله ظاهر نمی‌شد)
func show_placement(kind: String) -> void:
        place_kind = kind
        if TFTD.TURRETS.has(kind):
                var td: Dictionary = TFTD.TURRETS[kind]
                place_name.text = str(td.name)
                place_price.text = Gfx.fa_num(int(td.price))
                var icon_path := str(TFTD.TILE_TEX.get(kind, ""))
                place_icon.texture = _tex(icon_path) if icon_path != "" else null
        else:
                var is_mine := kind == "mine"
                place_name.text = "مین" if is_mine else "تیغ خاردار"
                place_price.text = Gfx.fa_num(int(TFTD.BALANCE.mine_price) if is_mine else int(TFTD.BALANCE.blade_price))
                place_icon.texture = null
        place_reason.text = "محل نصب را انتخاب کن..."
        place_reason.add_theme_color_override("font_color", Color("#d7e0f5"))
        place_ok_btn.disabled = true
        place_bar.visible = true
        _place_shown = true
        _place_last_valid = false
        _place_last_reason = ""

## گام ۵..۷ — وضعیت زندهٔ محل: مجاز = دکمهٔ تأیید فعال؛ غیرمجاز = دلیل فارسی مشخص
func set_placement_state(valid: bool, reason: String) -> void:
        if not _place_shown:
                return
        if valid == _place_last_valid and reason == _place_last_reason:
                return
        _place_last_valid = valid
        _place_last_reason = reason
        place_ok_btn.disabled = not valid
        place_reason.text = "محل نصب مجاز است — «تأیید نصب» را بزن" if valid else reason
        place_reason.add_theme_color_override("font_color",
                Color("#9fe08a") if valid else Color("#ffb0a8"))

## پایان نصب/لغو — نوار مخفی می‌شود
func hide_placement() -> void:
        _place_shown = false
        place_bar.visible = false

func hide_overlays_close() -> void:
        panel.visible = false
        collapsed = true
        _apply_collapsed()      # → _sync_open_state → closed → آزادسازی قفل shop
        ped_dialog.visible = false
        hide_bubble()
        hide_placement()

func refresh_all() -> void:
        refresh_backpack()
        if panel.visible and not collapsed:
                refresh()
        if ped_dialog.visible:
                _refresh_ped_rows()
