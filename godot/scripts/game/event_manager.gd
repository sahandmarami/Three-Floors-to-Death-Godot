class_name EventManager
extends Node
## مدیریت‌گر مرکزی رویدادهای مهم — بخش ۲ درخواست v0.2.4
## ------------------------------------------------------------------
## قانون قطعی: در هر لحظه فقط «یک» رویداد مهم/تعامل داستانی اجازهٔ اجرا دارد.
## فقط در حالت IDLE رویداد تازه می‌تواند قفل اجرا را بگیرد؛ تغییر وضعیت‌ها
## کنترل‌شده است و دو رویداد نمی‌توانند هم‌زمان قفل را بگیرند.
##
## وضعیت‌ها (طبق ساختار پیشنهادی کاربر):
##   IDLE | RADIO_ACTIVE | MERCHANT_ACTIVE | DIALOGUE_ACTIVE |
##   CUTSCENE_ACTIVE | SHOP_OPEN | INVENTORY_OPEN | PAUSED |
##   INFO_WINDOW (پنجرهٔ توضیحات) | DECISION_ACTIVE (کارت تصمیم)  — v0.2.7
##
## v0.2.7 بخش ۱۰ — وضعیت‌های «مودال»: با گرفتن قفل، دنیای بازی واقعاً متوقف
## می‌شود (ModalGate → SceneTree.paused) و زیرنویس/دیالوگ پشت پنجره منجمد و
## مخفی می‌شود؛ فقط رابط خود پنجره با Process Mode زنده می‌ماند. با آزادشدن
## قفل، دنیا از همان وضعیت قبلی ادامه پیدا می‌کند.
##
## رویدادهای به‌تعویق‌افتاده گم نمی‌شوند و دوبار اجرا نمی‌شوند؛ هر رویداد
## وضعیت مشخص دارد: در انتظار (pending) → فعال (active) → تکمیل‌شده (released).
## ورود فروشنده پس از آزادشدن بازی با یک فاصلهٔ کوتاه انجام می‌شود تا
## «ناگهانی» به‌نظر نرسد (قانون ۶ کاربر).

signal state_changed(new_state: int, owner_id: String)

enum St { IDLE, RADIO_ACTIVE, MERCHANT_ACTIVE, DIALOGUE_ACTIVE, CUTSCENE_ACTIVE, SHOP_OPEN, INVENTORY_OPEN, PAUSED, INFO_WINDOW, DECISION_ACTIVE }

## v0.2.7 بخش ۱۰ — نقشهٔ مودال‌ها: true = زیرنویس/دیالوگ هم مخفی و منجمد
## (پنجرهٔ توضیحات، رادیو، کارت تصمیم، منوی توقف). پنجرهٔ دستفروش مستقیماً
## با ModalGate و با اجازهٔ فعالیت دیالوگ خودش مودال می‌شود.
## v0.3.4 §11 — فروشگاه/کوله هم مودال واقعی شدند (دستور: «هنگام باز بودن پنل
## Modal، بازی پشت آن متوقف شود») — زامبی/شلیک/حرکت پشت پنل ادامه نمی‌یابد
const MODAL_FREEZE := {
        St.PAUSED: true,
        St.RADIO_ACTIVE: true,
        St.INFO_WINDOW: true,
        St.DECISION_ACTIVE: true,
        St.SHOP_OPEN: true,
        St.INVENTORY_OPEN: true,
}

const RETRY_INTERVAL := 0.5          # دورهٔ بررسی صف به‌تعویق‌افتاده‌ها
const GRACE_AFTER_IDLE := 1.4        # فاصلهٔ کوتاه پس از آزادشدن، پیش از ورود رویداد در صف

var state: int = St.IDLE
var owner_id := ""                   # دارندهٔ فعلی قفل ("" = هیچ‌کس)
var paused := false                  # پرچم توقف — مالک فعلی جابه‌جا نمی‌شود
var gate: ModalGate = null           # v0.2.7 — دروازهٔ مودال (توسط World وصل می‌شود)

var _pending: Array = []            # صف: [{"owner","state","on_grant"}] — وضعیت: در انتظار
var _retry_t := 0.0
var _grace_left := -1.0             # شمارش معکوس مهلتِ آرام بعد از IDLE شدن
# v0.3.5 §3 — نگهبان همگام‌سازی قفل‌ها با وضعیت واقعی رابط:
# World یک Callable می‌دهد که وضعیت واقعی باز/بستهٔ shop/bp/radio/ped را برمی‌گرداند؛
# هر مسیرِ باز/بستنی که سیگنال را فراموش کند این‌جا ترمیم می‌شود — هیچ هنگِ همیشگی
# از «قفل رها نشده» یا «پنل بازِ بی‌قفل» دیگر ممکن نیست.
var ui_probe: Callable = Callable()

func _ready() -> void:
        name = "EventManager"
        process_mode = Node.PROCESS_MODE_ALWAYS    # حتی هنگام مکث، وضعیت را نگه می‌دارد

func is_idle() -> bool:
        return state == St.IDLE

func state_name() -> String:
        return St.keys()[state] if state >= 0 and state < St.size() else "?!"

func is_owner(id: String) -> bool:
        return owner_id == id

## درخواست قفل — فقط وقتی IDLE است granted می‌شود.
## اگر همان دارنده دوباره بخواهد → true (بدون تغییر؛ ضدتکرار).
func acquire(id: String, st: St) -> bool:
        if owner_id == id:
                return true
        if not is_idle():
                return false
        _grant(id, st)
        return true

func _grant(id: String, st: St) -> void:
        owner_id = id
        state = st
        _grace_left = -1.0
        # v0.2.7 بخش ۱۰ — وضعیت مودال = توقف واقعی دنیا (SceneTree.paused)
        if gate != null and MODAL_FREEZE.has(st):
                gate.enter(id, bool(MODAL_FREEZE[st]))
        state_changed.emit(state, id)

## آزادکردن قفل — فقط دارنده. پس از آزادشدن مهلتِ آرام آغاز می‌شود.
func release(id: String) -> void:
        if owner_id != id:
                return
        # v0.2.7 بخش ۱۰ — خروج از وضعیت مودال = آزادسازی دنیا از همان وضعیت
        if gate != null and MODAL_FREEZE.has(state):
                gate.exit(id)
        owner_id = ""
        state = St.IDLE
        _grace_left = GRACE_AFTER_IDLE
        state_changed.emit(St.IDLE, "")

## آزادسازی اجباری (بازنشانی بازی/میر) — صف هم پاک می‌شود
func reset_all() -> void:
        if gate != null:
                gate.clear()             # v0.2.7 — هیچ توقفی از تغییر صحنه جان نمی‌گیرد
        owner_id = ""
        state = St.IDLE
        paused = false
        _pending.clear()
        _grace_left = -1.0
        _retry_t = 0.0
        state_changed.emit(St.IDLE, "")

## افزودن رویداد به صف انتظار — on_grant فقط یک‌بار و فقط در IDLE صدا زده می‌شود.
## ضدتکرار: اگر همان owner از قبل در صف باشد، دوباره اضافه نمی‌شود (قانون ۸).
func enqueue(id: String, st: St, on_grant: Callable) -> void:
        for p in _pending:
                if str(p.get("owner", "")) == id:
                        return
        _pending.append({"owner": id, "state": st, "on_grant": on_grant, "status": "pending"})
        _retry_t = 0.0
        if _grace_left < 0.0:
                _grace_left = 0.0            # صف تازه ساخته شد — بدون مهلت اضافه بررسی شود

func cancel_pending(id: String) -> void:
        _pending = _pending.filter(func(p: Dictionary) -> bool: return str(p.get("owner", "")) != id)

func has_pending(id: String) -> bool:
        for p in _pending:
                if str(p.get("owner", "")) == id:
                        return true
        return false

## حلقهٔ بررسی صف — هر RETRY_INTERVAL ثانیه؛ ورود بعد از مهلتِ آرامِ پس از IDLE
func _process(dt: float) -> void:
        _sync_ui_locks()
        if _pending.is_empty():
                _grace_left = -1.0
                return
        if not is_idle():
                return
        if _grace_left > 0.0:
                _grace_left -= dt
                return
        _retry_t -= dt
        if _retry_t > 0.0:
                return
        _retry_t = RETRY_INTERVAL
        var nxt: Dictionary = _pending.pop_front()
        nxt["status"] = "active"
        var cb: Callable = nxt.get("on_grant", Callable())
        _grant(str(nxt.get("owner", "")), int(nxt.get("state", St.IDLE)))
        if cb.is_valid():
                cb.call()

## متن وضعیت برای لاگ/دیباگ
func describe() -> String:
        var s := "%s(%s)" % [state_name(), owner_id if owner_id != "" else "-"]
        if gate != null:
                s += " | " + gate.describe()
        if not _pending.is_empty():
                var ids := []
                for p in _pending:
                        ids.append(str(p.get("owner", "")))
                s += " ← صف: " + ",".join(ids)
        return s

## v0.3.5 §3 — نگهبان: قفل‌ها باید دقیقاً آینهٔ وضعیت واقعی رابط باشند.
##   · پنلِ بازِ بی‌قفل (سیگنال opened از دست رفته) → از IDLE قفل گرفته می‌شود
##   · قفلِ بدون پنل (سیگنال closed از دست رفته — ریشهٔ هنگ پس از خرید) → آزاد می‌شود
##   · مکثِ «pause» هم با پرچم world.paused همگام می‌شود (پرچم گم‌شده ترمیم می‌شود)
func _sync_ui_locks() -> void:
        if not ui_probe.is_valid():
                return
        var s: Dictionary = ui_probe.call()
        _reconcile("shop", St.SHOP_OPEN, bool(s.get("shop", false)))
        _reconcile("bp", St.INVENTORY_OPEN, bool(s.get("bp", false)))
        _reconcile("radio", St.RADIO_ACTIVE, bool(s.get("radio", false)))
        _reconcile("ped", St.MERCHANT_ACTIVE, bool(s.get("ped", false)))
        # مکث: قفل pause فقط تا وقتی معتبر است که بازی واقعاً مکث‌شده یا پنجرهٔ مکث باز است
        var wpaused := bool(s.get("world_paused", false))
        var pause_ui := bool(s.get("pause", false))
        if owner_id == "pause" and not wpaused and not pause_ui:
                release("pause")

## همگام‌سازی یک قفل مشخص — فقط وقتی وضعیت واقعی با قفل فعلی ناسازگار است
func _reconcile(id: String, st: St, ui_open: bool) -> void:
        if ui_open and owner_id == "" and state == St.IDLE and _pending.is_empty():
                _grant(id, st)
        elif not ui_open and owner_id == id:
                release(id)
