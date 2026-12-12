class_name StorySys
extends CanvasLayer
## موتور داستان فصل ۱ — مهاجرتِ وفادارِ رویدادهای شب‌های ۱..۶ از نسخهٔ HTML (v44).
## بخش ۵ درخواست v0.2.3: هر معرفی/گفت‌وگو/رویداد رواییِ مرجع در همین مرحله وارد بازی می‌شود؛
##   ترتیب، شخصیت‌ها، متن دیالوگ‌ها و کلید صدای هر خط عیناً همان DLG_REG مرجع است
##   (v44_nights.js + v44_merchant.js) — هیچ خط تازه‌ای ساخته نمی‌شود.
## سازوکار مرجع: afterWave (صبح بعد از موج، تأخیر ۱٫۲ ثانیه) · preFinalWave (پیش از موج ۶)
##   · chEnd (پایان فصل) · تصمیم D1_N03 با انتخاب بازیکن · ملاقات ۱ فروشنده بعد از موج ۲.

signal decision_chosen(id: String, key: String)

# ---------- رجیستری دیالوگ — متن و صدا عیناً از v44_nights.js ----------
const DLG := {
        "CH1_N01_AW_01": {"who": "a", "v": "w44n1a", "text": "تمومه؟ ... انگار فقط اولشه."},
        "CH1_N01_AW_02": {"who": "p", "v": "w44n1b", "text": "برج سرپاست، رادیو کار می‌کنه. امشب همین کافیه."},
        "CH1_N02_PAUSE_01": {"who": "a", "v": "w44n2a", "text": "دیدی؟ وسطِ راه وایسادن. سرشون رو چرخوندن انگار چیزی می‌شنون."},
        "CH1_N02_PAUSE_02": {"who": "p", "v": "w44n2b", "text": "صدا؟ ما فقط صدای خودمون رو داریم. ماشینِ برق و بی‌سیم و..."},
        "CH1_N02_AFTER_01": {"who": "p", "v": "w44n2c", "text": "اون فروشنده... از کجا می‌دونست ما اینجاییم؟ و اون جمله‌اش چرا همه‌چیز رو عوض کرد؟"},
        "CH1_N03_ROOF_01": {"who": "p", "v": "w44n3a", "text": "بالا بیا. بی‌سیم رو روشن کردم؛ یه هارمونیکِ عجیب می‌ده بیرون."},
        "CH1_N03_ROOF_02": {"who": "a", "v": "w44n3b", "text": "هارمونیک؟ از یه آنتنِ خودساخت؟ تو چی بالا آوردی این‌جا؟"},
        "CH1_N03_ROOF_03": {"who": "p", "v": "w44n3c", "text": "وقتی شلیک می‌کنم، فرکانسش جابه‌جا می‌شه. مثل اینکه یه چیزِ دیگه‌ای «جواب» می‌ده."},
        "CH1_N03_DEC_PROBE_01": {"who": "p", "v": "w44n3d", "text": "پایه‌ی آنتن گرمه. یعنی چیزی توی برج داره با ما حرف می‌زنه — بی‌اینکه بدونه."},
        "CH1_N03_DEC_REST_01": {"who": "a", "v": "w44n3e", "text": "خوابیدن هم جلوتر رفتنه. فردا با سرِ خنک بالا می‌ریم. باشه؟"},
        "CH1_N04_RADIO_01": {"who": "r", "v": "w44n4r", "text": "توجه... این فرکانس... یک‌هزار و چهار... نگذارید... باد بگیرد..."},
        "CH1_N04_RADIO_02": {"who": "a", "v": "w44n4a", "text": "«باد بگیرد»؟ آنتن که خودش باد می‌گیره... یعنی چی این؟"},
        "CH1_N04_RADIO_03": {"who": "p", "v": "w44n4b", "text": "نه. داره درباره‌ی خودِ عدد حرف می‌زنه. یک‌هزار و چهار... نُه؟ یه فرکانسِ ناقصه."},
        "CH1_N05_BLACK_01": {"who": "a", "v": "w44n5a", "text": "برق رفت! از کجا؟ توی این برج ژنراتور نداریم که..."},
        "CH1_N05_BLACK_02": {"who": "p", "v": "w44n5b", "text": "فانوس رو بردار. و امشب از درِ اصلی دور باش — گله اون‌طرفه، نه حاشیه‌ها."},
        "CH1_N05_BLACK_03": {"who": "a", "v": "w44n5c", "text": "چطور می‌دونی؟"},
        "CH1_N05_BLACK_04": {"who": "p", "v": "w44n5d", "text": "چون صداشون از اون طرفه. از وقتی آنتن گرم شده... همین‌طوره."},
        "CH1_N06_PRE_01": {"who": "a", "v": "w44n6a", "text": "ستونِ اصلی ترک برداشت. این برج مثل دفعه‌های قبل دووم نمیاره."},
        "CH1_N06_PRE_02": {"who": "p", "v": "w44n6b", "text": "می‌دونم. ماشین آماده‌ست. ولی اول این شب رو می‌مونیم — این‌جا خونه‌مون بود."},
        "CH1_N06_END_01": {"who": "a", "v": "t30a1", "text": "برج داره می‌ریزه! سریع، باید از اینجا بریم!"},
        "CH1_N06_END_02": {"who": "a", "v": "t30a2", "text": "طناب رو بگیر! من ماشین رو آماده کردم. زود باش، وقت نداریم!"},
        "CH1_N06_END_03": {"who": "n", "v": "t30n1", "text": "آن‌ها درست پیش از فروریختن برج فرار کردند؛ اما راه پناهگاه هنوز طولانی بود."},
        # ---------- ملاقات ۱ فروشنده (بعد از شب ۲ — v44_merchant.js MEET[1]) ----------
        "M1_01": {"who": "d1", "v": "w44m1a", "text": "تازه‌واردی، نه؟ این برج رو منم می‌شناختم — مالِ بانک بود. آنتش رو کی زدی بالا؟"},
        "M1_02": {"who": "p", "v": "w44m1b", "text": "خودم؛ از قطعاتِ پشت‌بام. چرا می‌پرسی؟"},
        "M1_03": {"who": "d1", "v": "w44m1c", "text": "هیچی. فقط... آنتنت رو ببو. داغه؟ هر چی داغ‌تره، «مهمون»‌هات بیشترن."},
        "M1_FAREWELL": {"who": "d1", "v": "pd1i1", "text": "کالای دست اول! بخر، شاید دومی هم باشه."},
}

## afterWave مرجع — خطوط صبحِ بعد از هر موج (خط ۳۲۵..۳۳۷ مرجع)
const AFTER_WAVE := {
        1: ["CH1_N01_AW_01", "CH1_N01_AW_02"],
        2: ["CH1_N02_PAUSE_01", "CH1_N02_PAUSE_02", "CH1_N02_AFTER_01"],
        3: ["CH1_N03_ROOF_01", "CH1_N03_ROOF_02", "CH1_N03_ROOF_03"],
        4: ["CH1_N04_RADIO_01", "CH1_N04_RADIO_02", "CH1_N04_RADIO_03"],
        5: ["CH1_N05_BLACK_01", "CH1_N05_BLACK_02", "CH1_N05_BLACK_03", "CH1_N05_BLACK_04"],
}

const CH_END := ["CH1_N06_END_01", "CH1_N06_END_02", "CH1_N06_END_03"]
const CH_END_MSG := "فصل اول به پایان رسید. مقصد بعدی: منطقهٔ صنعتی و مه."

## پیام‌های روی صفحه هنگام گذر صحنه‌های اینترو (خط ۱۶۵۵۶ مرجع)
const ANN_SCENE2 := ["برج پیدا شد", "دیده‌بانی از طبقهٔ سوم بالا"]
const ANN_SCENE3 := ["صداها نزدیک می‌شوند...", "آماده باش"]

var world: Node = null
var _seen := {}                    # شناسه‌های اجراشده در این اجرا (ضدتکرار مرجع)
var _decision_open := false
var _queued_play := {}             # دیالوگ به‌تعویق‌افتاده — v0.2.4 (گم نمی‌شود، دوبار اجرا نمی‌شود)

func _ready() -> void:
        layer = 21                      # کارت تصمیم — بالای اورلی‌های HUD (20)
        visible = true

## تبدیل شناسه‌ها به خطوط زیرنویس (هم‌ارز R44 مرجع)
func _lines(ids: Array) -> Array:
        var out: Array = []
        for id in ids:
                var L: Dictionary = DLG.get(id, {})
                if L.is_empty() or _seen.has(id):
                        continue
                _seen[id] = true
                out.append({"text": str(L.text), "who": str(L.who), "voice": str(L.v), "id": id})
        return out

## پخش خطوط داستانی به‌صورت گفت‌وگوی مسدودکننده (DLG.start مرجع — لمس=ادامه)
## v0.2.4 — قفل DIALOGUE: فقط از حالت آزاد شروع می‌شود؛ اگر فروشنده روی صحنه است
## دیالوگ بخشی از همان صحنه است (بدون قفل جدا)؛ در بقیهٔ موارد در صف می‌ماند.
func play(ids: Array, on_done: Callable = Callable()) -> void:
        var lines := _lines(ids)
        if lines.is_empty():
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
        _play_lines(lines, on_done)

## ادامهٔ دیالوگ به‌تعویق‌افتاده — قفل از قبل مالِ story است
func _play_queued() -> void:
        var q: Dictionary = _queued_play
        _queued_play = {}
        if q.is_empty():
                return
        var lines := _lines(q.get("ids", []))
        if lines.is_empty():
                if world != null:
                        world.events.release("story")
                var cb0: Callable = q.get("on_done", Callable())
                if cb0.is_valid():
                        cb0.call()
                return
        _play_lines(lines, q.get("on_done", Callable()))

## بدنهٔ پخش خطوط (جداشده برای مسیر صف)
func _play_lines(lines: Array, on_done: Callable) -> void:
        var subs: SubtitleLayer = world.subs
        var first := true
        for ln in lines:
                if first:
                        subs.say(str(ln.text), str(ln.who), str(ln.voice), true)
                        first = false
                else:
                        subs.enqueue(str(ln.text), str(ln.who), str(ln.voice), true)
        world._story_on_done = on_done

## صبحِ بعد از موج — هم‌ارز storyAfterWave مرجع (تأخیر ۱٫۲ ثانیه، فقط حالت روز)
## v0.2.7 بخش ۱۰ — تایمر با process_always=false ساخته می‌شود: اگر پنجرهٔ مودال
## (توضیحات/رادیو/مکث) دنیا را متوقف کرده باشد، تایمر هم متوقف می‌ماند و
## هیچ دیالوگی پشت پنجره شروع نمی‌شود؛ بعد از آزاد شدن پخش می‌شود.
func after_wave(w: int) -> void:
        var ids: Array = AFTER_WAVE.get(w, [])
        if ids.is_empty():
                return
        var on_done := Callable()
        if w == 3 and str(world.economy.d1_choice) == "":
                on_done = _show_decision_d1
        # v0.3.4 §10 — کارت تصمیم/دیالوگ هرگز گم نمی‌شود: اگر در لحظهٔ تایمر
        # مودال دیگری (فروشنده/رادیو/مکث) باز باشد، به‌جای حذف، بازهٔ بررسی تکرار می‌شود
        _schedule_after_wave(ids, on_done, 1.2)

func _schedule_after_wave(ids: Array, on_done: Callable, delay: float) -> void:
        get_tree().create_timer(delay, false).timeout.connect(func() -> void:
                if not is_instance_valid(self) or world == null:
                        return
                var blocked: bool = world.mode != "day" or world.paused or _decision_open
                if not blocked and world.events != null:
                        blocked = not world.events.is_idle()
                if blocked:
                        # صبر: دوباره بررسی کن (هر ۲ ثانیه) — هیچ رویداد داستانی از بین نمی‌رود
                        _schedule_after_wave(ids, on_done, 2.0)
                else:
                        play(ids, on_done))

## تصمیم D1_N03 مرجع — «آنتنِ برج هارمونیکِ عجیب می‌دهد. امشب چه کنیم؟»
func _show_decision_d1() -> void:
        if _decision_open:
                return
        _decision_open = true
        # v0.2.7 بخش ۱۰ — کارت تصمیم هم مودال است: دنیا واقعاً متوقف می‌شود
        # (DECISION_ACTIVE → ModalGate → SceneTree.paused) و هیچ دیالوگ/رویدادی
        # پشت کارت اجرا نمی‌شود؛ اگر قفل آزاد نبود، fallback پرچمِ مکث قدیمی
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
        # v0.2.7 — رفع باگ نهفتهٔ v0.2.3: متد set_content_margin_left/right در
        # StyleBoxFlat وجود ندارد و ساخت کارت تصمیم را می‌شکست (خطا در اولین
        # اجرای موج ۳ و قفل‌ماندن دیالوگ‌های بعدی) — با مقداردهی مستقیم پراپرتی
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
        # گزینه‌ها — عیناً همان دو انتخاب مرجع (D44/DEC44.ask)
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
        # v0.3.2 بخش ۱۰ — آزادسازی وضعیت مودال؛ دنیا از همان وضعیت ادامه می‌دهد
        if world.events.is_owner("decision"):
                world.events.release("decision")
        world.paused = false
        if key == "probe":
                # v0.3.4 §10 — «بررسی همان امشب» حالا اثر واقعی دارد: رادیو همان شبِ موج ۴
                # حین گیم‌پلی هم باز است (دکمهٔ رادیو) — بازیکن می‌تواند همان شب کوک کند؛
                # اگر انتخاب «فردا» باشد، رادیو صبحِ بعدِ موج ۴ همان‌طور که قبل بود باز می‌شود
                play(["CH1_N03_DEC_PROBE_01"], func() -> void:
                        world.hud.announce("بی‌سیم روی بام روشن شد", "همین امشب می‌توانی کوک کنی — آیکون رادیو بالای صفحه"))
        else:
                play(["CH1_N03_DEC_REST_01"], func() -> void:
                        world.hud.announce("بررسی به فردا موکول شد", "از روزِ بعدِ شب چهار، آیکون رادیو فعال است"))
