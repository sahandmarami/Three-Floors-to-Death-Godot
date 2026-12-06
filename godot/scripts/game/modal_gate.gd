class_name ModalGate
extends Node
## سیستم مرکزی مدیریت تعاملات مودال — بخش ۱۰ درخواست v0.2.7
## ------------------------------------------------------------------
## مشکل گزارش کاربر: هنگام باز شدن «پنجرهٔ توضیحات» یا «کوک بی‌سیم»، دیالوگ‌ها،
## زیرنویس‌ها و رویدادهای پس‌زمینه پشت پنجره ادامه پیدا می‌کردند.
##
## راه‌حل ریشه‌ای (طبق دستور صریح کاربر — Pause و Process Mode گودو):
##   · هر تعامل مودال با ModalGate.enter ثبت می‌شود و «دنیای بازی واقعاً متوقف
##     می‌شود» (SceneTree.paused = true) — نه فقط یک فلگ ظاهری.
##   · رابط کاربری پنجرهٔ فعال با PROCESS_MODE_ALWAYS زنده می‌ماند و قابل‌لمس است.
##   · SubtitleLayer هم ALWAYS است اما توسط همین دروازه کنترل می‌شود:
##       hide_subs=true  → زیرنویس/دیالوگ منجمد و مخفی + صدای گفتار قطع
##                         (خطوط جدید فقط در صف — تا پایان تعامل نمایش داده نمی‌شوند)
##       hide_subs=false → فقط دنیا متوقف است؛ دیالوگِ خودِ تعامل (مثل گفتگوی
##                         دستفروش) با اجازهٔ لمس ادامه پیدا می‌کند
##   · چند مودال هم‌زمان = پشتهٔ مالک‌ها؛ با خروج آخرین مالک، دنیا از همان
##     وضعیت قبلی ادامه پیدا می‌کند (هیچ رویدادی دوباره از ابتدا اجرا نمی‌شود).
##
## مالک‌ها (بخش ۱۰): پنجرهٔ توضیحات، کوک بی‌سیم، کارت تصمیم، منوی توقف،
## پنجرهٔ دستفروش — از طریق EventManager (وضعیت‌های مودال) یا مستقیم.

signal modal_changed(open: bool, owner_id: String)

var subs: SubtitleLayer = null          # توسط World وصل می‌شود
var audio: AudioSys = null

var _owners := {}                       # id -> hide_subs (bool)

func _ready() -> void:
        name = "ModalGate"
        process_mode = Node.PROCESS_MODE_ALWAYS

## ورود یک تعامل مودال — id باید یکتا باشد (ضدتکرار: ثبت دوباره همان id بی‌اثر است)
func enter(id: String, hide_subs := true) -> void:
        var first := _owners.is_empty()
        _owners[id] = hide_subs
        _apply()
        if first:
                modal_changed.emit(true, id)
                print("[ModalGate] مودال باز شد: ", id, " (دنیا متوقف — subs ",
                        "مخفی" if hide_subs else "فعال", ")")

## خروج مالک — فقط خودِ مالک؛ اگر مودال دیگری باز مانده، توقف حفظ می‌شود
func exit(id: String) -> void:
        if not _owners.has(id):
                return
        _owners.erase(id)
        var still_open := not _owners.is_empty()
        _apply()
        if not still_open:
                modal_changed.emit(false, id)
                print("[ModalGate] مودال بسته شد: ", id, " (دنیا از همان وضعیت ادامه می‌دهد)")

## بازنشانی اضطراری (شروع دوباره/بازگشت به منو) — همهٔ مالک‌ها پاک می‌شوند
func clear() -> void:
        if _owners.is_empty():
                return
        _owners.clear()
        _apply()
        modal_changed.emit(false, "")
        print("[ModalGate] همهٔ مودال‌ها پاک شدند (دنیا آزاد)")

func is_modal_open() -> bool:
        return not _owners.is_empty()

func is_owner(id: String) -> bool:
        return _owners.has(id)

## اگر «حداقل یک» مالکِ hide_subs باز باشد، زیرنویس باید مخفی بماند
func subs_hidden() -> bool:
        for v in _owners.values():
                if bool(v):
                        return true
        return false

func describe() -> String:
        if _owners.is_empty():
                return "مودال: هیچ"
        var ids := []
        for k in _owners:
                ids.append(str(k))
        return "مودال: " + ",".join(ids)

## اعمال وضعیت — تنها جایی که SceneTree.paused دستکاری می‌شود
func _apply() -> void:
        var open := not _owners.is_empty()
        get_tree().paused = open
        if subs != null and is_instance_valid(subs):
                if open and subs_hidden():
                        subs.freeze_hide()
                elif open:
                        subs.thaw()                 # دیالوگِ خودِ تعامل زنده می‌ماند
                else:
                        subs.thaw()                 # بازگشت کامل به حالت عادی
