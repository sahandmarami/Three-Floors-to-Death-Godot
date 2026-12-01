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
##   CUTSCENE_ACTIVE | SHOP_OPEN | INVENTORY_OPEN | PAUSED
##
## رویدادهای به‌تعویق‌افتاده گم نمی‌شوند و دوبار اجرا نمی‌شوند؛ هر رویداد
## وضعیت مشخص دارد: در انتظار (pending) → فعال (active) → تکمیل‌شده (released).
## ورود فروشنده پس از آزادشدن بازی با یک فاصلهٔ کوتاه انجام می‌شود تا
## «ناگهانی» به‌نظر نرسد (قانون ۶ کاربر).

signal state_changed(new_state: int, owner_id: String)

enum St { IDLE, RADIO_ACTIVE, MERCHANT_ACTIVE, DIALOGUE_ACTIVE, CUTSCENE_ACTIVE, SHOP_OPEN, INVENTORY_OPEN, PAUSED }

const RETRY_INTERVAL := 0.5          # دورهٔ بررسی صف به‌تعویق‌افتاده‌ها
const GRACE_AFTER_IDLE := 1.4        # فاصلهٔ کوتاه پس از آزادشدن، پیش از ورود رویداد در صف

var state: int = St.IDLE
var owner_id := ""                   # دارندهٔ فعلی قفل ("" = هیچ‌کس)
var paused := false                  # پرچم توقف — مالک فعلی جابه‌جا نمی‌شود

var _pending: Array = []            # صف: [{"owner","state","on_grant"}] — وضعیت: در انتظار
var _retry_t := 0.0
var _grace_left := -1.0             # شمارش معکوس مهلتِ آرام بعد از IDLE شدن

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
        state_changed.emit(state, id)

## آزادکردن قفل — فقط دارنده. پس از آزادشدن مهلتِ آرام آغاز می‌شود.
func release(id: String) -> void:
        if owner_id != id:
                return
        owner_id = ""
        state = St.IDLE
        _grace_left = GRACE_AFTER_IDLE
        state_changed.emit(St.IDLE, "")

## آزادسازی اجباری (بازنشانی بازی/میر) — صف هم پاک می‌شود
func reset_all() -> void:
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
        if not _pending.is_empty():
                var ids := []
                for p in _pending:
                        ids.append(str(p.get("owner", "")))
                s += " ← صف: " + ",".join(ids)
        return s
