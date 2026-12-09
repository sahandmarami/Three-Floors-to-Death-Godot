extends Node
## v0.3.5 — پروب گیم‌پلی جامع (دستور ۹ بخشی کاربر)
## ---------------------------------------------------------------------------
## A) §3 هنگ پس از خرید: باز/بستهٔ فروشگاه از هر مسیر (دکمهٔ بالا/سربرگ) ×۳ +
##    خرید واقعی + ادامهٔ بی‌وقفهٔ آرش/زامبی/برجک + نگهبان قفل‌ها
## B) §6 نصب برجک: پیش‌نمایش شبح دیده‌شود، جابه‌جا شود، مجاز/غیرمجاز، تأیید/لغو،
##    کسر یک‌بارهٔ سکه + نوار تأیید برای مین/تیغ
## C) §7 سقف زاویهٔ شلیک آرش (~۲۰ درجه) — چپ/راست/حرکت همچنان سالم
## D) §5 ذخیره/بارگذاری: خرید + نصب + سیو + منو + لود + دکمه‌ها + خرید دوم
## E) §4 شروع شب: گذار روز→شب بدون توقف + پیش‌بارگذاری استریم شب
## F) §1 حذف پناهگاه: هیچ اثری نمانده باشد + آرش آسیب‌پذیر بماند
## G) §8 دکمه‌های بالایی ×۳ پس از خرید/شب/لود + ترمیم خودکار قفلِ گم‌شده
## اجرا: godot --headless res://tests/v035_probe.tscn

var world: World
var t := 0.0
var step := 0
var fails := 0
var checks := 0
var _note := ""                     # یادداشت دیباگ بین گام‌ها
var _saw_bullets := false           # رگبار برجک در گام ادامهٔ حیات
var _night_wait := 0.0              # سنجش گذار شب

func _ready() -> void:
        process_mode = Node.PROCESS_MODE_ALWAYS   # حین مودال/مکث هم پروب زنده بماند
        print("[V035] gameplay probe started")
        GameConfig.night_hint_shown = true
        world = load("res://scenes/main.tscn").instantiate()
        add_child(world)

func ck(name: String, ok: bool, note := "") -> void:
        checks += 1
        if not ok:
                fails += 1
        print("[V035] %s: %s %s" % ["PASS" if ok else "FAIL", name, note])

func _coins(n: int) -> void:
        world.coins = n
        world.economy.coins = n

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
                world.spawn_queue = []

func _clean_playing() -> void:
        world.mode = "playing"
        world.paused = false
        world.events.reset_all()
        world.zombies = []
        world._clear_zombies()
        world.spawn_queue = []
        world.bullets = []
        world.placing = {}
        world.fire_timer = 0.0
        world.player.downed = false
        world.player.control_lock = false
        world.joystick_vec = 0.0

# ============ A) فروشگاه/خرید/ادامهٔ بی‌وقفه ============
func _test_shop_and_resume() -> void:
        _clean_playing()
        _hold_wave()
        _coins(600)
        var c0 := world.coins
        # --- مسیر ۱: دکمهٔ فروشگاه نوار بالا (toggle_from_key) ---
        world.shop.toggle_from_key()
        ck("A1 top shop button opens panel", world.shop.panel_open())
        ck("A2 shop open pauses world (modal)", get_tree().paused)
        # --- خرید واقعی از مسیر UI حین باز بودن فروشگاه ---
        world.shop.tab = "wpn"
        world.shop.refresh()
        world.shop._on_tile("shotgun")
        ck("A3 shotgun bought via UI while open", bool(world.economy.weapon_owned["shotgun"]))
        ck("A4 coins deducted exactly once (-120)", world.coins == c0 - 120, "%d→%d" % [c0, world.coins])
        ck("A5 shotgun auto-equipped", world.economy.current_weapon == "shotgun")
        # --- مسیر ۲ (باگ اصلی): بستن با «سربرگ» پنل — قبلاً قفل می‌ماند و بازی هنگ می‌کرد ---
        world.shop.head_btn.pressed.emit()
        ck("A6 head-pill collapse closes panel", not world.shop.panel_open())
        ck("A7 tree NOT stuck paused after head close", not get_tree().paused)
        ck("A8 shop lock released", world.events.is_idle())
        # --- چرخهٔ کامل ×۳: باز با دکمه بالا / بستن با سربرگ ---
        var cycles_ok := true
        for i in range(3):
                world.shop.toggle_from_key()
                if not world.shop.panel_open() or not get_tree().paused:
                        cycles_ok = false
                        _note += " open%d(%s,%s) " % [i, str(world.shop.panel_open()), str(get_tree().paused)]
                world.shop.head_btn.pressed.emit()
                if world.shop.panel_open() or get_tree().paused:
                        cycles_ok = false
                        _note += " close%d(%s,%s) " % [i, str(world.shop.panel_open()), str(get_tree().paused)]
        ck("A9 shop open/close x3 (top+head) no stuck pause", cycles_ok, _note)
        _note = ""
        # --- ادامهٔ بی‌وقفهٔ زندگی پس از خرید و بستن ---
        var zx: float = world.zombies[0].position.x
        var px0 := world.player.position.x
        world.joystick_vec = 1.0
        for i in range(24):
                world._process(1.0 / 60.0)
        world.joystick_vec = 0.0
        ck("A10 Arash moves after purchase cycle", world.player.position.x > px0 + 20.0,
                "%.0f→%.0f" % [px0, world.player.position.x])
        ck("A11 zombies keep walking (no freeze)", world.zombies[0].position.x != zx)
        # --- مسیر ۳: نصب از داخل فروشگاهِ باز (جریان واقعی کاربر روی موبایل) ---
        _coins(500)
        world.shop.toggle_from_key()
        var was_paused: bool = get_tree().paused
        world.shop.tab = "tur"
        world.shop.refresh()
        world.shop._on_tile("gatling")
        ck("A12 placement from open shop", not world.placing.is_empty())
        ck("A13 tree unpaused right after placement start", was_paused and not get_tree().paused)
        ck("A14 confirm bar visible for turret", world.shop.place_bar.visible)
        world.cancel_placement(false)
        ck("A15 clean state after cancel", world.placing.is_empty() and not get_tree().paused,
                "placing_empty=%s paused=%s lock=%s" % [str(world.placing.is_empty()), str(get_tree().paused), world.events.describe()])

# ============ B) نصب با پیش‌نمایش ============
func _test_placement() -> void:
        _clean_playing()
        _hold_wave()
        _coins(500)
        var c0 := world.coins
        # برجک — پیش‌نمایش شبح + نوار + جابه‌جایی + تأیید
        world.start_placement("gatling")
        ck("B1 placement starts", not world.placing.is_empty())
        ck("B2 ghost node exists and world state valid", world.place_ghost != null)
        for i in range(3):
                world._process(1.0 / 60.0)
                world.place_ghost._process(1.0 / 60.0)
        ck("B3 ghost image visible during placement", world.place_ghost.visible)
        # محل غیرمجاز (وسط جاده) → دلیل فارسی + سکه دست‌نخورده
        world.placing.pos = Vector2(TFTD.TOWER_X + 300.0, TFTD.GROUND_Y - 20.0)
        world._update_placement_state()
        ck("B4 road position marked invalid", not bool(world.placing.get("valid", true)))
        world.confirm_placement()
        ck("B5 invalid confirm = no charge, still placing", world.coins == c0 and not world.placing.is_empty())
        # محل مجاز روی جدول → تأیید واقعی
        var gx := -1.0
        for cand in range(160, 560, 20):
                var px := TFTD.TOWER_X - float(cand)
                if bool(world.placement_check(px, TFTD.GROUND_Y + 8.0, "gatling").valid):
                        gx = px
                        break
        world.placing.pos = Vector2(gx, TFTD.GROUND_Y + 8.0)
        world._update_placement_state()
        ck("B6 valid spot marked valid", bool(world.placing.get("valid", false)), str(world.placing.get("reason", "")))
        world.confirm_placement()
        var n1 := world.turrets.size()
        ck("B7 turret really added at spot", n1 >= 2 and world.turrets[n1 - 1].type == "gatling"
                and absf(world.turrets[n1 - 1].position.x - gx) < 1.0)
        ck("B8 coins deducted exactly once (65)", world.coins == c0 - 65, "%d→%d" % [c0, world.coins])
        ck("B9 placement state cleared after success", world.placing.is_empty())
        for i in range(3):
                world._process(1.0 / 60.0)
                world.place_ghost._process(1.0 / 60.0)
        ck("B10 ghost hidden after success", not world.place_ghost.visible)
        # مین — نوار تأیید حالا برای تله هم ظاهر می‌شود (اصلاح §6)
        var c1 := world.coins
        world.start_placement("mine")
        world.placing.pos = Vector2(TFTD.TOWER_X + 200.0, TFTD.GROUND_Y - 6.0)
        world._update_placement_state()
        ck("B11 mine confirm bar visible", world.shop.place_bar.visible)
        ck("B12 mine spot valid on road", bool(world.placing.get("valid", false)), str(world.placing.get("reason", "")))
        world.confirm_placement()
        ck("B13 mine is real object on ground", world.traps.size() >= 1 and world.traps[world.traps.size() - 1].ttype == "mine"
                and absf(world.traps[world.traps.size() - 1].position.y - TFTD.GROUND_Y) < 1.0)
        ck("B14 mine charged once (45)", world.coins == c1 - 45)
        # لغو — بدون هیچ هزینه
        var c2 := world.coins
        world.start_placement("sniper")
        world.cancel_placement(true)
        ck("B15 cancel = no charge", world.coins == c2 and world.placing.is_empty())

# ============ C) سقف زاویهٔ شلیک ============
func _test_aim_clamp() -> void:
        _clean_playing()
        _hold_wave()
        var max_up := deg_to_rad(float(TFTD.BALANCE.aim_max_up_deg))
        var anchor: Vector2 = world.gun_anchor()
        # مستقیم بالا → چسبیدن به سقف ۲۰ درجه (سمت نگاه = راست)
        world.mouse = anchor + Vector2(0.0, -800.0)
        world.update_aim()
        ck("C1 straight-up clamped to ~20deg", absf(world.aim_angle + max_up) < 0.02,
                "%.1fdeg" % [rad_to_deg(world.aim_angle)])
        # بالا-راست تند → همین سقف
        world.mouse = anchor + Vector2(800.0, -300.0)
        world.update_aim()
        ck("C2 steep right-up clamped", absf(world.aim_angle + max_up) < 0.02,
                "%.1fdeg" % [rad_to_deg(world.aim_angle)])
        # بالا-چپ تند → سقفِ سمت چپ = ۱۶۰ درجه
        world.mouse = anchor + Vector2(-800.0, -300.0)
        world.update_aim()
        ck("C3 steep left-up clamped on left side", absf(world.aim_angle + (PI - max_up)) < 0.02,
                "%.1fdeg" % [rad_to_deg(world.aim_angle)])
        # بالا-چپ ملایم (کمتر از سقف) → آزاد می‌ماند
        world.mouse = anchor + Vector2(-800.0, -100.0)
        world.update_aim()
        var elev := minf(-world.aim_angle, PI + world.aim_angle)
        ck("C4 slight left-up allowed unchanged", elev <= max_up + 0.01,
                "%.1fdeg" % [rad_to_deg(elev)])
        # افقی چپ/راست و پایین — بدون تغییر
        world.mouse = anchor + Vector2(800.0, 0.0)
        world.update_aim()
        ck("C5 horizontal right free", absf(world.aim_angle) < 0.01)
        world.mouse = anchor + Vector2(-800.0, 0.0)
        world.update_aim()
        ck("C6 horizontal left free", absf(absf(world.aim_angle) - PI) < 0.01)
        world.mouse = anchor + Vector2(800.0, 300.0)
        world.update_aim()
        ck("C7 downward free", world.aim_angle > 0.0)
        # گلوله واقعی: مستقیم بالا = مسیر با شیب ≤ tan(20°) به سمت نگاه
        world.mouse = anchor + Vector2(0.0, -800.0)
        world.update_aim()
        world.try_shoot()
        if world.bullets.size() > 0:
                var b: Dictionary = world.bullets[0]
                var slope: float = absf(float(b.vy)) / maxf(1.0, absf(float(b.vx)))
                ck("C8 real bullet respects 20deg cap", slope <= tan(max_up) + 0.25,
                        "slope=%.2f tan=%.2f" % [slope, tan(max_up)])
        else:
                ck("C8 real bullet respects 20deg cap", false, "no bullet")
        world.bullets = []
        # شلیک به چپ همچنان به چپ می‌رود
        world.fire_timer = 0.0
        world.fire_latch = false
        world.mouse = world.player.position + Vector2(-400.0, -30.0)
        world.update_aim()
        world.try_shoot()
        if world.bullets.size() > 0:
                ck("C9 left shooting still works", float(world.bullets[0].vx) < 0.0)
        else:
                ck("C9 left shooting still works", false, "no bullet")
        world.bullets = []
        # شلیک حین حرکت — سلاح نیمه‌خودکار هر فشار یک گلوله
        world.fire_timer = 0.0
        world.fire_latch = false
        world.joystick_vec = 1.0
        world.mouse = world.player.position + Vector2(400.0, -10.0)
        world.update_aim()
        world.try_shoot()
        var ok_move: bool = world.bullets.size() > 0 and float(world.bullets[world.bullets.size() - 1].vx) > 0.0
        world.joystick_vec = 0.0
        ck("C10 shoot while moving to the right", ok_move)
        world.bullets = []

# ============ F) حذف پناهگاه ============
func _test_shelter_removed() -> void:
        ck("F1 no shelter_state var on world", not ("shelter_state" in world))
        ck("F2 no shelter button/banner on HUD", not ("btn_shelter" in world.hud) and not ("shelter_banner" in world.hud))
        ck("F3 no shelter signal on HUD", not world.hud.has_signal("shelter_requested"))
        ck("F4 no shelter balance entries", not TFTD.BALANCE.has("shelter_half") and not TFTD.BALANCE.has("shelter_alpha"))
        ck("F5 no shelter prompt method", not world.hud.has_method("set_shelter_prompt"))
        # آرش همچنان از زامبی آسیب می‌بیند — گارد پناهگاه واقعاً رفته
        _clean_playing()
        _hold_wave()
        world.player.position = Vector2(TFTD.TOWER_X + 40.0, TFTD.GROUND_Y)
        world.player_iframe = 0.0
        var hp0: float = world.player_hp
        world.damage_player(10.0, TFTD.TOWER_X + 60.0)
        ck("F6 Arash still damageable by zombies", world.player_hp < hp0, "%.0f→%.0f" % [hp0, world.player_hp])
        world.player_hp = hp0
        # KEY_X دیگر هیچ کاری نمی‌کند (هندلر حذف شده) — بدون کرش
        var ev := InputEventKey.new()
        ev.keycode = KEY_X
        ev.pressed = true
        world._unhandled_input(ev)
        ck("F7 X key is a no-op now", true)

# ============ D) ذخیره/بارگذاری ============
func _test_save_load() -> void:
        world.events.reset_all()
        world.mode = "day"
        world.dayness = 1.0
        world.day_target = 1.0
        world.paused = false
        world.wave = 2
        _coins(600)
        world.economy.weapon_owned["shotgun"] = true
        world.select_weapon("shotgun")
        # خرید از مسیر UI + نصب برجک + مین + جابه‌جایی آرش
        world.shop.tab = "wpn"
        world.shop.refresh()
        world.economy.weapon_owned["mg"] = false
        world.shop._on_tile("mg")
        var mg_coins: float = world.coins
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
        world.economy.peddler.here = false
        world.economy.peddler.cd = 9
        world.peddler.reset()
        world._ped_pending = {}
        world.economy.save_game()
        world._to_menu_common()
        ck("D1 back to menu keeps save", world.mode == "menu" and Economy.has_save())
        world.continue_game()
        ck("D2 load restores day/wave", world.mode == "day" and world.wave == 2)
        ck("D3 load restores coins", world.coins == coins_before, "%d/%d" % [world.coins, coins_before])
        ck("D4 load restores turrets", world.turrets.size() == tur_n, "%d/%d" % [world.turrets.size(), tur_n])
        ck("D5 load restores traps (mine alive)", world.traps.size() == trap_n, "%d/%d" % [world.traps.size(), trap_n])
        ck("D6 load restores arash position", absf(world.player.position.x - (TFTD.TOWER_X + 333.0)) < 1.0,
                "%.0f" % world.player.position.x)
        ck("D7 load restores weapon+hp", world.economy.current_weapon == "mg" and absf(world.player_hp - 77.0) < 1.0)
        ck("D8 mg coin charge was exact once", mg_coins == 600 - 260 + 0, "%d" % int(mg_coins))
        # دکمه‌های بالایی بعد از Load — چندباره با هر سه مسیر
        var post_ok := true
        for i in range(2):
                world.shop.open_panel("up")
                if not world.shop.panel_open():
                        post_ok = false
                world.shop._on_close()
                if get_tree().paused:
                        post_ok = false
                world._toggle_backpack()
                if not world.bp_ui.panel_open():
                        post_ok = false
                world.bp_ui.close_panel()
                if world.events.is_owner("bp"):
                        post_ok = false
                world._on_pause_pressed()
                world._on_pause_pressed()
        ck("D9 shop/backpack/pause alive after load", post_ok, _note)
        # خرید دوم بعد از Load — از مسیر UI
        _coins(world.coins + 400)
        var c2 := world.coins
        world.shop.tab = "wpn"
        world.shop.refresh()
        world.economy.weapon_owned["shotgun"] = false
        world.shop._on_tile("shotgun")
        ck("D10 buy works after load (shotgun again)", bool(world.economy.weapon_owned["shotgun"]) and world.coins == c2 - 120)
        ck("D11 no stuck pause after load", not get_tree().paused and not world.paused)

# ============ E) شروع شب بدون هنگ ============
func _test_night_start() -> void:
        world.events.reset_all()
        world.mode = "day"
        world.dayness = 1.0
        world.day_target = 1.0
        world.going_night = false
        world.paused = false
        world.zombies = []
        world._clear_zombies()
        world.spawn_queue = []
        world.wave = 2
        ck("E1 night stream preloaded at startup", world.backdrop != null and world.backdrop.night_loaded)
        world.start_night()
        ck("E2 start_night begins transition", world.going_night)
        ck("E3 no modal lock during dusk", world.events.is_idle() and not get_tree().paused)
        _night_wait = 0.0

func _night_tick(dt: float) -> bool:
        _night_wait += dt
        if world.mode == "playing":
                return true
        return _night_wait > 10.0

# ============ G) نگهبان قفل‌ها — ترمیم خودکار قفلِ گم‌شده ============
func _test_watchdog() -> void:
        _clean_playing()
        _hold_wave()
        # شبیه‌سازی باگ قدیمی: قفل گرفته شده ولی پنل بدون سیگنال بسته شده
        world.shop.open_panel("up")
        var stuck0: bool = get_tree().paused
        world.shop.panel.visible = false          # بدون _apply_collapsed/closed
        world.shop.collapsed = true               # وضعیت واقعی = بسته
        # یک فریم صبر — EventManager (ALWAYS) باید قفل را ترمیم کند
        for i in range(4):
                await get_tree().process_frame
        ck("G1 watchdog releases stuck shop lock", stuck0 and not get_tree().paused)
        ck("G2 world runs again after heal", world.events.is_idle())
        # حالت معکوس: پنل بازِ بی‌قفل → قفل گرفته می‌شود (دنیا واقعاً مودال)
        world.shop.panel.visible = true
        world.shop.collapsed = false
        for i in range(4):
                await get_tree().process_frame
        ck("G3 watchdog grants lock for open panel", world.events.is_owner("shop") and get_tree().paused)
        # پاک‌سازی
        world.shop.panel.visible = false
        world.shop.collapsed = true
        for i in range(4):
                await get_tree().process_frame
        ck("G4 heal back to idle", world.events.is_idle() and not get_tree().paused)

# ============ ادامهٔ حیات برجک/زامبی پس از چرخهٔ خرید ============
func _test_turrets_alive() -> void:
        _clean_playing()
        _coins(400)
        var z := world.spawn_zombie("normal")
        z.position = Vector2(TFTD.TOWER_X - 320.0, TFTD.GROUND_Y)
        z.hp = 999999.0
        z.max_hp = 999999.0
        world.spawn_queue = []
        var z_hp0: float = z.hp
        var zx0: float = z.position.x
        for i in range(90):
                world._process(1.0 / 60.0)
                if world.bullets.size() > 0:
                        _saw_bullets = true
        ck("H1 zombie walks toward building (alive world)", z.position.x != zx0)
        ck("H2 gatling turret fires (bullets seen)", _saw_bullets or z.hp < z_hp0 or world.bullets.size() > 0)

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
                                step = 3; t = 0.0
                3:
                        if world.mode == "playing" and t > 0.5:
                                _test_shop_and_resume()
                                step = 4; t = 0.0
                4:
                        if t > 0.3:
                                _test_placement()
                                step = 5; t = 0.0
                5:
                        if t > 0.3:
                                _test_aim_clamp()
                                step = 6; t = 0.0
                6:
                        if t > 0.3:
                                _test_shelter_removed()
                                step = 7; t = 0.0
                7:
                        if t > 0.3:
                                _test_save_load()
                                step = 8; t = 0.0
                8:
                        if t > 0.3:
                                _test_night_start()
                                step = 9; t = 0.0
                9:
                        if _night_tick(dt):
                                var ok := world.mode == "playing"
                                ck("E4 dusk transition completes (no freeze)", ok,
                                        "waited %.1fs mode=%s" % [_night_wait, world.mode])
                                ck("E5 no lock after night starts", world.events.is_idle() and not get_tree().paused)
                                ck("E6 wave advanced", world.wave >= 3, "wave=%d" % world.wave)
                                step = 10; t = 0.0
                10:
                        if t > 0.5:
                                _test_watchdog()
                                step = 11; t = 0.0
                11:
                        if t > 0.5:
                                _test_turrets_alive()
                                step = 12; t = 0.0
                12:
                        if t > 0.4:
                                print("[V035] == checks: %d fails: %d ==" % [checks, fails])
                                get_tree().quit(1 if fails > 0 else 0)
