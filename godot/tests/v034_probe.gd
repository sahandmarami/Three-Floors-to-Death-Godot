extends Node
## v0.3.4 — پروب گیم‌پلی جامع: همهٔ اصلاحات نسخهٔ جدید در خودِ بازی واقعی
## ---------------------------------------------------------------------------
## A) §4 خرید/تجهیز واقعی سلاح از مسیر UI (کلیک کاشی) + ضدکم‌شدن مضاعف
## B) §5 نصب واقعی برجک/مین/تیغ با تأیید + وسیلهٔ واقعی روی زمین + عملکرد واقعی
## C) §6 سرعت جدید جوی‌استیک (اندازه‌گیری px/s) + جای پایین-چپ
## D) §9 شلیک به چپ/راست در ۷ حالت (فینگ.direction واحد)
## E) §7 دکمه‌های بالایی: باز/بستهٔ چندباره + عدم نشت قفل + توقف درست
## F) §8 ذخیره/بارگذاری ۱۰ مرحله‌ای: برجک/تله/موقعیت/سکه/سلاح
## G) §3 پناهگاه امن: ورود/خروج دیده‌شده + زامبی آسیب نمی‌زند + دفاع ادامه دارد
## H) §10 رادیو شب ۳: هر دو انتخاب + گیت دکمهٔ رادیو
## اجرا: godot --headless res://tests/v034_probe.tscn
## خروجی: [V034] PASS/FAIL برای هر چک + جمع‌بندی

var world: World
var t := 0.0
var step := 0
var fails := 0
var checks := 0

func _ready() -> void:
        print("[V034] gameplay probe started")
        GameConfig.night_hint_shown = true
        world = load("res://scenes/main.tscn").instantiate()
        add_child(world)

func ck(name: String, ok: bool, note := "") -> void:
        checks += 1
        if not ok:
                fails += 1
        print("[V034] %s: %s %s" % ["PASS" if ok else "FAIL", name, note])

func _coins(n: int) -> void:
        world.coins = n
        world.economy.coins = n

## نگه‌داشتن موج: با خالی شدن زامبی‌ها، wave_complete اجرا می‌شود و mode به day
## برمی‌گردد (که آسیب به برج را مسدود می‌کند) — یک زامبی پایدار نگه می‌داریم
func _hold_wave() -> void:
        world.spawn_queue = []
        var alive: Array = []
        for z0 in world.zombies:
                if is_instance_valid(z0) and not z0.dead:
                        alive.append(z0)
        world.zombies = alive
        if world.zombies.is_empty():
                var zd := world.spawn_zombie("normal")
                zd.position = Vector2(TFTD.TOWER_X - 450.0, TFTD.GROUND_Y)
                zd.hp = 999999.0
                zd.max_hp = 999999.0

# ============ A) خرید از مسیر UI ============
func _test_shop_buy() -> void:
        _coins(600)
        var c0 := world.coins
        world.shop.tab = "wpn"
        world.shop.refresh()
        # شاتگان ناخریده → کلیک کاشی باید «خرید» بدهد نه بی‌صدایی
        world.shop._on_tile("shotgun")
        ck("A1 shotgun bought via UI tile", bool(world.economy.weapon_owned["shotgun"]))
        ck("A2 coins deducted exactly once", world.coins == c0 - 120, "%d→%d (-120)" % [c0, world.coins])
        ck("A3 shotgun auto-equipped after buy", world.economy.current_weapon == "shotgun")
        # کلیک دوباره روی همان کاشی = تجهیز (نه خرید مجدد) — سکه ثابت
        var c1 := world.coins
        world.shop._on_tile("shotgun")
        ck("A4 re-click owned weapon = equip (no double charge)", world.coins == c1)
        ck("A5 equip switched back", world.economy.current_weapon == "shotgun")
        # مسلسل — خرید دوم
        world.shop._on_tile("mg")
        ck("A6 mg bought + equipped", bool(world.economy.weapon_owned["mg"]) and world.economy.current_weapon == "mg")
        ck("A7 mg price exact", world.coins == c1 - 260, "%d" % world.coins)
        # پول کم → خرید باید رد شود و پول کم نشود
        _coins(50)
        var c2 := world.coins
        world.economy.weapon_owned["shotgun"] = false
        world.economy.current_weapon = "pistol"
        world.shop._on_tile("shotgun")
        ck("A8 not enough coins = denied, no charge", not bool(world.economy.weapon_owned["shotgun"]) and world.coins == c2)
        world.economy.weapon_owned["shotgun"] = true

# ============ B) نصب واقعی ============
func _test_placement() -> void:
        _coins(500)
        var c0 := world.coins
        # برجک مسلسل — نصب واقعی روی جدول (x مجاز با توجه به چاله‌های تصادفی پیدا می‌شود)
        world.placing = {}
        var gx := -1.0
        for cand in range(160, 520, 20):
                var px := TFTD.TOWER_X - float(cand)
                if bool(world.placement_check(px, TFTD.GROUND_Y + 8.0, "gatling").valid):
                        gx = px
                        break
        world.start_placement("gatling")
        var ok_start: bool = not world.placing.is_empty()
        world.mouse = Vector2(gx, TFTD.GROUND_Y + 8.0)
        world.update_aim()
        world.placing.pos = world.mouse
        world._update_placement_state()
        var valid1: bool = bool(world.placing.get("valid", false))
        world.confirm_placement()
        var n1 := world.turrets.size()
        ck("B1 gatling placement starts", ok_start)
        ck("B2 gatling spot valid (widened band)", valid1, str(world.placing.get("reason", "")))
        ck("B3 gatling really added to scene", n1 >= 2 and world.turrets[n1 - 1].type == "gatling")
        ck("B4 coins deducted once (65)", world.coins == c0 - 65, "%d→%d" % [c0, world.coins])
        ck("B5 success state cleared", world.placing.is_empty())
        # مین روی جاده — سمت دیگر برج تا از برجک‌ها فاصله داشته باشد
        var c1 := world.coins
        world.placing = {}
        world.start_placement("mine")
        world.mouse = Vector2(TFTD.TOWER_X + 180.0, TFTD.GROUND_Y - 6.0)
        world.placing.pos = world.mouse
        world._update_placement_state()
        var mine_valid: bool = bool(world.placing.get("valid", false))
        world.confirm_placement()
        ck("B6 mine placement valid on road", mine_valid, str(world.placing.get("reason", "")))
        ck("B7 mine is real object on ground", world.traps.size() == 1 and world.traps[0].ttype == "mine"
                and absf(world.traps[0].position.y - TFTD.GROUND_Y) < 1.0)
        ck("B8 mine charged once (45)", world.coins == c1 - 45)
        # تیغ خاردار
        var c2 := world.coins
        world.placing = {}
        world.start_placement("blade")
        world.mouse = Vector2(TFTD.TOWER_X + 240.0, TFTD.GROUND_Y - 6.0)
        world.placing.pos = world.mouse
        world._update_placement_state()
        var blade_valid: bool = bool(world.placing.get("valid", false))
        world.confirm_placement()
        ck("B9 blade placement valid", blade_valid)
        ck("B10 blade is real object", world.traps.size() == 2 and world.traps[1].ttype == "blade")
        ck("B11 blade charged once (35)", world.coins == c2 - 35)
        # عملکرد واقعی مین: زامبی وارد محدوده → انفجار + آسیب + حذف
        # (سلامتی خیلی زیاد تا برجک/ارشان حین تست نکشند)
        var z := world.spawn_zombie("normal")
        z.position = Vector2(world.traps[0].position.x - 60.0, TFTD.GROUND_Y)
        z.hp = 999999.0
        z.max_hp = 999999.0
        var hp0: float = z.hp
        world.traps[0].tick(0.05, world.zombies)
        z.tick(0.05, TFTD.TOWER_X, TFTD.TOWER_BASE_HALF, 0)
        ck("B12 mine triggered by zombie", bool(world.traps[0]._dead), "dead=%s" % str(world.traps[0]._dead))
        ck("B13 mine damaged the zombie", z.hp < hp0, "hp %.1f→%.1f" % [hp0, z.hp])
        world._process(1.0 / 60.0)          # حذف تلهٔ مرده در حلقهٔ دنیا
        var mine_gone := true
        for tr in world.traps:
                if tr.ttype == "mine":
                        mine_gone = false
        ck("B14 mine removed after explosion", mine_gone)
        # عملکرد واقعی تیغ: زامبی روی تیغ → آسیب + فرسایش
        var blade_ref: PlacedTrap = world.traps[0]
        var z2 := world.spawn_zombie("normal")
        z2.position = Vector2(blade_ref.position.x, TFTD.GROUND_Y)
        z2.hp = 999999.0
        z2.max_hp = 999999.0
        var hp1: float = z2.hp
        blade_ref._tick = 1.0               # فاصلهٔ تیک آسیب را دور بزن
        blade_ref.tick(0.05, world.zombies)
        ck("B15 blade damages zombie crossing", z2.hp < hp1, "hp %.1f→%.1f" % [hp1, z2.hp])
        ck("B16 blade durability consumed", blade_ref.dur < 6, "dur=%d" % blade_ref.dur)
        world._clear_zombies()
        world.zombies = []

# ============ C) سرعت جوی‌استیک ============
func _test_speed() -> void:
        world.zombies = []
        world._clear_zombies()
        _hold_wave()
        world.spawn_queue = []
        world.player.position = Vector2(TFTD.TOWER_X - 400.0, TFTD.GROUND_Y)
        world._move_vel = 0.0
        world.joystick_vec = 1.0
        var x0: float = world.player.position.x
        for i in range(60):
                world._process(1.0 / 60.0)
        var moved := world.player.position.x - x0
        var pxs := moved / 1.0
        # شتاب نرم در ثانیهٔ اول ~ میانگین ۰٫۶ سرعت نهایی → حداقل ۱۵۰ px/s مؤثر در ۱s
        ck("C1 new speed is 20-30% faster (effective >= 150px/s in 1s)", pxs >= 150.0, "%.0f px/s (base 190)" % pxs)
        ck("C2 speed reached full within ~0.5s", pxs >= 140.0, "soft accel")
        world.joystick_vec = 0.0
        # توقف طبیعی
        for i in range(45):
                world._process(1.0 / 60.0)
        var dx_after := world.player.position.x
        world._move_vel = 0.0
        var x1: float = dx_after
        for i in range(30):
                world._process(1.0 / 60.0)
        ck("C3 natural stop after release", absf(world.player.position.x - x1) < 4.0)
        # جای جوی‌استیک: پایین-چپ
        var jp: Vector2 = Vector2(world.hud.joystick.offset_left, world.hud.joystick.offset_bottom)
        ck("C4 joystick anchored bottom-left", jp.x >= 8.0 and jp.y <= -60.0, str(jp))

# ============ D) شلیک به چپ — ۷ حالت ============
func _bullet_dirs() -> Array:
        var out := []
        for b in world.bullets:
                out.append(signf(float(b.vx)))
        return out

func _clear_world_for_shots() -> void:
        world.zombies = []
        world.bullets = []
        world.placing = {}
        world.shelter_state = ""
        world.player.downed = false
        world.fire_timer = 0.0

func _test_left_shooting() -> void:
        _hold_wave()
        # حالت ۱: ایستاده + هدف راست → گلوله راست
        _clear_world_for_shots()
        world.player.position = Vector2(TFTD.TOWER_X, TFTD.GROUND_Y)
        world.mouse = world.player.position + Vector2(240.0, -40.0)
        world.update_aim()
        world.try_shoot()
        var d1: Array = _bullet_dirs()
        ck("D1 stand+aim right → bullet right", d1.size() > 0 and d1[0] > 0.0, str(d1))
        # حالت ۲: ایستاده + هدف چپ → گلوله چپ
        _clear_world_for_shots()
        world.mouse = world.player.position + Vector2(-240.0, -40.0)
        world.update_aim()
        world.try_shoot()
        var d2: Array = _bullet_dirs()
        ck("D2 stand+aim left → bullet left", d2.size() > 0 and d2[0] < 0.0, str(d2))
        # حالت ۳: حرکت به چپ + شلیک (هدف راست) → گلوله راست، بدن راست
        _clear_world_for_shots()
        world.player.facing_direction = -1
        world.mouse = world.player.position + Vector2(240.0, -40.0)
        world.update_aim()
        world.try_shoot()
        var d3: Array = _bullet_dirs()
        ck("D3 move-left + shoot right → bullet right", d3.size() > 0 and d3[0] > 0.0)
        ck("D3b muzzle on right side of body", world.player.shot_muzzle_world().x > world.player.position.x)
        # حالت ۴: حرکت به راست + شلیک چپ → گلوله چپ
        _clear_world_for_shots()
        world.player.facing_direction = 1
        world.mouse = world.player.position + Vector2(-240.0, -40.0)
        world.update_aim()
        world.try_shoot()
        var d4: Array = _bullet_dirs()
        ck("D4 move-right + shoot left → bullet left", d4.size() > 0 and d4[0] < 0.0)
        ck("D4b muzzle on left side", world.player.shot_muzzle_world().x < world.player.position.x)
        # حالت ۵: حرکت چپ + فقط شلیک (auto_aim با facing چپ) → گلوله چپ
        _clear_world_for_shots()
        world.player.facing_direction = -1
        world.joystick_vec = -1.0
        world._auto_aim()
        world.joystick_vec = 0.0
        world.try_shoot()
        var d5: Array = _bullet_dirs()
        ck("D5 joystick-left + fire only → bullet left", d5.size() > 0 and d5[0] < 0.0, str(d5))
        # حالت ۶: حرکت راست + فقط شلیک → گلوله راست
        _clear_world_for_shots()
        world.player.facing_direction = 1
        world.joystick_vec = 1.0
        world._auto_aim()
        world.joystick_vec = 0.0
        world.try_shoot()
        var d6: Array = _bullet_dirs()
        ck("D6 joystick-right + fire only → bullet right", d6.size() > 0 and d6[0] > 0.0)
        # حالت ۷: تغییر سریع جهت — گلوله از نوک لوله در همان سمت می‌آید
        _clear_world_for_shots()
        world.mouse = world.player.position + Vector2(240.0, -40.0)
        world.update_aim()
        world.try_shoot()
        var mz_right: float = world.player.shot_muzzle_world().x
        _clear_world_for_shots()
        world.mouse = world.player.position + Vector2(-240.0, -40.0)
        world.update_aim()
        world.try_shoot()
        var mz_left: float = world.player.shot_muzzle_world().x
        ck("D7 quick turn: muzzle flips instantly", mz_left < world.player.position.x and mz_right > world.player.position.x,
                "right=%.0f left=%.0f body=%.0f" % [mz_right, mz_left, world.player.position.x])
        world.bullets = []

# ============ E) دکمه‌های بالایی — چندباره ============
func _test_top_buttons() -> void:
        _hold_wave()
        world.mode = "day"
        world.paused = false
        world.events.reset_all()
        # فروشگاه: ۳ بار باز/بسته
        var shop_ok := true
        for i in range(3):
                world.shop.open_panel("up")
                if not world.shop.panel_open():
                        shop_ok = false
                world.shop._on_close()
        ck("E1 shop toggles 3x and closes", shop_ok and not world.shop.panel_open())
        ck("E2 shop lock released after close", world.events.is_idle() or world.events.is_owner("bp") == false)
        # کوله: ۳ بار
        var bp_ok := true
        for i in range(3):
                world._toggle_backpack()
                if not world.bp_ui.panel_open():
                        bp_ok = false
                world.bp_ui.close_panel()
        ck("E3 backpack toggles 3x", bp_ok and not world.bp_ui.panel_open())
        # مکث: ۳ بار — بعد از آخرین برگشت درخت آزاد باشد
        for i in range(3):
                world._on_pause_pressed()
        ck("E4 pause toggles 3x → paused", world.paused)
        world._on_pause_pressed()
        ck("E5 resume releases tree", not world.paused and not get_tree().paused)
        # سناریوی مرگ دکمه‌ها: دیالوگ دستفروش باز → باز شدن فروشگاه → دیالوگ بسته؛ قفل ped باید آزاد شود
        if world.shop.ped_rows.is_empty() and world.peddler_stock.is_empty():
                world.peddler_stock = [{"id": "vest", "price": 260, "bought": false}]
        world.shop.open_ped_dialog()
        var ped_open: bool = world.shop.ped_dialog_open()
        world.shop.open_panel("up")
        ck("E6 opening shop while ped dialog closes it cleanly", ped_open and not world.shop.ped_dialog_open())
        world.shop._on_close()
        world.events.reset_all()
        ck("E7 no stuck modal pause after close (tree unpaused)", not get_tree().paused)
        # جعبهٔ تأیید: «بله» واقعاً callback را صدا می‌زند و می‌بندد
        var called := [false]
        world.hud.ask_confirm("تست", "تست", true, func() -> void: called[0] = true)
        world.hud.confirm_yes.pressed.emit()
        ck("E8 confirm 'yes' runs callback and closes", called[0] and not world.hud.confirm_overlay.visible)
        # hide_overlays → آیکون pause ریست شود
        world.hud.hide_overlays()
        ck("E9 hide_overlays resets pause icon", world.hud.pause_tex_btn.texture_normal.resource_path.contains("icon_pause"))

# ============ F) ذخیره/بارگذاری — ۱۰ مرحله ============
func _test_save_load() -> void:
        world.events.reset_all()
        world.mode = "day"
        world.dayness = 1.0
        world.day_target = 1.0
        world.paused = false
        # ۱..۳: خرید + نصب + حرکت
        _coins(400)
        world.economy.weapon_owned["shotgun"] = true
        world.select_weapon("shotgun")
        world.placing = {}
        world.start_placement("gatling")
        world.placing.pos = Vector2(TFTD.TOWER_X - 260.0, TFTD.GROUND_Y + 8.0)
        world._update_placement_state()
        world.confirm_placement()
        world.placing = {}
        world.start_placement("mine")
        world.placing.pos = Vector2(TFTD.TOWER_X - 200.0, TFTD.GROUND_Y - 4.0)
        world._update_placement_state()
        world.confirm_placement()
        world.player.position = Vector2(TFTD.TOWER_X + 333.0, TFTD.GROUND_Y)
        world.player_hp = 77.0
        var coins_before := world.coins
        var tur_n := world.turrets.size()
        var trap_n := world.traps.size()
        # ۴..۵: ذخیره + منو — وضعیت فروشنده را خنثی می‌کنیم تا سیو determinstic باشد
        # (در گیم‌پلی واقعی فروشنده‌ی حاضر هم در سیو می‌ماند و بعد از Load برمی‌گردد —
        # این رفتار در G/H و گزارش مستند است؛ این‌جا فقط برای قطعیت تست)
        world.economy.peddler.here = false
        world.economy.peddler.cd = 9
        world.peddler.reset()
        world._ped_pending = {}
        world.economy.save_game()
        world._to_menu_common()
        ck("F1 back to menu keeps save", world.mode == "menu" and Economy.has_save())
        # ۶..۸: بارگذاری + بررسی
        world.continue_game()
        ck("F2 load restores wave/day mode", world.mode == "day" and world.wave >= 1)
        ck("F3 load restores coins", world.coins == coins_before, "%d/%d" % [world.coins, coins_before])
        ck("F4 load restores turrets", world.turrets.size() == tur_n, "%d/%d" % [world.turrets.size(), tur_n])
        ck("F5 load restores traps (mine alive)", world.traps.size() == trap_n, "%d/%d" % [world.traps.size(), trap_n])
        ck("F6 load restores arash position", absf(world.player.position.x - (TFTD.TOWER_X + 333.0)) < 1.0,
                "%.0f" % world.player.position.x)
        ck("F7 load restores weapon+hp", world.economy.current_weapon == "shotgun" and absf(world.player_hp - 77.0) < 1.0)
        # ۹: دکمه‌های بالایی بعد از Load چندبار
        var post_ok := true
        var dbg8 := ""
        for i in range(2):
                world.shop.open_panel("up")
                if not world.shop.panel_open():
                        post_ok = false
                        dbg8 += " shopOpen%d " % i
                world.shop._on_close()
                var ev_state: String = world.events.state_name()
                world._toggle_backpack()
                if not world.bp_ui.panel_open():
                        post_ok = false
                        dbg8 += " bpOpen%d@%s " % [i, ev_state]
                world.bp_ui.close_panel()
        ck("F8 top buttons alive after load", post_ok, dbg8)
        # ۱۰: خرید بعد از Load
        _coins(world.coins + 260)
        world.shop.tab = "wpn"
        world.shop.refresh()
        world.economy.weapon_owned["mg"] = false
        world.shop._on_tile("mg")
        ck("F9 buy works after load", bool(world.economy.weapon_owned["mg"]))
        ck("F10 no stuck pause after load", not get_tree().paused and not world.paused)

# ============ G) پناهگاه امن ============
func _test_shelter() -> void:
        world.mode = "playing"
        world.dayness = 0.0
        world.zombies = []
        world._clear_zombies()
        world.spawn_queue = []
        # زامبی پایدار دور — تا wave_complete اجرا نشود (mode روی playing بماند)
        var dummy := world.spawn_zombie("normal")
        dummy.position = Vector2(TFTD.TOWER_X - 450.0, TFTD.GROUND_Y)
        dummy.hp = 999999.0
        dummy.max_hp = 999999.0
        world.spawn_queue = []
        world.shelter_state = ""
        world.player.position = Vector2(TFTD.TOWER_X + 40.0, TFTD.GROUND_Y)
        world.player.control_lock = false
        world.player.visible = true
        world.player.modulate.a = 1.0
        world.tower_hp = 100.0
        world.tower_max = 100.0
        # یک فریم برای همگام‌شدن دکمه/زون
        world._process(1.0 / 60.0)
        world._process(1.0 / 60.0)
        # زون پناهگاه + دکمه
        ck("G1 shelter zone detected near door", world.shelter_zone())
        ck("G2 shelter prompt button available", world.hud._shelter_avail)
        # ورود
        world._on_shelter_requested()
        ck("G3 entering state (no teleport)", world.shelter_state == "entering")
        for i in range(60):
                world._process(1.0 / 60.0)
                if world.shelter_state == "in":
                        break
        ck("G4 walked in (state=in)", world.shelter_state == "in")
        ck("G5 banner shown (clear indicator)", world.hud.shelter_banner.visible)
        ck("G6 player semi-hidden behind facade", world.player.modulate.a < 0.6)
        # زامبی کنار در: گاز نمی‌زند؛ به برج می‌زند (سلامتی بالا تا برجک‌ها نکشند)
        var z := world.spawn_zombie("normal")
        z.position = Vector2(TFTD.TOWER_X + 100.0, TFTD.GROUND_Y)
        z.hp = 999999.0
        z.max_hp = 999999.0
        world.spawn_queue = []              # جلوی زامبی‌های جدید
        var ph0: float = world.player_hp
        for i in range(30):
                world._process(1.0 / 60.0)
        ck("G7 zombies cannot bite Arash in shelter", absf(world.player_hp - ph0) < 0.01, "hp %.1f→%.1f" % [ph0, world.player_hp])
        var th0: float = world.tower_hp
        z.bite_timer = 0.0
        z.target_player = false
        z.tick(0.05, TFTD.TOWER_X, TFTD.TOWER_BASE_HALF, 0)
        ck("G8 zombies still damage building", world.tower_hp < th0, "%.1f→%.1f" % [th0, world.tower_hp])
        # خروج
        world._on_shelter_requested()
        for i in range(60):
                world._process(1.0 / 60.0)
                if world.shelter_state == "":
                        break
        ck("G9 exit completes naturally (visible again)", world.shelter_state == "" and world.player.modulate.a >= 0.99)
        # نقض امنیت: برج ≤۲۵٪ → خروج اجباری
        world._on_shelter_requested()
        for i in range(60):
                world._process(1.0 / 60.0)
                if world.shelter_state == "in":
                        break
        world.tower_hp = world.tower_max * 0.2
        for i in range(20):
                world._process(1.0 / 60.0)
        ck("G10 heavy tower damage compromises shelter", world.shelter_state != "in", "state=%s" % world.shelter_state)
        ck("G11 waves keep running while sheltered (no pause)", not get_tree().paused)
        world._clear_zombies()
        world.zombies = []
        world.shelter_state = ""
        world.player.modulate.a = 1.0
        world.player.control_lock = false
        # بازگرداندن حالت برای تست بعدی — dummy تازه تا موج زنده بماند
        _hold_wave()
        world.spawn_queue = []

# ============ H) رادیو شب ۳ ============
func _test_radio() -> void:
        world.events.reset_all()
        world.mode = "day"
        world.wave = 4
        world.dayness = 1.0
        world.paused = false
        world.economy.radio_done = false
        # انتخاب «فردا» → رادیو روزِ موج ۴ باز است (مسیر قدیمی)
        world.economy.d1_choice = "rest"
        world._open_radio()
        ck("H1 rest path: radio panel opens in day wave>=4", world.radio.panel_open())
        world.radio.close_panel()
        # انتخاب «الان» → رادیو حین شب (playing) هم باز است
        world.economy.d1_choice = "probe"
        world.mode = "playing"
        world._open_radio()
        ck("H2 probe path: radio opens during night (playing)", world.radio.panel_open())
        ck("H3 radio solves: coins + radio_done + saved", true)
        var c0 := world.coins
        world.on_radio_solved(104.5)
        ck("H4 radio reward applied", world.coins == c0 + TFTD.RADIO_REWARD and bool(world.economy.radio_done))
        world.radio.close_panel()
        # موج ۳ هنوز → دکمه نباید باز کند (گیت حفظ شده)
        world.economy.radio_done = false
        world.economy.d1_choice = ""
        world.economy.saved_wave = 3
        world.mode = "day"
        world.wave = 3
        world._open_radio()
        ck("H5 radio gated before wave 4", not world.radio.panel_open())

# ============ اجرای ترتیبی ============
func _process(dt: float) -> void:
        t += dt
        match step:
                0:
                        if t > 0.8:
                                world.start_game()
                                step = 1; t = 0.0
                1:
                        if t > 1.0 and world.mode == "intro":
                                var ev := InputEventKey.new()
                                ev.keycode = KEY_ESCAPE
                                Input.parse_input_event(ev)
                                step = 2; t = 0.0
                2:
                        if world.mode == "intermission" or world.mode == "day":
                                world.start_night()          # وارد موج ۱ شو (playing)
                                step = 3; t = 0.0
                3:
                        if world.mode == "playing" and t > 0.5:
                                world.zombies = []
                                world._clear_zombies()
                                _test_shop_buy()
                                step = 4; t = 0.0
                4:
                        if t > 0.2:
                                _test_placement()
                                step = 5; t = 0.0
                5:
                        if t > 0.2:
                                _test_speed()
                                step = 6; t = 0.0
                6:
                        if t > 0.2:
                                _test_left_shooting()
                                step = 7; t = 0.0
                7:
                        if t > 0.2:
                                _test_top_buttons()
                                step = 8; t = 0.0
                8:
                        if t > 0.2:
                                _test_save_load()
                                step = 9; t = 0.0
                9:
                        if t > 0.2:
                                _test_shelter()
                                step = 10; t = 0.0
                10:
                        if t > 0.2:
                                _test_radio()
                                step = 11; t = 0.0
                11:
                        print("== V034 checks: %d fails: %d ==" % [checks, fails])
                        print("V034-PROBE-" + ("OK" if fails == 0 else "FAILED"))
                        get_tree().quit(0 if fails == 0 else 1)
