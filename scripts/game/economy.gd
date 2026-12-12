class_name Economy
extends Node
## اقتصاد فاز ۲ — سکه‌ها، ارتقاها، سلاح‌ها، کوله‌پشتی، افکت‌های دائمی و ذخیره‌سازی.
## مقادیر و رفتار وفادار به v43 (خطوط ۵۴۵، ۱۶۴۴، ۱۱۴۶۰..۱۱۵۵۰، ۶۹۱۶ و ۶۸۳۶).
## سیو: JSON در user:// — هم‌ارز localStorage مرجع؛ بعد از هر خرید و به‌صورت دوره‌ای ذخیره می‌شود.

const SAVE_PATH := "user://tftd_save_v1.json"
const BACKPACK_SLOTS := 6

signal coins_changed
signal backpack_changed
signal economy_changed            # بعد از هر خرید/ارتقا/فعال‌سازی

var coins := 0
var upgrades := {"weapon": 0, "speed": 0, "health": 0, "trap": 0, "turretUp": 0}
var weapon_owned := {"pistol": true, "shotgun": false, "mg": false}
var current_weapon := "pistol"
var backpack: Array = [null, null, null, null, null, null]
var buffs := {"vest": false, "goldAmmo": false, "helmet": false}
var bps := {"tesla": false, "missile": false, "flame": false}          # نقشه‌های خریداری‌شده
var torch := {"owned": false, "battery": 100.0}                        # چراغ‌قوه (افکت تاریکی در فاز ۵)
var peddler := {"cd": 0, "here": false, "visits": 0}                   # state.peddler مرجع (خط ۶۵۲۹)
var videos_seen := {}                 # ویدیوهای داستان پخش‌شده — بخش ۶ v0.2.4 (ضدپخش مجدد)
var night_hint_shown := false   # پیام آموزشی «شب شود» — فقط یک‌بار در طول بازی (v0.2.1)
var radio_done := false         # معمای «کوک بی‌سیم» حل شده؟ (v0.2.2 — بخش ۸)
var d1_choice := ""            # تصمیم D1_N03 فصل ۱ — "probe" / "rest" (v0.2.3 بخش ۵)
var weapon_spent := 0          # مبنای غرامت «زیر آوار ماندن» — فازهای بعد
var saved_wave := 0            # موجی که سیو روی آن است (۰ = بدون سیو)
var stats := {"kills": 0, "earned": 0, "shots": 0, "maxCombo": 0, "turKills": 0}

var world: Node = null         # صاحب (World) — برای ذخیرهٔ حالت شب/موج

# ---------- قیمت‌ها ----------
func price_of(kind: String) -> int:
        if kind == "repair":
                return int(TFTD.UPGRADES.repair.price)
        if TFTD.WEAPONS.has(kind):
                return int(TFTD.WEAPONS[kind].price)
        if TFTD.TURRETS.has(kind):
                return int(TFTD.TURRETS[kind].price)
        if TFTD.GEAR.has(kind):
                return int(TFTD.GEAR[kind].price)
        if TFTD.UPGRADES.has(kind):
                return TFTD.price_of(kind, int(upgrades[kind]))
        return 0

# ---------- کوله‌پشتی (خط ۱۱۵۰۱) ----------
## گذاشتن آیتم در اولین جای خالی — کوله پر بود → false
func give_item(id: String) -> bool:
        for i in range(BACKPACK_SLOTS):
                if backpack[i] == null:
                        backpack[i] = {"id": id}
                        backpack_changed.emit()
                        return true
        return false

func count_item(id: String) -> int:
        var n := 0
        for s in backpack:
                if s != null and s.id == id:
                        n += 1
        return n

func has_free_slot() -> bool:
        for s in backpack:
                if s == null:
                        return true
        return false

# ---------- صرفهٔ اقتصادی دمیج (خط ۸۷۹) ----------
## آسیب هر گلوله/ساچمه بر اساس سلاح + سطح ارتقای اسلحه
func weapon_dmg(weapon_id: String, adren_active: bool) -> int:
        var w: Dictionary = TFTD.WEAPONS[weapon_id]
        var l := int(upgrades.weapon)
        var d: float = float(w.dmg) + float(l) * (1.0 if int(w.pellets) > 1 else 2.0)
        if buffs.goldAmmo:
                d = roundf(d * 1.25)
        if adren_active:
                d = roundf(d * 2.0)
        # v0.3.1 — ضریب بالانس متمرکز (بخش ۶: +۱۵..۲۰٪) — ارشان هم از همین مسیر
        # تغذیه می‌شود (نسبت ۵۰٪ حفظ می‌شود و فقط با ضرایب دستور قوی‌تر می‌شود)
        d = roundf(d * float(TFTD.BALANCE.player_dmg_mul))
        return int(d)

## نرخ شلیک (خط ۹۰۷): rapid ×۰٫۵۵ و ارتقای سرعت −۸٪ در هر سطح
func fire_rate(weapon_id: String, rapid_active: bool) -> float:
        var w: Dictionary = TFTD.WEAPONS[weapon_id]
        return float(w.rate) * (0.55 if rapid_active else 1.0) * (1.0 - 0.08 * float(int(upgrades.speed)))

## دمیج برجک با ارتقای برجک‌ها (خط ۱۳۱۸): ×(۱+۰٫۲۲×سطح) × بالانس متمرکز v0.3.1
func turret_dmg(type: String) -> int:
        var def: Dictionary = TFTD.TURRETS[type]
        return int(round(float(def.dmg) * (1.0 + 0.22 * float(int(upgrades.turretUp))) * float(TFTD.BALANCE.turret_dmg_mul)))

## نرخ شلیک برجک: ÷(۱+۰٫۰۹×سطح) × ضریب سرعت بالانس v0.3.1
func turret_rate(type: String) -> float:
        var def: Dictionary = TFTD.TURRETS[type]
        return float(def.rate) / (1.0 + 0.09 * float(int(upgrades.turretUp))) * float(TFTD.BALANCE.turret_rate_mul)

## آسیب گاز به برج/بازیکن با جلیقه (خط ۱۲۰۸): ۲۵٪ کمتر، حداقل ۱
func bite_damage(raw: float) -> float:
        var amount := raw
        if buffs.vest:
                amount = maxf(1.0, roundf(amount * 0.75))
        return amount

func tower_bite_damage(raw: float) -> float:
        return bite_damage(raw)

# ---------- ذخیره/بارگذاری (هم‌ارز collectSave/applySave مرجع، خط ۶۸۳۶) ----------
func collect_save() -> Dictionary:
        var d := {
                "v": 1,
                # v0.3.9 §5 — wave هرگز بالاتر از WAVES_IN_CH1 (۶) ذخیره نمی‌شود؛
                # سیوِ موج ۷/۸ (از زنجیرهٔ «ادامهٔ بازی → شب ۷ خالی») دیگر ممکن نیست
                # و منوی اصلی هرگز «شبِ ذخیره‌شده: ۷» نشان نمی‌دهد (گزارش کاربر)
                "wave": (mini(int(world.wave), int(world.WAVES_IN_CH1)) if world != null else 0),
                "coins": coins,
                "upgrades": upgrades.duplicate(),
                "weapons": {},
                "weapon": current_weapon,
                "backpack": [],
                "buffs": buffs.duplicate(),
                "bps": bps.duplicate(),
                "peddlerVisits": int(peddler.visits),
                "peddlerCd": int(peddler.cd),
                "nightHint": night_hint_shown,
                "radioDone": radio_done,
                "d1": d1_choice,
                "stats": stats.duplicate(),
                "torch": torch.duplicate(),
                "weaponSpent": weapon_spent,
                "towerHp": world.tower_hp if world != null else 100.0,
                "towerMax": world.tower_max if world != null else 100.0,
        }
        d["weapons"] = weapon_owned.duplicate()
        for s in backpack:
                d.backpack.append(null if s == null else {"id": s.id})
        # ---------- v0.2.4 بخش ۴ — موجودی فروشندهٔ دوره‌گرد جدای فروشگاه اصلی ----------
        # کالاهای پیشنهاد این بازدید + وضعیت خریدشان + حضور فروشنده، همه در سیو؛
        # پس از بارگذاری هم هیچ کالای خریداری‌نشده‌ای در فروشگاه اصلی ظاهر نمی‌شود.
        if world != null:
                d["peddlerStock"] = world.peddler_stock.duplicate(true)
                d["peddlerHere"] = bool(peddler.here) and world.peddler.active
                d["peddlerLook"] = int(world.peddler.look)
                # v0.3.7 §4 — موقعیت/جهت دقیق فروشنده در سیو: پس از لود، فروشنده در همان
                # سمت و همان نقطهٔ قبلی می‌ایستد (نه تلپورت از راست به چپ برج)
                d["peddlerDirFrom"] = int(world.peddler.dir_from)
                d["peddlerX"] = float(world.peddler.position.x)
                # ---- v0.3.4 §8 — موقعیت‌های واقعی جهان در سیو: برجک‌ها/تله‌ها/آرش ----
                var tlist := []
                for t0 in world.turrets:
                        if is_instance_valid(t0):
                                tlist.append({"t": str(t0.type), "x": float(t0.position.x), "y": float(t0.position.y)})
                d["turrets"] = tlist
                var trlist := []
                for tr0 in world.traps:
                        if is_instance_valid(tr0):
                                trlist.append({"t": str(tr0.ttype), "x": float(tr0.position.x), "d": int(tr0.dur)})
                d["traps"] = trlist
                d["arashX"] = float(world.player.position.x)
                d["playerHp"] = float(world.player_hp)
                # v0.3.5 §1 — shelterIn حذف شد (خانهٔ امن کاملاً از بازی برداشته شد)
        else:
                d["peddlerStock"] = []
                d["peddlerHere"] = false
                d["peddlerLook"] = 0
                d["peddlerDirFrom"] = 1
                d["peddlerX"] = 0.0
                d["turrets"] = []
                d["traps"] = []
                d["arashX"] = 0.0
                d["playerHp"] = float(TFTD.BALANCE.player_hp_max)
        d["videosSeen"] = videos_seen.duplicate()
        return d

func save_game() -> bool:
        # مثل مرجع: در باخت/پیروزی سیو نمی‌نویسیم (خط ۶۸۷۲)
        if world != null and (world.mode == "gameover" or world.mode == "victory"):
                return false
        var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
        if f == null:
                push_warning("[Economy] سیو نوشته نشد: " + SAVE_PATH)
                return false
        f.store_string(JSON.stringify(collect_save()))
        f.close()
        saved_wave = int(collect_save().wave)
        return true

## خواندن امن سیو — ساختار نامعتبر = {} (بدون کرش) (خط ۶۸۸۸)
static func load_save_data() -> Dictionary:
        if not FileAccess.file_exists(SAVE_PATH):
                return {}
        var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
        if f == null:
                return {}
        var txt := f.get_as_text()
        f.close()
        var parsed = JSON.parse_string(txt)
        if typeof(parsed) != TYPE_DICTIONARY:
                return {}
        var d: Dictionary = parsed
        if int(d.get("v", 0)) != 1:
                return {}
        if typeof(d.get("coins", null)) != TYPE_INT and typeof(d.get("coins", null)) != TYPE_FLOAT:
                return {}
        if typeof(d.get("upgrades", null)) != TYPE_DICTIONARY:
                return {}
        return d

func apply_save(d: Dictionary) -> void:
        coins = int(d.get("coins", 30))
        var up: Dictionary = d.get("upgrades", {})
        for k in upgrades:
                upgrades[k] = int(up.get(k, 0))
        var wp: Dictionary = d.get("weapons", {})
        for k in weapon_owned:
                weapon_owned[k] = bool(wp.get(k, k == "pistol"))
        current_weapon = str(d.get("weapon", "pistol"))
        if not TFTD.WEAPONS.has(current_weapon) or not bool(weapon_owned[current_weapon]):
                current_weapon = "pistol"           # پادبان مرجع (خط ۹۰۴)
        var bp: Array = d.get("backpack", [])
        for i in range(BACKPACK_SLOTS):
                if i < bp.size() and bp[i] != null and typeof(bp[i]) == TYPE_DICTIONARY:
                        backpack[i] = {"id": str(bp[i].get("id", ""))}
                else:
                        backpack[i] = null
        var bf: Dictionary = d.get("buffs", {})
        for k in buffs:
                buffs[k] = bool(bf.get(k, false))
        var bp2: Dictionary = d.get("bps", {})
        for k in bps:
                bps[k] = bool(bp2.get(k, false))
        var tch: Dictionary = d.get("torch", {})
        torch.owned = bool(tch.get("owned", false))
        torch.battery = float(tch.get("battery", 100.0))
        peddler.visits = int(d.get("peddlerVisits", 0))
        peddler.cd = int(d.get("peddlerCd", 0))
        peddler.here = false
        night_hint_shown = bool(d.get("nightHint", false))
        radio_done = bool(d.get("radioDone", false))
        d1_choice = str(d.get("d1", ""))
        var st: Dictionary = d.get("stats", {})
        for k in stats:
                stats[k] = int(st.get(k, 0))
        weapon_spent = int(d.get("weaponSpent", 0))
        saved_wave = int(d.get("wave", 0))
        # v0.2.4 — ویدیوهای دیده‌شده (ضدپخش مجدد پس از بارگذاری)
        var vs = d.get("videosSeen", {})
        videos_seen = vs.duplicate() if typeof(vs) == TYPE_DICTIONARY else {}
        # توجه: peddlerStock/peddlerHere/peddlerLook در World.continue_game بازیابی می‌شود
        economy_changed.emit()

## پاک‌کردن سیو (بعد از باخت نهایی مطابق مرجع سیو می‌ماند؛ این تابع فقط برای تست/شروع تازه است)
static func delete_save() -> void:
        if FileAccess.file_exists(SAVE_PATH):
                DirAccess.remove_absolute(SAVE_PATH)

static func has_save() -> bool:
        return not load_save_data().is_empty()

# ---------- ریست شروع تازه ----------
func reset() -> void:
        coins = 30
        upgrades = {"weapon": 0, "speed": 0, "health": 0, "trap": 0, "turretUp": 0}
        weapon_owned = {"pistol": true, "shotgun": false, "mg": false}
        current_weapon = "pistol"
        backpack = [null, null, null, null, null, null]
        buffs = {"vest": false, "goldAmmo": false, "helmet": false}
        bps = {"tesla": false, "missile": false, "flame": false}
        torch = {"owned": false, "battery": 100.0}
        peddler = {"cd": 0, "here": false, "visits": 0}
        videos_seen = {}
        night_hint_shown = false
        radio_done = false
        d1_choice = ""
        weapon_spent = 0
        stats = {"kills": 0, "earned": 0, "shots": 0, "maxCombo": 0, "turKills": 0}
        saved_wave = 0
        economy_changed.emit()
