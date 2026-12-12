class_name SubtitleLayer
extends CanvasLayer
## سیستم یکپارچهٔ زیرنویس فاز ۰٫۲٫۲ — بخش ۳ درخواست کاربر:
##  · همیشه پایین صفحه، وسط‌چین افقی؛ جایگاه ثابت در همهٔ صحنه‌ها
##  · کادر گرد نیمه‌شفاف تیره (کاملاً سیاه نیست) + حاشیهٔ ظریف آبی مرجع (#6f8fd4)
##  · متن روشن با کنتراست، فونت فارسی Vazirmatn، وسطِ عمودی و افقی کادر
##  · «فقط یک خط»: هرگز شکست خط نیست — اول فونت کنترل‌شده کوچک می‌شود،
##    اگر باز جا نشد متن به چند بخشِ متوالی تقسیم می‌شود (هیچ حرفی حذف نمی‌شود)
##  · بخش بعدی با زمان‌بندی درست یا با لمس صفحه (حالت مسدودکنندهٔ دیالوگ)
##  · نام گوینده با رنگ مرجع DLG_WHO در ابتدای همان خط
## v0.2.7 بخش ۱۰ — کنترل توسط ModalGate:
##  · freeze_hide(): هنگام باز شدن پنجرهٔ مودال — موتور زیرنویس منجمد، کادر
##    مخفی، صدای گفتار قطع؛ خط جاری «حافظه» می‌شود و بعد از بستن پنجره از
##    همان نقطه ادامه پیدا می‌کند (هیچ دیالوگی از ابتدا اجرا نمی‌شود)
##  · هر say/enqueue در وضعیت انجماد فقط در صف می‌ماند — تا پایان تعامل
##    هیچ خط جدیدی پشت پنجره نمایش داده نمی‌شود
##  · لمسِ ادامهٔ دیالوگ مسدودکننده در خود این لایه پردازش می‌شود
##    (PROCESS_MODE_ALWAYS) — هم در جریان عادی و هم وقتی دنیا متوقف است

const WHO := {
        "n": {"name": "راوی", "color": "#ffd9a0"},
        "a": {"name": "ارشان", "color": "#ffb03c"},
        "p": {"name": "آرش", "color": "#8fd6ff"},
        "r": {"name": "بی‌سیم", "color": "#a8e4a0"},
        "b": {"name": "نگهبان", "color": "#c44dff"},
        "d": {"name": "دستفروش", "color": "#d8a3ff"},
        "d1": {"name": "دستفروش شنل‌پوش", "color": "#d8a3ff"},
        "m": {"name": "دکتر مریم", "color": "#7be3c8"},
}

signal advanced            # لمسِ ادامهٔ دیالوگ مسدودکننده

var audio: AudioSys = null
var font_bold: FontFile = null            # وزن متن زیرنویس: Medium (بند ۴ v0.2.5 — نه همه‌چیز Bold)

var box: PanelContainer
var rtl_text: RichTextLabel
var _queue: Array = []               # [{text, who, dur, blocking, voice}]
var _show_left := 0.0
var _blocking := false
var _chunk_idx := 0                  # بخش جاری از متن فعلی
var _chunks: Array = []
var _cur_meta := {}
var _font_size := TFTD.SUB_MAX_FONT
var _cur_line_w := 0.0               # عرض اندازه‌گیری‌شدهٔ خط جاری (نام + متن)
var _frozen := false                 # v0.2.7 — انجماد به‌دست ModalGate
var _frozen_left := 0.0              # زمان باقی‌ماندهٔ خط جاری هنگام انجماد
var _frozen_valid := false           # آیا خط جاری برای ادامهٔ بعد از انجماد ذخیره شده؟

func _ready() -> void:
        layer = 7                      # بالای HUD(5) و زیر فروشگاه(10)/اورلی‌ها(20)
        font_bold = load("res://assets/fonts/ttf/Vazirmatn-Medium.ttf")
        box = PanelContainer.new()
        box.name = "SubBox"
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color(0.024, 0.043, 0.11, 0.66)       # نیمه‌شفافِ تیره — توپرِ سیاه نیست
        sb.set_corner_radius_all(16)
        sb.border_color = Color(0.435, 0.561, 0.831, 0.55)  # #6f8fd4 ظریف
        sb.set_border_width_all(1)
        sb.content_margin_left = 22
        sb.content_margin_right = 22
        sb.content_margin_top = 7
        sb.content_margin_bottom = 8
        sb.shadow_color = Color(0, 0, 0, 0.35)
        sb.shadow_size = 8
        box.add_theme_stylebox_override("panel", sb)
        box.visible = false
        box.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(box)
        rtl_text = RichTextLabel.new()
        rtl_text.bbcode_enabled = true
        rtl_text.scroll_active = false
        rtl_text.autowrap_mode = TextServer.AUTOWRAP_OFF    # قانون تک‌خطی
        rtl_text.fit_content = true
        rtl_text.text_direction = Control.TEXT_DIRECTION_RTL
        rtl_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
        rtl_text.custom_minimum_size = Vector2(0, 24)
        rtl_text.add_theme_font_override("normal_font", font_bold)
        rtl_text.add_theme_font_override("bold_font", font_bold)
        rtl_text.add_theme_font_size_override("normal_font_size", int(TFTD.SUB_MAX_FONT))
        rtl_text.add_theme_font_size_override("bold_font_size", int(TFTD.SUB_MAX_FONT))
        rtl_text.add_theme_color_override("default_color", Color("#fdf7e3"))  # متن مرجع dlg
        box.add_child(rtl_text)
        set_process(false)
        # v0.2.7 بخش ۱۰ — این لایه باید هنگام توقفِ دنیا هم قابل‌کنترل باشد
        # (لمسِ ادامه + کنترل انجماد توسط ModalGate)؛ موتور نمایش خودش با
        # freeze_hide/thaw مدیریت می‌شود، نه با توقفِ درختی
        process_mode = Node.PROCESS_MODE_ALWAYS

# ---------------- چیدمان ثابت ----------------
## کادر پایین‌وسط در فضای طراحی ۹۶۰×۵۶۰ (استرچ از خودش موبایل را هندل می‌کند).
## از اندازهٔ پنجرهٔ واقعی استفاده نمی‌کنیم تا با stretch قاطی نشود.
func _place_box() -> void:
        var w := clampf(_cur_line_w + 46.0, 130.0, TFTD.SUB_MAX_W)
        var h := clampf(_font_size * 1.65 + 16.0, 42.0, 64.0)
        box.size = Vector2(w, h)
        box.position = Vector2((TFTD.W - w) / 2.0, TFTD.H - TFTD.SUB_BOTTOM - h)

# ---------------- API ----------------
## نمایش یک خط (به صف یعنی «جایگزینِ» جریان فعلی — مثل setAnnounce مرجع).
## blocking=true → لمس صفحه بخش/خط بعدی را می‌آورد (دیالوگ داستانی/فروشنده).
## v0.2.7 — در وضعیت انجماد (پنجرهٔ مودال باز) هیچ خطی نمایش داده نمی‌شود؛
## درخواست فقط در صف می‌ماند و بعد از thaw به‌ترتیب پخش می‌شود.
func say(text: String, who := "", voice_key := "", blocking := false, dur := 0.0) -> float:
        if _frozen:
                _queue.append({"text": text, "who": who, "voice": voice_key, "blocking": blocking, "dur": dur})
                return 0.0
        var total: float = _start_line(text, who, voice_key, blocking, dur)
        return total

## افزودن به صف بدون قطع خط جاری (برای دیالوگ‌های چندخطی متوالی)
func enqueue(text: String, who := "", voice_key := "", blocking := true, dur := 0.0) -> void:
        if _frozen:
                _queue.append({"text": text, "who": who, "voice": voice_key, "blocking": blocking, "dur": dur})
                return
        if not _queue.is_empty() or visible_line():
                _queue.append({"text": text, "who": who, "voice": voice_key, "blocking": blocking, "dur": dur})
        else:
                _start_line(text, who, voice_key, blocking, dur)

func hide_now() -> void:
        _queue.clear()
        _chunks.clear()
        _cur_meta = {}
        _show_left = 0.0
        _blocking = false
        _frozen_valid = false            # v0.2.7 — حافظهٔ خط منجمد هم پاک شود
        set_process(false)
        box.visible = false
        if audio != null:
                audio.voice_stop()

func visible_line() -> bool:
        return box.visible and not _frozen

func is_blocking() -> bool:
        return _blocking and box.visible and not _frozen

# ---------------- انجماد/آب‌شدن — فقط ModalGate صدا می‌زند (بخش ۱۰ v0.2.7) ----------------
## منجمد کردن کامل + مخفی‌سازی: هیچ زیرنویسی پشت پنجرهٔ مودال دیده نمی‌شود.
## خط جاری با زمان باقی‌مانده‌اش حافظه می‌شود — بعد از thaw از همان نقطه ادامه.
func freeze_hide() -> void:
        if _frozen:
                return
        _frozen = true
        _frozen_valid = box.visible
        _frozen_left = _show_left
        set_process(false)
        box.visible = false
        if audio != null:
                audio.voice_stop()

## بازگشت به حالت عادی — خط جاریِ حافظه‌شده ادامه پیدا می‌کند، سپس صف.
## (اگر هنگام انجماد خطی در صف گذاشته شده — مثل نتیجهٔ کوک بی‌سیم — همان‌جا
## شروع می‌شود؛ فقط پس از پایان تعامل مودال نمایش داده می‌شود)
func thaw() -> void:
        if not _frozen:
                return
        _frozen = false
        if _frozen_valid:
                _frozen_valid = false
                box.visible = true
                _show_left = maxf(_frozen_left, 0.35)
                set_process(true)
        elif not _queue.is_empty():
                # خط‌های صف‌شده در وضعیت انجماد — حالا (بعد از پنجره) پخش می‌شوند
                var nxt: Dictionary = _queue.pop_front()
                _start_line(str(nxt.text), str(nxt.get("who", "")), str(nxt.get("voice", "")),
                        bool(nxt.get("blocking", true)), float(nxt.get("dur", 0.0)))
        elif box.visible:
                box.visible = false
                set_process(false)
        else:
                set_process(true)          # بدون کار معلق — _process خودش خاموش می‌شود

func is_frozen() -> bool:
        return _frozen

func advance() -> void:
        if not box.visible:
                return
        if _chunk_idx < _chunks.size() - 1:
                _show_line_chunk(_chunk_idx + 1)
        elif not _queue.is_empty():
                var nxt: Dictionary = _queue.pop_front()
                _start_line(str(nxt.text), str(nxt.get("who", "")), str(nxt.get("voice", "")),
                        bool(nxt.get("blocking", true)), float(nxt.get("dur", 0.0)))
        else:
                hide_now()
                advanced.emit()

## لمس/کلیک برای ادامه — فقط در حالت مسدودکننده مصرف می‌شود
func handle_tap() -> bool:
        if _frozen:
                return false
        if not is_blocking():
                return false
        advance()
        return true

## v0.2.7 بخش ۱۰ — لمس ادامهٔ دیالوگ در خود لایه (ALWAYS):
## هم در گیم‌پلی عادی و هم وقتی دنیا برای تعامل مودال متوقف است کار می‌کند —
## اما در وضعیت انجماد (زیرنویس مخفی) مصرف نمی‌شود تا پنجرهٔ مودال اختلال نگیرد.
func _unhandled_input(event: InputEvent) -> void:
        if _frozen or not is_blocking():
                return
        var tap: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
                or (event is InputEventScreenTouch and event.pressed)
        if tap:
                advance()
                get_viewport().set_input_as_handled()

# ---------------- موتور نمایش ----------------
func _start_line(text: String, who: String, voice_key: String, blocking: bool, dur: float) -> float:
        if text.is_empty():
                return 0.0
        _cur_meta = {"who": who, "voice": voice_key, "blocking": blocking}
        _blocking = blocking
        _chunk_idx = 0
        _chunks = _split_chunks(text, who)
        var speak_dur := 0.0
        if audio != null:
                speak_dur = audio.speak(text, who, voice_key)
        _show_line_chunk(0, speak_dur)
        if speak_dur > 0.0:
                if _chunks.size() == 1:
                        return speak_dur
                return speak_dur + (_chunks.size() - 1) * 2.2
        var est := 0.0
        for ch in _chunks:
                est += _chunk_dur(str(ch))
        return est

## یک بخش را در همان کادر تک‌خطی نشان بده
func _show_line_chunk(idx: int, speak_dur := 0.0) -> void:
        _chunk_idx = idx
        var who := str(_cur_meta.get("who", ""))
        var txt := str(_chunks[idx])
        var bb := ""
        var color: Color = Color("#fdf7e3")
        if WHO.has(who):
                var wd: Dictionary = WHO[who]
                color = Color(str(wd.color))
                bb = "[color=#" + color.lightened(0.25).to_html(false) + "]" + str(wd.name) + ": [/color]"
        rtl_text.text = ""
        rtl_text.append_text(bb + "[color=#" + Color("#fdf7e3").to_html(false) + "]" + _bb_escape(txt) + "[/color]")
        _font_size = _fit_font(txt, who)
        rtl_text.add_theme_font_size_override("normal_font_size", int(_font_size))
        rtl_text.add_theme_font_size_override("bold_font_size", int(_font_size))
        # عرض خط از متر با فونت گودو — بدون انتظار برای layout
        _cur_line_w = _measure_line(txt, who, _font_size)
        box.visible = true
        _place_box()
        var d := speak_dur
        if d <= 0.0:
                d = _chunk_dur(txt)
                if audio != null and _chunks.size() == 1 and _cur_meta.has("voice") and str(_cur_meta.voice) == "":
                        # بلیپ شروع گفتار وقتی کلیپی نیست (مُد بلِیپ مرجع)
                        for i in range(3):
                                audio.blip(who)
        _show_left = maxf(d, TFTD.SUB_MIN_DUR)
        set_process(true)

func _chunk_dur(txt: String) -> float:
        return maxf(TFTD.SUB_MIN_DUR, 0.55 + txt.length() * TFTD.SUB_CHAR_MS / 1000.0)

func _process(dt: float) -> void:
        if _frozen:
                return
        if not box.visible:
                set_process(false)
                return
        _show_left -= dt
        if _show_left <= 0.0:
                if _chunk_idx < _chunks.size() - 1:
                        _show_line_chunk(_chunk_idx + 1)
                elif not _queue.is_empty():
                        var nxt: Dictionary = _queue.pop_front()
                        _start_line(str(nxt.text), str(nxt.get("who", "")), str(nxt.get("voice", "")),
                                bool(nxt.get("blocking", true)), float(nxt.get("dur", 0.0)))
                else:
                        hide_now()
                        advanced.emit()

# ---------------- قلم‌کشی تک‌خطی ----------------
func _bb_escape(s: String) -> String:
        return s.replace("[", "［").replace("]", "］")

## عرض متن در فونت پایه — اگر جا نشد فونت کوچک می‌شود؛ اگر باز نشد → تقسیم
## (فضای طراحی ثابت ۹۶۰ — نه پنجرهٔ واقعی)
func _fit_font(txt: String, who: String) -> float:
        var max_w := TFTD.SUB_MAX_W - 46.0 - _prefix_w(who)
        var sz := TFTD.SUB_MAX_FONT
        while sz > TFTD.SUB_MIN_FONT:
                if _measure_text(txt, sz) <= max_w:
                        return sz
                sz -= 0.5
        return TFTD.SUB_MIN_FONT

## عرض اندازه‌گیری‌شدهٔ یک رشتهٔ فارسی در فونت بولد با اندازهٔ مشخص
func _measure_text(txt: String, sz: float) -> float:
        return font_bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(maxf(8.0, sz))).x

func _prefix_w(who: String) -> float:
        if WHO.has(who):
                return _measure_text(str(WHO[who].name) + ": ", TFTD.SUB_MIN_FONT) + 4.0
        return 0.0

## عرض کامل خط جاری (پیشوند نام + متن) در فونت انتخاب‌شده
func _measure_line(txt: String, who: String, sz: float) -> float:
        return _prefix_w(who) + _measure_text(txt, sz)

## تقسیم به بخش‌های متوالی — در مرز واژه؛ هیچ حرفی حذف/بریده نمی‌شود
func _split_chunks(text: String, who: String) -> Array:
        var max_w := TFTD.SUB_MAX_W - 46.0 - _prefix_w(who)
        var words := text.split(" ")
        var chunks: Array = []
        var cur := ""
        for w in words:
                var probe := (cur + " " + w) if cur != "" else w
                if _measure_text(probe, TFTD.SUB_MIN_FONT) > max_w and cur != "":
                        chunks.append(cur)
                        cur = w
                else:
                        cur = probe
        if cur != "":
                chunks.append(cur)
        return chunks

## هشدار اعلان‌گونهٔ کوتاه از طریق زیرنویس (برای پیام‌های داستانی)
func bark(text: String, who := "a", voice_key := "") -> void:
        say(text, who, voice_key, false)
