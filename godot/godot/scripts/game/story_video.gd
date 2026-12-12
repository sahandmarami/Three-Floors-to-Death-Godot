class_name StoryVideoPlayer
extends CanvasLayer
## پخش‌کنندهٔ ویدیوهای سینمایی داستان — بخش ۶ درخواست v0.2.4 + بند ۲ v0.2.5 + اصلاح هنگ v0.2.6
## ------------------------------------------------------------------
## ویدیوی نهایی سینمایی کاربر (Ogg Theora) در همین لایه پخش می‌شود:
##   · VideoStreamPlayer گودو — پخش افقی ۱۶:۹ بدون کشیدگی در قاب ۹۶۰×۵۴۰
##   · صدای ویدیو پشتیبانی می‌شود — موسیقی بازی هم‌زمان قطع
##   · دکمهٔ «رد کردن» + کلید Esc — پرش کامل سکانس
##   · زیرنویس تک‌خطی پایین صفحه — زمان‌بندی هماهنگ با ویدیو (از مانیفست)
##   · پخش فهرستی: «files» یا «file»؛ قطعهٔ اول هم‌زمان و بقیه «با بارگذاری رشته‌ای»
##     پیش‌بارگذاری می‌شوند — هیچ انسدادِ طولانی روی رشتهٔ اصلی (اولین اجرا/اندروید)
##
## اصلاحات ضدهنگ v0.2.6 (ریشه‌ای — بر اساس الگوهای شناخته‌شدهٔ گودو):
##   ۱) هرگز درون خودِ سیگنال finished پخش‌کننده، stream عوض/stop نمی‌شود؛
##      انتقال قطعه‌ها و پایان سکانس همیشه call_deferred می‌شود.
##   ۲) بعد از هر قطعه، stream قبلی آزاد می‌شود (stream=null) — حافظهٔ رمزگشا رشد نمی‌کند.
##   ۳) نگهبان پخش: اگر قطعه بیش از طول مجازش پخش بماند یا پخش بدون پایان قطع شود،
##      خودکار قطعهٔ بعدی/پایان سکانس اجرا می‌شود — بازی هرگز در سینما قفل نمی‌ماند.
##   ۴) پایان/ردکردن تضمین‌شده: حتی اگر سیگنال finished نیاید، نگهبان مسیر انتقال به
##      گیم‌پلی را باز می‌کند؛ دکمهٔ رد کردن همیشه کار می‌کند.
##   · پس از بارگذاری سیو، ویدیو دوباره شروع نمی‌شود (continue هرگز پخش نمی‌کند)
##
## محل فایل‌ها و روش افزودن: assets/videos/README.md (مستند پروژه)

signal finished(video_id: String, skipped: bool)

const MANIFEST_PATH := "res://assets/videos/manifest.json"
const VIDEOS_DIR := "res://assets/videos/"
const CHUNK_WATCHDOG := 15.0          # سقف قطعهٔ بدون طول معلوم (قطعه‌ها ≤۸ ثانیه‌اند)
const STALL_GRACE := 1.6              # تأخیر مجاز بین قطعه‌ها پیش از دخالت نگهبان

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
var _paths: Array = []              # مسیر قطعه‌ها — بارگذاری تدریجی
var _streams: Array = []            # [VideoStream|null] — آماده/در حال بارگذاری
var _pl_idx := 0
var play_t := 0.0                   # زمان پخش جاری قطعهٔ فعلی — مبنای زیرنویس
var _chunk_t := 0.0                 # زمان سپری‌شدهٔ قطعهٔ فعلی برای نگهبان
var _ended_grace := 0.0             # زمان از توقفِ بی‌پایانِ قطعهٔ فعلی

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
## (پشتیبانی از «file» تکی و «files» فهرستی)
static func has_video(id: String) -> bool:
        var m := load_manifest()
        var e = m.get(id, null)
        if typeof(e) != TYPE_DICTIONARY:
                return false
        var fp := str(e.get("file", ""))
        if fp != "":
                return ResourceLoader.exists(fp) or FileAccess.file_exists(fp)
        var fl = e.get("files", null)
        if typeof(fl) == TYPE_ARRAY and fl.size() > 0:
                return FileAccess.file_exists(str(fl[0])) or ResourceLoader.exists(str(fl[0]))
        return false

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
        # --- فهرست مسیرها (تک‌فایل یا چندقطعه‌ای) ---
        _paths = []
        _streams = []
        _pl_idx = 0
        if typeof(e.get("files", null)) == TYPE_ARRAY:
                for fp2 in e["files"]:
                        var f2 := str(fp2)
                        if f2 != "" and (ResourceLoader.exists(f2) or FileAccess.file_exists(f2)):
                                _paths.append(f2)
        else:
                var fp := str(e.get("file", ""))
                if fp != "" and (ResourceLoader.exists(fp) or FileAccess.file_exists(fp)):
                        _paths.append(fp)
        if _paths.is_empty():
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
        # قطعهٔ اول هم‌زمان — بقیه در پس‌زمینه (بدون انسداد رشتهٔ اصلی)
        _streams.resize(_paths.size())
        _streams[0] = load(_paths[0])
        _start_stream(0)
        for i in range(1, _paths.size()):
                ResourceLoader.load_threaded_request(_paths[i])

## شروع قطعهٔ i — جریان آن باید آماده باشد؛ اگر نه، بار هم‌زمان کوتاه
func _start_stream(i: int) -> void:
        if i < 0 or i >= _paths.size():
                _finish_now(false)
                return
        _pl_idx = i
        play_t = 0.0
        _chunk_t = 0.0
        _ended_grace = 0.0
        var st: VideoStream = _streams[i]
        if st == null:
                if ResourceLoader.load_threaded_get_status(_paths[i]) == ResourceLoader.THREAD_LOAD_LOADED:
                        st = ResourceLoader.load_threaded_get(_paths[i])
                else:
                        st = load(_paths[i])          # fallback هم‌زمانِ کوتاه
                _streams[i] = st
        # آزادسازی رمزگشای قطعهٔ قبلی — v0.2.6 ضد نشت/هنگ
        if _player.stream != null:
                _player.stream = null
        _player.stream = st
        _player.play()

## ساخت ظاهر سینما — یک‌بار: پس‌زمینهٔ مشکی + قاب ۱۶:۹ + زیرنویس + دکمهٔ رد کردن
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
        _player.finished.connect(_on_stream_finished)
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
        _sub_label.add_theme_font_override("normal_font", load("res://assets/fonts/ttf/Vazirmatn-Medium.ttf"))
        _sub_label.add_theme_font_override("bold_font", load("res://assets/fonts/ttf/Vazirmatn-Medium.ttf"))
        _sub_label.add_theme_font_size_override("normal_font_size", 17)
        _sub_label.add_theme_font_size_override("bold_font_size", 17)
        _sub_label.add_theme_color_override("default_color", Color("#fdf7e3"))
        _sub_box.add_child(_sub_label)
        _sub_box.visible = false
        add_child(_sub_box)

        # دکمهٔ رد کردن — پایین-چپ، ظریف؛ همیشه کار می‌کند (حتی اگر پخش گیر کند)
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

## انتقال قطعه — همیشه خارج از سیگنالِ پخش‌کننده اجرا می‌شود (اصلاح هنگ)
func _advance_after_finished() -> void:
        if _ended:
                return
        var nxt := _pl_idx + 1
        if nxt < _paths.size():
                _start_stream(nxt)
        else:
                _finish_now(false)

## پایان هر قطعه — فقط زمان‌بندی معوق ثبت می‌کند؛ کار واقعی deferred
func _on_stream_finished() -> void:
        if _ended:
                return
        _ended_grace = -1.0            # انتقال در صف است — نگهبان دخالت نکند
        call_deferred("_advance_after_finished")

func _unhandled_input(event: InputEvent) -> void:
        if not visible:
                return
        if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
                _finish_now(true)

func _process(dt: float) -> void:
        if not visible or _player == null:
                return
        if _player.is_playing():
                play_t += dt
                _chunk_t += dt
                _ended_grace = 0.0
        else:
                # پخش قطع شده ولی finished نیامده — مهلت کوتاه؛ بعدش نگهبان
                if not _ended and _ended_grace >= 0.0:
                        _ended_grace += dt
                        if _ended_grace > STALL_GRACE:
                                print("[StoryVideo] نگهبان: قطعهٔ %d بی‌پایان متوقف شد — انتقال اجباری" % _pl_idx)
                                _ended_grace = -1.0
                                call_deferred("_advance_after_finished")
        # نگهبان طول قطعه — اگر سیگنال finished هرگز نیاید (رفتار نادرست دستگاه/درایور)
        if not _ended and _ended_grace >= 0.0 and _chunk_t > CHUNK_WATCHDOG:
                print("[StoryVideo] نگهبان: قطعهٔ %d از حد مجاز طولانی‌تر شد — انتقال اجباری" % _pl_idx)
                _ended_grace = -1.0
                _player.stop()
                call_deferred("_advance_after_finished")
        # زیرنویس هماهنگ با زمان ویدیو
        if _subs.is_empty():
                return
        var t: float = play_t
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
## نکتهٔ ضدهنگ: بدنهٔ واقعی deferred است تا اگر از درون زنجیرهٔ سیگنال finished
## صدا زده شده باشیم، stop() و آزادسازی در فریم بعدی انجام شود نه درون سیگنال.
func _finish_now(skipped: bool) -> void:
        if _ended:
                return
        _ended = true
        _do_finish.call_deferred(skipped)

func _do_finish(skipped: bool) -> void:
        _paths = []
        _streams = []                  # همهٔ مرجع‌ها آزاد — حافظه کامل تخلیه
        _pl_idx = 0
        play_t = 0.0
        _chunk_t = 0.0
        _ended_grace = 0.0
        if _player != null and is_instance_valid(_player):
                _player.stop()
                _player.stream = null  # رمزگشا و بافرهای ویدیو آزاد می‌شوند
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
        _paths = []                    # فهرست پخش هم کامل پاک می‌شود
        _streams = []
        _pl_idx = 0
        play_t = 0.0
        _chunk_t = 0.0
        _ended_grace = 0.0
        if _player != null and is_instance_valid(_player):
                _player.stop()
                _player.stream = null
        for c in get_children():
                c.queue_free()
        _player = null
        _black = null
        _skip_btn = null
        _sub_box = null
        visible = false
