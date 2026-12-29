class_name StorySys
extends CanvasLayer
## v0.4.4 — موتور دیالوگ فصل ۱ با صدای واقعی ۱۰۲ خط — بازنویسی بر پایهٔ دو CSV کاربر:
##   dialogue_index.csv (۱۰۰ خط آرش/آرشان/راوی) + sellers_index.csv (۱۷ خط چهار فروشنده)
##   + دو پیام رادیویی ۰۵۳/۰۷۴ — همهٔ متن/گوینده/فایل/پوشه از DialogueData (تولید از CSV).
## ----------------------------------------------------------------------
## بند ۱ دستور: پخش خط‌به‌خط ۱..۱۰۲ دقیقاً بر اساس شمارهٔ خط و پوشهٔ صحنه؛
##   موقعیت شخصیت‌ها: آرش پای برج (زمین) و آرشان بالای برج (بام) — همان صحنهٔ بازی.
## بند ۲ دستور: صف ترتیبی مرکزی FIFO + تنها یک AudioStreamPlayer دیالوگ
##   (audio.dialogue_voice_player)؛ هر خط/اتفاق کامل پخش می‌شود و بعدی شروع می‌شود؛
##   هیچ‌وقت دیالوگ با فروشنده/رادیو هم‌زمان نمی‌شود؛ دکمهٔ «بعدی/رد کردن» اول
##   audio.dialogue_stop() می‌زند (قطع کامل) و بعد خط بعدی اجرا می‌شود؛
##   باز شدن فروشگاه/دستفروش، فعال شدن کوک رادیو یا شروع موج بعدی تا خالی شدن
##   کامل صف منتظر می‌مانند (busy() → گیت‌های hud/world).
## بند ۳ دستور: نوار دیالوگ پایین صفحه با کارت عکس گوینده — ساخت در hud.gd،
##   محتوا/پیشروی از همین‌جا کنترل می‌شود.
## صحنه‌ها: ۰۱ شروع شب ۱ (پس از اینترنو) · ۰۲ صبح بعد از شب ۱ · ۰۳ فروشنده ۱ (شنل‌پوش)
##   · ۰۴ فروشنده ۲ (کلاه‌لبه‌گرد) + انتخاب شب ۳ (۰۵a بررسی/۰۵b استراحت)
##   · ۰۶ پیام نیمه + فروشنده ۳ (ماسک‌دار) · ۰۷ کوک رادیو (۱۰۴٫۵) · ۰۸ شب ۵ خاموشی
##   · ۰۹ آخرین شب + فروشنده ۴ (بارانی‌زرد)

signal decision_chosen(id: String, key: String)

var world: Node = null

# ---------- رجیستری قدیمی — فقط سه خط سینماییِ پایان فصل (کلیپ‌های t30) ----------
const DLG := {
        "CH1_N06_END_01": {"who": "a", "v": "t30a1", "text": "برج داره می‌ریزه! سریع، باید از اینجا بریم!"},
        "CH1_N06_END_02": {"who": "a", "v": "t30a2", "text": "طناب رو بگیر! من ماشین رو آماده کردم. زود باش، وقت نداریم!"},
        "CH1_N06_END_03": {"who": "n", "v": "t30n1", "text": "آن‌ها درست پیش از فروریختن برج فرار کردند؛ اما راه پناهگاه هنوز طولانی بود."},
}
const CH_END := ["CH1_N06_END_01", "CH1_N06_END_02", "CH1_N06_END_03"]
const CH_END_MSG := "فصل اول به پایان رسید. مقصد بعدی: منطقهٔ صنعتی و مه."

## صبحِ بعد از هر موج → صحنهٔ CSV (فروشنده‌ها با ظاهر کاربر: ۱=شنل‌پوش ۲=کلاه‌لبه‌گرد
## ۳=ماسک‌دار ۴=بارانی‌زرد — ورودشان گام «peddler» همان صحنه است)
const MORNING_SCENE := {
        1: "02_sobh_baad_shab1",
        2: "03_baad_shab2_forooshande1",
        3: "04_baad_shab3_anten_fanoos",
        4: "06_baad_shab4_payam_nesfe",
        5: "09_ghabl_shab6_akharin_shab",
}
## زنجیرهٔ پس از بسته‌شدن پنجرهٔ دستفروش — صحنهٔ ۶ (پیام نیمه) → صحنهٔ ۷ (کوک رادیو)
const CHAIN_AFTER_SHOP := {"06_baad_shab4_payam_nesfe": "07_kook_radio"}

## کلیدهای قدیمی زیرنویس → کلید کارت نوار دیالوگ (خطوط سینمایی پایان فصل)
const LEGACY_WHO := {"a": "ارشان", "p": "آرش", "n": "راوی", "r": "رادیو",
        "d": "دستفروش", "d1": "شنل‌پوش", "b": "نگهبان", "m": "دکتر مریم"}

# ---------- صف ترتیبی مرکزی (FIFO) ----------
var _queue: Array = []            # گام‌ها: line | peddler | decision | shop | radio | call
var _chain := ""                  # صحنهٔ پس از بسته‌شدن دستفروش (۰۶ → ۰۷)
var _scene_done := Callable()     # پایان کل زنجیرهٔ صحنهٔ جاری
var scene_running := ""           # پوشهٔ صحنهٔ در حال اجرا (برای گام shop — بازدید ۱ تسلا)
var _state := "idle"              # idle | line | wait
var _line := {}                   # خط جاریِ نمایش داده‌شده
var _left := 0.0                  # زمان باقی‌ماندهٔ خط جاری
var _voice_started := false       # آیا کلیپ واقعی پخش شد؟ (نبود → تخمین CSV)
var _between := 0.0               # مکث کوتاه بین دو خط
var _decision_open := false
var _radio_wait := false          # منتظر حل‌شدن معمای کوک رادیو
var _shop_wait := false           # منتظر بسته‌شدن پنجرهٔ دستفروش
var _seen := {}                   # ضدتکرار خط در یک اجرا
var _queued_play := {}            # سازگاری v0.2.4 — دیالوگ قدیمیِ به‌تعویق‌افتاده
var _lines_by_num := {}           # شمارهٔ خط → ردیف DialogueData
## فقط تست/دمو — true = هیچ صحنه‌ای شروع نمی‌شود و play() فوراً on_done را صدا می‌زند
var suppress := false

func _ready() -> void:
        layer = 21                      # هم‌سطح کارت تصمیم — بالای اورلی‌های HUD (20)
        visible = true
        process_mode = Node.PROCESS_MODE_ALWAYS
        for L in DialogueData.LINES:
                _lines_by_num[int(L.n)] = L

# ============================================================ وضعیت — گیت‌های رابط
## صف/دیالوگ مشغول است؟ فروشگاه/رادیو/موج بعدی تا false شدن این صبر می‌کنند (بند ۲)
func busy() -> bool:
        if _decision_open or _radio_wait or _shop_wait:
                return true
        if not _queue.is_empty() or _state != "idle":
                return true
        return world != null and world.audio != null and world.audio.dialogue_playing()

func radio_puzzle_active() -> bool:
        return _radio_wait              # دکمهٔ رادیو فقط در همین بازه دیده می‌شود

# ============================================================ صحنه‌ها
## شروع یک صحنهٔ CSV — گام‌ها به صف اضافه و ترتیبی اجرا می‌شوند
func play_scene(folder: String, on_done: Callable = Callable()) -> void:
        if suppress:
                return
        if busy():
                push_warning("[Story] صف مشغول است — صحنه شروع نشد: " + folder)
                return
        _scene_done = on_done
        _chain = str(CHAIN_AFTER_SHOP.get(folder, ""))
        scene_running = folder
        for s in DialogueData.SCENES.get(folder, []):
                match str(s.get("t", "")):
                        "lines":
                                for n in range(int(s.get("from", 0)), int(s.get("to", 0)) + 1):
                                        _queue.append({"t": "line", "n": n})
                        "peddler":
                                _queue.append({"t": "peddler", "look": int(s.get("look", 0))})
                        _:
                                _queue.append({"t": str(s.get("t", ""))})

## صبحِ بعد از موج — همان نقطهٔ اتصال قدیمی (تأخیر ۱٫۲ ثانیه + صبرِ ضدتعارض)
func after_wave(w: int) -> void:
        var folder: String = str(MORNING_SCENE.get(w, ""))
        if folder == "":
                return
        _schedule_scene(folder, 1.2)

func _schedule_scene(folder: String, delay: float) -> void:
        get_tree().create_timer(delay, false).timeout.connect(func() -> void:
                if not is_instance_valid(self) or world == null:
                        return
                var blocked: bool = world.mode != "day" or world.paused or _decision_open
                if not blocked and world.events != null:
                        blocked = not world.events.is_idle()
                if blocked:
                        _schedule_scene(folder, 2.0)   # هیچ رویداد صبحی گم نمی‌شود — فقط صبر
                else:
                        play_scene(folder))

## صف قدیمی (سه خط پایان فصل با کلیپ‌های سینمایی) — همان امضای قبل
func play(ids: Array, on_done: Callable = Callable()) -> void:
        if suppress:
                # تست/دمو — زنجیرهٔ پایان فصل بدون دیالوگ ادامه می‌یابد
                for id in ids:
                        _seen[str(id)] = true
                if on_done.is_valid():
                        on_done.call()
                return
        var ev: EventManager = world.events if world != null and world.get("events") != null else null
        if ev != null:
                if not ev.is_idle() and not ev.is_owner("peddler") and not ev.is_owner("story"):
                        if _queued_play.is_empty():
                                _queued_play = {"ids": ids, "on_done": on_done}
                                ev.enqueue("story", EventManager.St.DIALOGUE_ACTIVE, _play_queued)
                        return
                if ev.is_idle() and not ev.is_owner("story"):
                        ev.acquire("story", EventManager.St.DIALOGUE_ACTIVE)
        var q: Dictionary = _queued_play
        _queued_play = {}
        var ids2: Array = ids
        var done2: Callable = on_done
        if not q.is_empty():
                ids2 = q.get("ids", ids)
                done2 = q.get("on_done", on_done)
        var first := true
        for id in ids2:
                var L: Dictionary = DLG.get(str(id), {})
                if L.is_empty() or _seen.has(str(id)):
                        continue
                _seen[str(id)] = true
                _queue.append({"t": "legacy", "id": str(id), "first": first})
                first = false
        _scene_done = done2

func _play_queued() -> void:
        var q: Dictionary = _queued_play
        _queued_play = {}
        if q.is_empty():
                return
        if world != null:
                world.events.release("story")
        play(q.get("ids", []), q.get("on_done", Callable()))

## بازنشانی کامل (منو/شروع دوباره) — هیچ صدایی و هیچ خطی باقی نمی‌ماند
func reset_queue() -> void:
        _queue.clear()
        _line = {}
        _state = "idle"
        _decision_open = false
        _radio_wait = false
        _shop_wait = false
        _chain = ""
        _scene_done = Callable()
        scene_running = ""
        _seen.clear()
        _queued_play = {}
        _between = 0.0
        if world != null and world.audio != null:
                world.audio.dialogue_stop()
        if world != null and world.hud != null:
                world.hud.dialogue_hide()

# ============================================================ حلقهٔ صف
func _process(dt: float) -> void:
        if world == null:
                return
        if world.paused:
                return                          # منوی توقف — تایتر خط هم می‌ایستد
        if _state == "line":
                # صدا تمام شده؟ حداکثر مکث را کوتاه کن تا خط بعد سریع بیاید
                if _voice_started and world.audio != null and not world.audio.dialogue_playing():
                        _left = minf(_left, 0.45)
                _left -= dt
                if _left <= 0.0:
                        _finish_line()
                return
        if _state == "wait":
                _between -= dt
                if _between <= 0.0:
                        _state = "idle"
                return
        # حالت idle — اجرای گام بعدی؛ موانع (تصمیم/رادیو/دستفروش) صف را نگه می‌دارند
        if _decision_open or _radio_wait or _shop_wait:
                return
        if _queue.is_empty():
                var cb := _scene_done
                _scene_done = Callable()
                scene_running = ""
                if world.events != null and world.events.is_owner("story"):
                        world.events.release("story")
                if cb.is_valid():
                        cb.call()
                return
        var step: Dictionary = _queue.pop_front()
        match str(step.get("t", "")):
                "line":
                        _play_csv_line(int(step.get("n", 0)))
                "legacy":
                        _play_legacy_line(str(step.get("id", "")))
                "peddler":
                        world.peddler_enter_for_scene(int(step.get("look", 0)))
                "decision":
                        _show_decision_d1()
                "shop":
                        _shop_step()
                "radio":
                        _radio_step()
                "call":
                        var cb2: Callable = step.get("cb", Callable())
                        if cb2.is_valid():
                                cb2.call()

# ============================================================ گام‌ها
func _play_csv_line(n: int) -> void:
        if _seen.has(n):
                return
        var L: Dictionary = _lines_by_num.get(n, {})
        if L.is_empty():
                return
        _seen[n] = true
        var who := str(L.who)
        var sp: Dictionary = DialogueData.SPEAKERS.get(who, {})
        var path := "res://assets/audio/story/%s/%s" % [str(L.folder), str(L.file)]
        _start_line(n, who, str(L.text), Color(str(sp.get("color", "#eef1fa"))), str(sp.get("card", "")), path, float(L.secs))

func _play_legacy_line(id: String) -> void:
        var L: Dictionary = DLG.get(id, {})
        if L.is_empty():
                return
        var who := str(LEGACY_WHO.get(str(L.who), "راوی"))
        var sp: Dictionary = DialogueData.SPEAKERS.get(who, {})
        var path: String = str(AudioSys.VOICE_CLIPS.get(str(L.v), "")) if AudioSys.VOICE_CLIPS.has(str(L.v)) else ""
        _start_line(0, who, str(L.text), Color(str(sp.get("color", "#eef1fa"))), str(sp.get("card", "")), path, 0.0)

func _start_line(n: int, who: String, text: String, col: Color, card: String, path: String, csv_secs: float) -> void:
        _line = {"n": n, "who": who, "text": text}
        world.hud.dialogue_show(who, text, col, card)
        var dur := 0.0
        if world.audio != null:
                dur = world.audio.dialogue_play(path)
        if dur <= 0.0:
                # فایل نبود → مدت از CSV؛ اگر آن هم نبود از طول متن (هیچ خطی ساکت گم نمی‌شود)
                dur = maxf(1.8, csv_secs if csv_secs > 0.0 else 0.55 + text.length() * 0.055)
        _voice_started = dur > 0.0 and world.audio != null and world.audio.dialogue_playing()
        _left = dur + 0.35
        _state = "line"

func _finish_line() -> void:
        if world.audio != null:
                world.audio.dialogue_stop()    # بند ۲ — هیچ پس‌صدی از خط قبلی باقی نمی‌ماند
        world.hud.dialogue_hide()
        _line = {}
        _state = "wait"
        _between = 0.25

## دکمهٔ «بعدی / رد کردن» — قطع کامل صدا، بعد خط بعدی (بند ۲)
func advance() -> void:
        if _state == "line":
                if world.audio != null:
                        world.audio.dialogue_stop()
                world.hud.dialogue_hide()
                _line = {}
                _state = "wait"
                _between = 0.1
        elif _state == "wait":
                _between = 0.0
                _state = "idle"

# ---------- گام فروشنده ----------
func _shop_step() -> void:
        world.story_open_peddler_shop()   # phase=stay + باز شدن پنجرهٔ دستفروش
        _shop_wait = true

## بسته شدن پنجرهٔ دستفروش توسط بازیکن — ادامهٔ زنجیره (۰۶ → ۰۷)
func on_shop_closed() -> void:
        if not _shop_wait:
                return
        # فقط در حالت روزِ عادی ادامه می‌یابد — گذار شب (بدرقهٔ فروشنده) زنجیره را نمی‌چرخاند
        if world.mode != "day" or bool(world.going_night):
                _shop_wait = false
                return
        _shop_wait = false
        if _chain != "":
                var nxt := _chain
                _chain = ""
                play_scene(nxt, _scene_done)

# ---------- گام معمای کوک رادیو ----------
func _radio_step() -> void:
        world.hud.dialogue_hide()
        _radio_wait = true
        world.radio_open_for_story()

## حل موفق معما — ادامهٔ صف (خط ۰۷۴ رادیو و بعدش ۰۷۵..۰۷۸)
func on_radio_solved() -> void:
        if not _radio_wait:
                return
        _radio_wait = false

# ============================================================ کارت تصمیم شب ۳
## «آنتنِ برج هارمونیکِ عجیب می‌دهد. امشب چه کنیم؟» — بعد از خط ۰۴۷ صحنهٔ ۰۴
func _show_decision_d1() -> void:
        if _decision_open:
                return
        _decision_open = true
        # کارت تصمیم مودال است: دنیا واقعاً متوقف می‌شود (DECISION_ACTIVE → ModalGate)
        if not world.events.acquire("decision", EventManager.St.DECISION_ACTIVE):
                world.paused = true
        var root := Control.new()
        root.name = "DecisionD1"
        root.set_anchors_preset(Control.PRESET_FULL_RECT)
        add_child(root)
        UiKit.apply_theme(root)
        var dim := ColorRect.new()
        dim.color = Color(0.016, 0.027, 0.07, 0.72)
        dim.set_anchors_preset(Control.PRESET_FULL_RECT)
        root.add_child(dim)
        var card := PanelContainer.new()
        var sb := StyleBoxFlat.new()
        sb.bg_color = Color("#141b2b").lerp(Color("#0e1420"), 0.5)
        sb.set_corner_radius_all(14)
        sb.border_color = Color(140.0 / 255.0, 170.0 / 255.0, 220.0 / 255.0, 0.35)
        sb.set_border_width_all(1)
        sb.set_content_margin_all(20)
        sb.content_margin_left = 22
        sb.content_margin_right = 22
        sb.shadow_color = Color(0, 0, 0, 0.6)
        sb.shadow_size = 18
        card.add_theme_stylebox_override("panel", sb)
        card.custom_minimum_size = Vector2(520, 0)
        card.set_anchors_preset(Control.PRESET_CENTER)
        card.grow_horizontal = Control.GROW_DIRECTION_BOTH
        card.grow_vertical = Control.GROW_DIRECTION_BOTH
        root.add_child(card)
        var v := VBoxContainer.new()
        v.add_theme_constant_override("separation", 8)
        card.add_child(v)
        var title := UiKit.label("گزارش آنتن", 18, Color("#ffd98a"))
        title.text_direction = Control.TEXT_DIRECTION_RTL
        title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        v.add_child(title)
        var msg := UiKit.label("آنتنِ برج هارمونیکِ عجیب می‌دهد. امشب چه کنیم؟", 14, Color("#d8e2f2"))
        msg.text_direction = Control.TEXT_DIRECTION_RTL
        msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        msg.custom_minimum_size.x = 460
        v.add_child(msg)
        var opt_probe := UiKit.sec_button("امشب بالا می‌مانم و آنتن را دقیق بررسی می‌کنم", 14, 10, 52)
        opt_probe.pressed.connect(func() -> void: _choose_d1("probe", root))
        v.add_child(opt_probe)
        var opt_rest := UiKit.sec_button("نه — استراحت مهم‌تر است؛ فردا درست بررسی می‌کنیم", 14, 10, 52)
        opt_rest.pressed.connect(func() -> void: _choose_d1("rest", root))
        v.add_child(opt_rest)

func _choose_d1(key: String, root: Control) -> void:
        _decision_open = false
        root.queue_free()
        world.economy.d1_choice = key
        world.economy.save_game()
        decision_chosen.emit("D1_N03", key)
        if world.events.is_owner("decision"):
                world.events.release("decision")
        world.paused = false
        # v0.4.4 — خطوط انتخاب از CSV: بررسی ۰۴۸..۰۵۰ / استراحت ۰۵۱..۰۵۲ — جلوی صف
        var folder := "05a_entekhab_barresi" if key == "probe" else "05b_entekhab_esterahat"
        var ins: Array = []
        for s in DialogueData.SCENES.get(folder, []):
                for n in range(int(s.get("from", 0)), int(s.get("to", 0)) + 1):
                        ins.append({"t": "line", "n": n})
        var after := Callable()
        if key == "probe":
                after = func() -> void:
                        world.hud.announce("بی‌سیم روی بام روشن شد", "صبحِ بعد از موج چهار معمای کوک باز می‌شود")
        else:
                after = func() -> void:
                        world.hud.announce("بررسی به فردا موکول شد", "از روزِ بعدِ شب چهار، آیکون رادیو فعال است")
        ins.append({"t": "call", "cb": after})
        _queue = ins + _queue
