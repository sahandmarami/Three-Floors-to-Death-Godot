class_name StoryVideoPlayer
extends CanvasLayer
## پخش‌کنندهٔ ویدیوهای سینمایی داستان — بخش ۶ درخواست v0.2.4
## ------------------------------------------------------------------
## کاربر خودش ویدیوهای داستان را آماده می‌کند؛ این نسخه فقط «سیستم پخش» را
## آماده می‌کند و هیچ سکانس جایگزین/تصویر ثابتِ تازه‌ای نمی‌سازد:
##   · VideoStreamPlayer گودو — پخش افقی ۱۶:۹ با لترباکس در قاب ۹۶۰×۵۶۰
##   · صدای ویدیو پشتیبانی می‌شود (تراک صوتی داخل فایل Ogv)
##   · دکمهٔ «رد کردن» + کلید Esc — پرش کامل سکانس
##   · زیرنویس تک‌خطی پایین صفحه — زمان‌بندی هماهنگ با ویدیو (از مانیفست)
##   · انتقال درست به منو/گیم‌پلی بعد از پایان یا ردکردن (سیگنال finished)
##   · پس از بارگذاری سیو، ویدیو دوباره شروع نمی‌شود (continue هرگز پخش نمی‌کند)
##
## محل فایل‌ها و روش افزودن: assets/videos/README.md (مستند پروژه)

signal finished(video_id: String, skipped: bool)

const MANIFEST_PATH := "res://assets/videos/manifest.json"
const VIDEOS_DIR := "res://assets/videos/"

var world: Node = null
var video_id := ""
var on_done: Callable = Callable()

var _player: VideoStreamPlayer
var _black: ColorRect
var _skip_btn: Button
var _sub_box: PanelContainer
var _sub_label: RichTextLabel
var _subs: Array = []               # [{"t": float, "text": ..., "who": ...}]
var _sub_idx := -1
var _ended := false

## خواندن امن مانیفست — نبود فایل/ساختار نامعتبر = {} (بدون کرش، بدون پخش)
static func load_manifest() -> Dictionary:
        if not FileAccess.file_exists(MANIFEST_PATH):
                return {}
        var f := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
        if f == null:
                return {}
        var txt := f.get_as_text()
        f.close()
        var parsed = JSON.parse_string(txt)
        if typeof(parsed) != TYPE_DICTIONARY:
                return {}
        return parsed

## آیا ویدیویی برای این شناسه ثبت شده و فایلش واقعاً موجود است؟
static func has_video(id: String) -> bool:
        var m := load_manifest()
        var e = m.get(id, null)
        if typeof(e) != TYPE_DICTIONARY:
                return false
        var fp := str(e.get("file", ""))
        if fp == "":
                return false
        return ResourceLoader.exists(fp) or FileAccess.file_exists(fp)

static func entry_for(id: String) -> Dictionary:
        var m := load_manifest()
        var e = m.get(id, null)
        return e if typeof(e) == TYPE_DICTIONARY else {}

func _ready() -> void:
        layer = 30                      # بالای همهٔ اورلی‌ها (فروشگاه ۱۰ / داستان ۲۱)
        visible = false

## پخش یک ویدیو — اگر فایل نبود: بدون هیچ تصویر جانشینی، بلافاصله پایان اعلام می‌شود
func play(id: String, done: Callable = Callable()) -> void:
        video_id = id
        on_done = done
        _ended = false
        var e := entry_for(id)
        var fp := str(e.get("file", ""))
        if fp == "" or not (ResourceLoader.exists(fp) or FileAccess.file_exists(fp)):
                print("[StoryVideo] ویدیویی برای «%s» ثبت نشده — پخش رد شد" % id)
                _finish_now(true)
                return
        _build()
        visible = true
        _subs = []
        if typeof(e.get("subs", null)) == TYPE_ARRAY:
                for s in e["subs"]:
                        if typeof(s) == TYPE_DICTIONARY and typeof(s.get("t", null)) in [TYPE_INT, TYPE_FLOAT]:
                                _subs.append({"t": float(s.t), "text": str(s.get("text", "")), "who": str(s.get("who", ""))})
        _subs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t < b.t)
        _sub_idx = -1
        _hide_sub()
        var stream: VideoStream = load(fp)
        if stream == null:
                _finish_now(true)
                return
        _player.stream = stream
        _player.play()

func _build() -> void:
        if _player != null and is_instance_valid(_player):
                return
        _black = ColorRect.new()
        _black.color = Color(0, 0, 0, 1)
        _black.set_anchors_preset(Control.PRESET_FULL_RECT)
        _black.mouse_filter = Control.MOUSE_FILTER_STOP
        add_child(_black)

        # قاب ۱۶:۹ وسط صفحه (۹۶۰×۵۴۰ در فضای ۹۶۰×۵۶۰ — لتربکس ۱۰px بالا/پایین)
        var frame := Control.new()
        frame.name = "VideoFrame"
        frame.set_anchors_preset(Control.PRESET_FULL_RECT)
        frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(frame)
        _player = VideoStreamPlayer.new()
        _player.name = "Player"
        _player.expand = true
        _player.set_anchors_preset(Control.PRESET_FULL_RECT)
        _player.anchor_left = 0.0
        _player.anchor_right = 1.0
        _player.anchor_top = 0.5
        _player.anchor_bottom = 0.5
        _player.offset_top = -270.0
        _player.offset_bottom = 270.0
        _player.offset_left = 0.0
        _player.offset_right = 0.0
        _player.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _player.finished.connect(func() -> void: _finish_now(false))
        frame.add_child(_player)

        # زیرنویس تک‌خطی پایین صفحه — هم‌سبک لایهٔ زیرنویس بازی
        _sub_box = PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(0.024, 0.043, 0.11, 0.72)
        sb.set_corner_radius_all(14)
        sb.border_color = Color(0.435, 0.561, 0.831, 0.55)
        sb.set_border_width_all(1)
        sb.content_margin_left = 20
        sb.content_margin_right = 20
        sb.content_margin_top = 6
        sb.content_margin_bottom = 7
        _sub_box.add_theme_stylebox_override("panel", sb)
        _sub_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
        _sub_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
        _sub_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
        _sub_box.offset_bottom = -14
        _sub_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _sub_label = RichTextLabel.new()
        _sub_label.bbcode_enabled = true
        _sub_label.scroll_active = false
        _sub_label.fit_content = true
        _sub_label.autowrap_mode = TextServer.AUTOWRAP_OFF
        _sub_label.text_direction = Control.TEXT_DIRECTION_RTL
        _sub_label.custom_minimum_size = Vector2(0, 26)
        _sub_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _sub_label.add_theme_font_override("normal_font", load("res://assets/fonts/ttf/Vazirmatn-Bold.ttf"))
        _sub_label.add_theme_font_override("bold_font", load("res://assets/fonts/ttf/Vazirmatn-Bold.ttf"))
        _sub_label.add_theme_font_size_override("normal_font_size", 17)
        _sub_label.add_theme_font_size_override("bold_font_size", 17)
        _sub_label.add_theme_color_override("default_color", Color("#fdf7e3"))
        _sub_box.add_child(_sub_label)
        _sub_box.visible = false
        add_child(_sub_box)

        # دکمهٔ رد کردن — پایین-چپ، ظریف
        _skip_btn = Button.new()
        _skip_btn.text = "رد کردن ›"
        _skip_btn.focus_mode = Control.FOCUS_NONE
        _skip_btn.text_direction = Control.TEXT_DIRECTION_RTL
        _skip_btn.custom_minimum_size = Vector2(120, 40)
        var ksb := StyleBoxFlat.new()
        ksb.bg_color = Color(0.024, 0.043, 0.11, 0.78)
        ksb.set_corner_radius_all(12)
        ksb.border_color = Color(0.435, 0.561, 0.831, 0.6)
        ksb.set_border_width_all(1)
        ksb.content_margin_left = 14
        ksb.content_margin_right = 14
        _skip_btn.add_theme_stylebox_override("normal", ksb)
        var ksh := ksb.duplicate()
        ksh.border_color = Color("#ffd873")
        _skip_btn.add_theme_stylebox_override("hover", ksh)
        _skip_btn.add_theme_stylebox_override("pressed", ksb)
        _skip_btn.add_theme_color_override("font_color", Color("#dbe5fa"))
        _skip_btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
        _skip_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
        _skip_btn.offset_left = 14
        _skip_btn.offset_bottom = -12
        _skip_btn.pressed.connect(func() -> void: _finish_now(true))
        add_child(_skip_btn)

func _unhandled_input(event: InputEvent) -> void:
        if not visible:
                return
        if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
                _finish_now(true)

func _process(_dt: float) -> void:
        if not visible or _player == null:
                return
        # زیرنویس هماهنگ با زمان ویدیو
        if _subs.is_empty():
                return
        var t: float = _player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
        while _sub_idx + 1 < _subs.size() and t >= float(_subs[_sub_idx + 1].t):
                _sub_idx += 1
                _show_sub(_subs[_sub_idx])
        if _sub_idx >= 0 and _sub_idx < _subs.size():
                var cur: Dictionary = _subs[_sub_idx]
                var end_t := float(cur.t) + float(cur.get("dur", 0.0))
                if end_t <= 0.0:
                        end_t = float(_subs[_sub_idx + 1].t) if _sub_idx + 1 < _subs.size() else INF
                if t >= end_t:
                        _hide_sub()

func _show_sub(s: Dictionary) -> void:
        var txt := str(s.get("text", ""))
        if txt == "":
                _hide_sub()
                return
        var who := str(s.get("who", ""))
        var bb := ""
        var colors := {"n": "#ffd9a0", "a": "#ffb03c", "p": "#8fd6ff", "r": "#a8e4a0",
                "b": "#c44dff", "d": "#d8a3ff", "d1": "#d8a3ff", "m": "#7be3c8"}
        if colors.has(who):
                bb = "[color=%s]%s [/color]" % [colors[who], txt]
        else:
                bb = txt
        _sub_label.text = bb
        _sub_box.visible = true

func _hide_sub() -> void:
        if _sub_box != null and is_instance_valid(_sub_box):
                _sub_box.visible = false

## پایان پخش (پایان طبیعی یا ردشدن) — پاکسازی + انتقال به ادامهٔ بازی
func _finish_now(skipped: bool) -> void:
        if _ended:
                return
        _ended = true
        if _player != null and is_instance_valid(_player):
                _player.stop()
        _hide_sub()
        visible = false
        var id := video_id
        var cb := on_done
        video_id = ""
        on_done = Callable()
        finished.emit(id, skipped)
        if cb.is_valid():
                cb.call()

func teardown() -> void:
        _ended = true
        if _player != null and is_instance_valid(_player):
                _player.stop()
        for c in get_children():
                c.queue_free()
        _player = null
        _black = null
        _skip_btn = null
        _sub_box = null
