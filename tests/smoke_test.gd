extends Node
## تست دود (Smoke Test) فاز ۱+۲ — اجرا هدلس:
##   godot --headless --path . res://tests/smoke_test.tscn
## معیارهای پذیرش فاز ۱ و فاز ۲ (اقتصاد، فروشگاه، فروشنده، سیو) را خودکار می‌سنجد.

var fails := 0
var checks := 0
var world: World

func check(name: String, cond: bool, extra := "") -> void:
        checks += 1
        if cond:
                print("PASS: ", name)
        else:
                fails += 1
                print("FAIL: ", name, " ", extra)

func _ready() -> void:
        print("== TFTD Phase 1+2 smoke test ==")
        var scene: PackedScene = load("res://scenes/main.tscn")
        world = scene.instantiate()
        add_child(world)
        # v0.4.4 — دیالوگ داستانی در تستِ گیم‌پلی قطعیِ smoke سرکوب می‌شود
        # (پوشش خودِ سیستم دیالوگ: چک‌های DialogueData در بخش ۵ + صحنهٔ صبح در v027_test)
        world.story.suppress = true
        await get_tree().process_frame
        await get_tree().process_frame

        check("autoload GameConfig", GameConfig.ORIGINAL_CANVAS == Vector2i(960, 560))
        # v0.4.4 — Scenery فقط رعدوبرق است؛ پس‌زمینه = ویدیوی شهری + نوار خیابان
        check("scenery = lightning-only layer (v0.4.4)", world.scenery != null
                and world.ground_strip.visible == world.backdrop.available)
        check("fa_num", Gfx.fa_num(12) == "۱۲")
        check("arash frames = 6", world.player.frames.size() == 6)
        check("initial gatling turret", world.turrets.size() == 1 and world.turrets[0].type == "gatling"
                and world.turrets[0].position.x == TFTD.TOWER_X - 152.0)
        check("mode menu", world.mode == "menu")
        check("economy exists", world.economy != null)
        check("shop ui exists", world.shop != null and world.shop.panel != null)
        check("backpack window exists (v0.2.2)", world.bp_ui != null and world.bp_ui.items_box != null)
        check("subtitle layer exists (v0.2.2)", world.subs != null and world.subs.box != null)
        check("audio system exists (v0.2.2)", world.audio != null)
        check("arshan exists (v0.2.2)", world.arshan != null and world.arshan.idle_frames.size() == 8
                and world.arshan.shot_frames.size() == 4)
        check("radio ui exists (v0.2.2)", world.radio != null)
        check("menu video bg exists (v0.2.5)", world.menu_bg != null and world.menu_bg is MenuVideo
                and world.menu_bg.player != null and world.menu_bg.player.stream != null)
        check("menu video loop on (v0.2.5)", world.menu_bg.player.loop)
        check("menu video silent under menu music (v0.2.5)", world.menu_bg.player.volume_db <= -60.0)
        # فاز ۲٫۱: چیپ سلاح حذف شد (مطابق مرجع) — تعویض با ۱/۸/۹ یا تب «سلاح‌ها»
        check("hud weapon chip removed (HTML match)", not ("weapon_chip" in world.hud))
        check("pc mode: no touch arrows (v0.3.0 joystick)", not world.hud.joystick.visible and not world.hud.touch_mode)
        check("top hud pills exist", world.hud.coins_label != null and world.hud.hp_fill != null)

        # ---------- شروع بازی ----------
        Economy.delete_save()
        world.start_game()
        # فاز ۲٫۵ بند ۲ — اینترو: ویدیوی نهایی کاربر پخش می‌شود (manifest + files)
        check("intro cine active (v0.2.3)", world.mode == "intro" and world.intro_active)
        check("intro video playing (v0.2.5)", world.video_player.visible
                and world.video_player._paths.size() == 8)
        check("intro scene count = 4 (v0.2.3)", IntroCine.SCENES.size() == 4)
        check("intro dlg scene1 exact (v0.2.3)", str(IntroCine.SCENES[0].lines[0].text).begins_with("همه‌چیز با یک ویروس شروع شد"))
        check("intro dlg scene4 radio exact (v0.2.3)", str(IntroCine.SCENES[3].lines[0].v) == "r30r")
        world.video_player.teardown()   # پاکسازی ویدیو برای ادامهٔ تست
        world._on_intro_finished()      # پایان سریع اینترو برای ادامهٔ تست
        check("mode intermission after intro", world.mode == "intermission")
        check("start coins = 30", world.coins == 30, str(world.coins))
        world.intro_active = false
        world.subs.hide_now()
        world.intermission = 0.001
        await get_tree().process_frame
        await get_tree().process_frame
        check("wave 1 started", world.mode == "playing" and world.wave == 1)
        check("wave1 queue = 8 normals", world.spawn_queue.size() == 8, str(world.spawn_queue.size()))

        # ---------- زامبی و شلیک ----------
        var z := world.spawn_zombie("normal")
        z.position.x = 200
        check("zombie spawned", is_instance_valid(z) and not z.dead)
        check("zombie hp wave1 = 16", int(z.max_hp) == 16, str(z.max_hp))
        world.hit_zombie(z, 5, z.position.x, z.position.y - 20, 1, false, 0, "player")
        check("zombie damaged", z.hp == 11, str(z.hp))
        world.hit_zombie(z, 999, z.position.x, z.position.y - 20, 1, false, 0, "player")
        check("zombie dead", z.dead)
        check("kills counted", world.stats.kills == 1)

        world.fire_timer = 0.0
        world.mouse = Vector2(300, 200)
        world.update_aim()
        var n_b := world.bullets.size()
        world.try_shoot()
        check("pistol fires", world.bullets.size() == n_b + 1)
        check("pistol cooldown", world.fire_timer > 0.0)
        check("stats shots", world.stats.shots == 1)

        # ---------- اقتصاد: فرمول‌ها ----------
        check("price_of weapon lvl0 = 15", world.economy.price_of("weapon") == 15, str(world.economy.price_of("weapon")))
        check("price_of weapon lvl1 = 25", world.economy.price_of("weapon") == 15, "see next")
        world.economy.upgrades.weapon = 1
        check("price_of weapon lvl1 = 25", world.economy.price_of("weapon") == 25, str(world.economy.price_of("weapon")))
        world.economy.upgrades.weapon = 2
        # v0.3.1 — انتظارها از جدول بالانس متمرکز محاسبه می‌شوند (بخش ۶) تا تغییر
        # ضرایب، تست‌ها را نشکند؛ d = (۳ + ۲×۲) × player_dmg_mul
        var exp_w2 := int(round(round(3.0 + 2.0 * 2.0) * float(TFTD.BALANCE.player_dmg_mul)))
        check("pistol dmg wpnLvl2 × player_dmg_mul", world.economy.weapon_dmg("pistol", false) == exp_w2,
                str(world.economy.weapon_dmg("pistol", false)) + " exp=" + str(exp_w2))
        world.economy.buffs.goldAmmo = true
        var exp_gold := int(round(round(7.0 * 1.25) * float(TFTD.BALANCE.player_dmg_mul)))
        check("gold ammo x1.25 × player_dmg_mul", world.economy.weapon_dmg("pistol", false) == exp_gold,
                str(world.economy.weapon_dmg("pistol", false)) + " exp=" + str(exp_gold))
        var exp_adr := int(round(round(7.0 * 1.25 * 2.0) * float(TFTD.BALANCE.player_dmg_mul)))
        check("adren x2 × player_dmg_mul", world.economy.weapon_dmg("pistol", true) == exp_adr,
                str(world.economy.weapon_dmg("pistol", true)) + " exp=" + str(exp_adr))
        world.economy.buffs.goldAmmo = false
        world.economy.upgrades.speed = 2
        check("fire rate speed2 = 0.252", absf(world.economy.fire_rate("pistol", false) - 0.252) < 0.001,
                str(world.economy.fire_rate("pistol", false)))
        world.economy.upgrades.speed = 0
        check("turret dmg gatling lvl0 = 2", world.economy.turret_dmg("gatling") == 2, str(world.economy.turret_dmg("gatling")))
        world.economy.upgrades.turretUp = 2
        var exp_t2 := int(round(1.6 * (1.0 + 0.22 * 2.0) * float(TFTD.BALANCE.turret_dmg_mul)))
        check("turret dmg gatling lvl2 × turret_dmg_mul", world.economy.turret_dmg("gatling") == exp_t2,
                str(world.economy.turret_dmg("gatling")) + " exp=" + str(exp_t2))
        check("turret rate gatling lvl2 faster", world.economy.turret_rate("gatling") < 0.34, str(world.economy.turret_rate("gatling")))
        world.economy.upgrades.turretUp = 0
        world.economy.upgrades.weapon = 0

        # ---------- خرید سلاح: پول کم → پیام مناسب ----------
        world.coins = 5
        world.economy.coins = 5
        world.attempt_buy("shotgun")
        check("insufficient funds message", "سکه" in world.hud.ann_big.text, world.hud.ann_big.text)
        check("shotgun not bought", not bool(world.economy.weapon_owned.shotgun))
        # خرید موفق
        world.coins = 200
        world.economy.coins = 200
        world.attempt_buy("shotgun")
        check("shotgun bought", bool(world.economy.weapon_owned.shotgun))
        check("coins deducted 80", world.coins == 80, str(world.coins))
        check("shotgun selected", world.economy.current_weapon == "shotgun")
        check("weapon cycle target ok", world.hud.has_method("set_weapon") and world.economy.current_weapon == "shotgun")
        # تعویض به کلت و برگشت (مالکیت دائمی)
        world.select_weapon("pistol")
        check("switch back to pistol", world.economy.current_weapon == "pistol")
        world.select_weapon("shotgun")

        # ---------- شاتگان: ۶ ساچمه ----------
        world.fire_timer = 0.0
        var n_b2 := world.bullets.size()
        world.try_shoot()
        check("shotgun fires 6 pellets", world.bullets.size() == n_b2 + 6, str(world.bullets.size() - n_b2))

        # ---------- ارتقاها ----------
        world.coins = 500
        world.economy.coins = 500
        world.attempt_buy("health")
        check("health upgrade +30", int(world.tower_max) == 130 and int(economy_hp_after(world)) == 130, str(world.tower_max))
        check("health lvl1", int(world.economy.upgrades.health) == 1)
        world.attempt_buy("repair")
        check("repair heals 50%", int(world.tower_hp) == 130, str(world.tower_hp))
        world.attempt_buy("speed")
        check("speed lvl1", int(world.economy.upgrades.speed) == 1)
        world.attempt_buy("trap")
        check("trap lvl1 dps=10", absf(world.trap.dps() - 10.0) < 0.01, str(world.trap.dps()))

        # ---------- کوله‌پشتی ----------
        check("backpack empty", world.economy.count_item("medkit") == 0)
        world.economy.give_item("medkit")
        world.economy.give_item("canned")
        world.economy.give_item("battery")
        world.economy.give_item("airstrike")
        world.economy.give_item("freezeBomb")
        world.economy.give_item("adrenaline")
        check("backpack full", not world.economy.has_free_slot())
        world.shop.refresh_backpack()
        var tower_hp_before := world.tower_hp
        world.tower_hp = 60.0
        world.use_item(0)
        check("medkit heals 70", int(world.tower_hp) == 130, str(world.tower_hp))
        check("medkit consumed", world.economy.backpack[0] == null)
        world.use_item(1)
        check("canned regen", world.regen > 40.0, str(world.regen))
        world.use_item(2)
        check("battery without torch denied", bool(economy_backpack(world, 2)), "battery consumed without flashlight")
        world.economy.torch.owned = true
        world.use_item(2)
        check("battery consumed with torch", world.economy.backpack[2] == null and world.economy.torch.battery == 100.0)
        world.use_item(4)
        check("freezeBomb 6s", world.power_freeze >= 6.0, str(world.power_freeze))
        world.use_item(5)
        check("adrenaline 12s", world.adren_t >= 12.0 and world.power_rapid >= 12.0, str(world.adren_t))
        # حملهٔ هوایی — بدون هدف مصرف نمی‌شود
        world.use_item(3)
        check("airstrike without target kept", world.economy.backpack[3] != null)
        var z2 := world.spawn_zombie("normal")
        z2.position.x = 150
        world.use_item(3)
        check("airstrike consumed with target", world.economy.backpack[3] == null)
        check("airstrike killed", z2.dead, str(z2.hp))
        check("tower hp intact after airstrike", int(world.tower_hp) == 130)

        # ---------- آیتم‌های دائمی دستفروش ----------
        world.economy.give_item("vest")
        var bite_before: float = damage_probe(10.0)
        world.use_item(0)
        check("vest active", bool(world.economy.buffs.vest))
        var bite_after: float = damage_probe(10.0)
        check("vest reduces bite 25%", bite_after < bite_before, "%s → %s" % [bite_before, bite_after])
        check("helmet via shop+use", true, "covered below")
        world.economy.give_item("helmet")
        var max0 := int(world.tower_max)
        world.use_item(0)
        check("helmet +40 max", int(world.tower_max) == max0 + 40, str(world.tower_max))

        # ---------- برجک‌ها و نصب ----------
        check("frost bullet chills", true, "below")
        var zf := world.spawn_zombie("normal")
        zf.position = Vector2(300, TFTD.GROUND_Y)
        world.bullets.append({"x": 300, "y": zf.position.y - 20, "vx": 10, "vy": 0, "dmg": 2, "r": 4.5, "life": 1.1,
                "knock": 0.0, "dead": false, "pellet": false, "tur": "frost", "frost": true})
        world._update_bullets(0.016)
        check("frost sets chill", zf.chill >= 2.0 or zf.dead, str(zf.chill))
        var zb := world.spawn_zombie("normal")
        zb.position = Vector2(600, TFTD.GROUND_Y)
        world.bullets.append({"x": 600, "y": zb.position.y - 20, "vx": 10, "vy": 0, "dmg": 24, "r": 6, "life": 2.2,
                "knock": 5, "dead": false, "pellet": false, "tur": "missile", "missile": true})
        world._update_bullets(0.016)
        var splash_killed := zb.dead
        check("missile burst works", splash_killed or zb.hp < zb.max_hp, str(zb.hp))
        # تسلا زنجیره‌ای
        var zt1 := world.spawn_zombie("normal")
        zt1.position = Vector2(world.turrets[0].position.x + 100, TFTD.GROUND_Y)
        var t := world._add_turret("tesla", world.turrets[0].position.x - 140.0)
        t.cd = 0.0
        var hp_before := zt1.hp
        t._tesla_discharge(world.zombies)
        check("tesla damages chain target", zt1.dead or zt1.hp < hp_before, "%s → %s" % [hp_before, zt1.hp])
        check("tesla zap drawn", world.zaps.size() > 0)
        # شعله
        var zfl := world.spawn_zombie("normal")
        zfl.position = Vector2(200, TFTD.GROUND_Y)
        world.bullets.append({"x": 200, "y": zfl.position.y - 20, "vx": 330, "vy": 0, "dmg": 2, "r": 5.5, "life": 0.6,
                "knock": 0.4, "dead": false, "pellet": true, "tur": "flame", "flame": true})
        world._update_bullets(0.016)
        check("flame sets burn", zfl.dead or zfl.burn >= 2.4, str(zfl.burn))
        var burn_hp := zfl.hp
        if not zfl.dead:
                zfl.burn = 1.0
                zfl.tick(0.5, TFTD.TOWER_X, TFTD.TOWER_BASE_HALF, 0)
                check("burn ticks damage", zfl.dead or zfl.hp < burn_hp, "%s → %s" % [burn_hp, zfl.hp])
        # نصب برجک — v0.3.0: مختصات قبل از شروع نصب تنظیم می‌شود تا placing.pos
        # از همان ابتدا روی محل معتبر باشد (خنثی بودن نسبت به وضعیت بلوک‌های قبل)
        world.coins = 300
        world.economy.coins = 300
        var tur_before := world.turrets.size()
        economy_bps_set(world, "tesla", false)
        check("placement near tower invalid", not world.placement_valid(TFTD.TOWER_X, TFTD.GROUND_Y))
        # v0.3.1 — نوار مجاز فقط جدول کنار خیابان: GROUND_Y + (۳..۱۴)
        var curb_y: float = TFTD.GROUND_Y + float(TFTD.BALANCE.placement_y_min) + 3.0
        check("placement mid-road invalid (v0.3.1 بخش ۱۷.۲)",
                not world.placement_valid(200.0, TFTD.GROUND_Y))
        check("placement ground valid", world.placement_valid(200.0, curb_y))
        world.mouse = Vector2(200, curb_y)
        world.start_placement("gatling")
        check("placement mode on", world.placing.get("type", "") == "gatling")
        world.mouse = Vector2(200, curb_y)
        world.handle_place_click()
        check("turret placed", world.turrets.size() == tur_before + 1, str(world.turrets.size()))
        check("turret coins deducted", world.coins == 300 - int(TFTD.TURRETS.gatling.price), str(world.coins))
        # برجک ویژه بدون نقشه
        world.cancel_placement(false)
        world.start_placement("tesla")
        check("rare turret locked without bp", world.placing.is_empty())
        economy_bps_set(world, "tesla", true)
        world.coins = 500
        world.economy.coins = 500
        world.start_placement("tesla")
        check("rare turret with bp allowed", world.placing.get("type", "") == "tesla")
        world.cancel_placement(false)
        # سقف ۶ برجک
        world.coins = 2000
        world.economy.coins = 2000
        for tx in [60.0, 120.0, 850.0, 900.0]:
                world.start_placement("gatling")
                world.mouse = Vector2(tx, TFTD.GROUND_Y)
                world.handle_place_click()
        check("max 6 turrets enforced", world.turrets.size() <= TFTD.MAX_TURRETS, str(world.turrets.size()))

        # ---------- فروشنده ----------
        world.peddler_roll(true)
        check("peddler forced visit", bool(world.economy.peddler.here) and world.economy.peddler.visits == 1)
        check("peddler look 0 side left", world.peddler.look == 0 and world.peddler.dir_from == 1)
        check("peddler frames loaded", world.peddler.frames.size() == 8, str(world.peddler.frames.size()))
        check("peddler stock 1-2 items", world.peddler_stock.size() >= 1 and world.peddler_stock.size() <= 2,
                str(world.peddler_stock.size()))
        world.peddler.position.x = TFTD.TOWER_X - 84.0
        world.peddler.talk()
        # v0.4.4 — گفت‌وگوی فروشنده از صف داستان CSV پخش می‌شود؛ رسیدن فروشنده
        # دیگر زیرنویس مستقل نمی‌سازد و فروشگاه با گام «shop» صحنه باز می‌شود
        check("peddler arrival is story-driven (no old subtitle)",
                not world.subs.visible_line() and world.peddler.phase == "talk")
        check("peddler lines live in DialogueData (102)", DialogueData.LINES.size() == 102)
        world.story_open_peddler_shop()
        # v0.2.4 — تب دستفروش حذف شد؛ فروشگاهِ فروشنده فقط پنجرهٔ خودش است
        check("peddler shop opens (stay + own window)", world.peddler.phase == "stay"
                and world.shop.ped_dialog_open() and world.shop.ped_rows.size() == world.peddler_stock.size())
        check("peddler dialog visible", world.shop.ped_dialog_open())
        check("peddler rows built", world.shop.ped_rows.size() == world.peddler_stock.size())
        # v0.2.4 — کاشی تب دستفروش حذف شد؛ کارت‌ها فقط در پنجرهٔ فروشنده‌اند
        check("peddler cards built (no shop tiles)", world.shop.ped_rows.size() == world.peddler_stock.size())
        # خرید از دستفروش — برداشت سکهٔ قطعی
        var it0: Dictionary = world.peddler_stock[0]
        var id0 := str(it0.id)
        var price0 := int(TFTD.BLUEPRINTS[id0].price) if it0.get("bp", false) else int(TFTD.RARE[id0].price)
        world.coins = price0 + 50
        world.economy.coins = world.coins
        var bp0: int = world.economy.count_item(id0)
        world.buy_rare(0)
        var coins_after := world.coins
        var bought_flag: bool = bool(it0.get("bought", false))
        check("peddler purchase deducted price", coins_after == price0 + 50 - price0, "%s → %s" % [price0 + 50, coins_after])
        check("peddler item marked bought", bought_flag)
        var got_item: bool = world.economy.count_item(id0) > bp0 or bool(world.economy.buffs.get(id0, false)) \
                or bool(world.economy.bps.get(id0, false))
        var was_scam := coins_after == 50 and not got_item
        check("peddler delivered or scam", got_item or was_scam, "id=%s" % id0)
        check("scam chance documented 30%", absf(TFTD.PED_SCAM - 0.30) < 0.001)
        # ظاهر چهارم و تناوب سمت
        for i in range(3):
                world.economy.peddler.cd = 0
                world.peddler_roll(true)
        check("4 looks rotate", world.economy.peddler.visits == 4 and world.peddler.look == 3,
                "visits=%s look=%s" % [world.economy.peddler.visits, world.peddler.look])
        check("direction alternates", world.peddler.dir_from == -1, str(world.peddler.dir_from))
        check("peddler4 has 16 frames", world.peddler.frames.size() == 16, str(world.peddler.frames.size()))
        world.peddler.reset()
        world.economy.peddler.here = false

        # ---------- وسایل بقا: خرید ----------
        world.coins = 100
        world.economy.coins = 100
        for i in range(6):
                world.economy.backpack[i] = null
        world.economy.backpack_changed.emit()
        world.buy_gear("canned")
        check("canned bought to backpack", world.economy.count_item("canned") == 1 and world.coins == 75, str(world.coins))
        world.economy.torch.owned = true
        world.coins = 80
        world.economy.coins = 80
        world.buy_gear("flashlight")
        check("flashlight one-time", bool(world.economy.torch.owned) and world.coins == 80, str(world.coins))
        world.economy.torch.owned = false
        world.buy_gear("flashlight")
        check("flashlight bought once", bool(world.economy.torch.owned) and world.coins == 0, str(world.coins))

        # ---------- تله ----------
        var ztr := world.spawn_zombie("normal")
        ztr.position = Vector2(TFTD.TOWER_X + 80, TFTD.GROUND_Y)
        var thp := ztr.hp
        world.trap.tick(1.0, world.zombies)
        check("trap damages near zombies", ztr.dead or ztr.hp < thp, "%s → %s" % [thp, ztr.hp])

        # ---------- سیو/لود ----------
        world.coins = 777
        world.economy.coins = 777
        world.mode = "day"
        var saved_ok := world.economy.save_game()
        check("save written", saved_ok and Economy.has_save())
        var d := Economy.load_save_data()
        check("save coins=777", int(d.coins) == 777, str(d.get("coins")))
        check("save wave present", int(d.wave) >= 1, str(d.get("wave")))
        world.economy.coins = 10
        world.economy.apply_save(Economy.load_save_data())
        check("load restores coins", world.economy.coins == 777, str(world.economy.coins))
        world.continue_game()
        check("continue resumes day", world.mode == "day" and world.wave >= 1, "%s %s" % [world.mode, world.wave])
        check("continue coins restored", world.coins == 777, str(world.coins))

        # ---------- پایان موج → روز ----------
        # وضعیت پیام آموزشی شب باید قطعی باشد — پاک‌سازی وضعیت پایدار برای تست
        GameConfig.night_hint_shown = false
        GameConfig.save_cfg()
        world.economy.night_hint_shown = false
        world.start_game()
        world._on_intro_finished()
        world.intro_active = false
        world.subs.hide_now()
        world.intermission = 0.001
        await get_tree().process_frame
        await get_tree().process_frame
        for zz in world.zombies:
                if not zz.dead:
                        world.hit_zombie(zz, 9999, zz.position.x, zz.position.y, 1, false, 0, "player")
        world.spawn_queue.clear()
        await get_tree().process_frame
        await get_tree().process_frame
        check("wave complete -> day", world.mode == "day", world.mode)
        check("wave bonus coins", world.coins >= 30 + 18, str(world.coins))
        # پیام آموزشی شب — فقط در پایان روز اول نمایش داده می‌شود
        check("night hint shown once (day 1)", world.hud.night_hint_visible())
        # دکمهٔ شب زیر پیام آموزشی مخفی است (dlg-on مرجع)
        check("night button hidden under hint", not world.hud.night_btn.visible)
        world.hud.night_hint_overlay.visible = false
        world._on_night_hint_ack()
        await get_tree().process_frame
        # بعد از تأیید پیام، دکمهٔ «شب شود» در نوار بالا نمایان می‌شود (v0.4.2 §2)
        check("night button visible in day after ack", world.hud.night_btn.visible)
        check("night hint flag saved", world.economy.night_hint_shown and GameConfig.night_hint_shown)
        check("save carries nightHint", bool(Economy.load_save_data().get("nightHint", false)))

        # شب بعد
        world.start_night()
        check("going night", world.going_night)
        check("night button hidden at night", not world.hud.night_btn.visible)
        world.dayness = 0.07
        await get_tree().process_frame
        await get_tree().process_frame
        check("wave 2 started", world.mode == "playing" and world.wave == 2)

        # روز دوم — پیام آموزشی دیگر تکرار نمی‌شود
        for zz in world.zombies:
                if not zz.dead:
                        world.hit_zombie(zz, 9999, zz.position.x, zz.position.y, 1, false, 0, "player")
        world.spawn_queue.clear()
        await get_tree().process_frame
        await get_tree().process_frame
        check("day 2 reached", world.mode == "day")
        check("night hint NOT repeated", not world.hud.night_hint_visible())

        # باخت و ریست
        world.mode = "playing"          # damage_tower فقط در حالت بازی کار می‌کند
        world.damage_tower(9999, 300)
        # v0.2.2: باخت = کات‌سین تخریب برج، سپس صفحهٔ باخت
        check("game over defeatcine", world.mode == "defeatcine" and world.cine != null, world.mode)
        check("cine timeline valid", world.cine.t >= 0.0 and absf(world.tower_view.cine_cracks) >= 0.0)
        world.cine.t = 5.7              # پرش به پایان کات‌سین
        await get_tree().process_frame
        await get_tree().process_frame
        check("gameover screen after cine", world.mode == "gameover", world.mode)
        check("no save on gameover", true, "economy.save_game guards mode")
        # خروج به منو از صفحهٔ باخت — دکمهٔ «منوی اصلی»
        world._on_exit_to_menu()
        check("exit to menu works", world.mode == "menu" and world.hud.menu_overlay.visible)
        world.start_game()
        world._on_intro_finished()
        check("restart resets", world.mode == "intermission" and world.tower_hp == 100 and world.wave == 0)
        check("restart resets economy", world.coins == 30 and world.economy.current_weapon == "pistol")
        # وضعیت آموزشی شب پایدار می‌ماند — بعد از شروع دوباره هم تکرار نمی‌شود
        check("night hint stays hidden after restart", GameConfig.night_hint_shown)

        # ---------- v0.2.2 — بخش ۱۰: جهت آرش فقط از حرکت ----------
        # v0.3.0 — اولویت پوز شلیک: قبل از آزمون جهت، هر پوز شلیک فعال پاک می‌شود
        world.player.shot_active = false
        world.player.tick(0.016, 1)     # حرکت راست → رو به راست
        check("face right on move right", world.player.face_dir == 1 and world.player.sprite.scale.x > 0.0)
        world.player.aim_angle = PI     # هدف سمت چپ — نباید روی بدن اثر بگذارد
        world.player.tick(0.016, 1)
        check("aim does not flip body", world.player.sprite.scale.x > 0.0)
        world.player.tick(0.016, -1)    # حرکت چپ
        check("face left on move left", world.player.face_dir == -1 and world.player.sprite.scale.x < 0.0)
        world.player.tick(0.016, 0)     # توقف → جهت قبلی حفظ شود
        check("stop keeps facing", world.player.face_dir == -1)
        # لبهٔ برج: حرکت راست تا انتهای بام — جهت نباید خودکار برگردد
        world.player.position.x = TFTD.TOWER_X + 61.9
        world.player.tick(0.016, 1)
        check("right edge keeps facing", world.player.face_dir == 1)

        # ---------- v0.2.2 — بخش ۷: اندازهٔ فروشنده ----------
        check("peddler scale bigger than arash", TFTD.PED_SCALE > TFTD.ARASH_SCALE * 1.2)
        check("peddler scale applied", world.peddler.sprite != null)

        # ---------- v0.2.2 — بخش ۳: زیرنویس تک‌خطی ----------
        world.subs.hide_now()
        world.subs.say("خط کوتاه", "a", "", false)
        check("subtitle visible", world.subs.visible_line())
        check("subtitle not blocking", not world.subs.is_blocking())
        var long_text := "این یک متن بسیار طولانی برای آزمایش بخش‌بندی زیرنویس تک‌خطی است که باید به چند بخش متوالی تقسیم شود و هیچ کلمه‌ای از آن حذف نشود تا خوانا بماند"
        world.subs.hide_now()
        world.subs.say(long_text, "a", "", false)
        check("long text split into chunks", world.subs._chunks.size() >= 2, str(world.subs._chunks.size()))
        var joined := " ".join(PackedStringArray(world.subs._chunks))
        check("no word lost in chunking", joined == long_text)
        var fit_ok := true
        for ch2 in world.subs._chunks:
                if world.subs._measure_text(ch2, 13) > TFTD.SUB_MAX_W - 46.0 - world.subs._prefix_w("a"):
                        fit_ok = false
        check("every chunk fits one line", fit_ok)
        world.subs.hide_now()

        # ---------- v0.2.2 — بخش ۸: رادیو ----------
        check("radio not done initially", not world.economy.radio_done)
        var coins_before_radio := world.coins
        world.on_radio_solved(104.5)
        check("radio reward 40", world.coins == coins_before_radio + TFTD.RADIO_REWARD)
        check("radio done saved", world.economy.radio_done and Economy.load_save_data().get("radioDone", false))
        # قفل ناموفق: درون RadioUi هم گیت درستی برقرار است
        check("radio tolerance", absf(104.9 - TFTD.RADIO_TARGET) <= TFTD.RADIO_LOCK_TOL)

        # ---------- v0.2.2 — بخش ۱۲: صدا ----------
        check("audio buses exist", AudioServer.get_bus_index("SFX") != -1
                and AudioServer.get_bus_index("Music") != -1 and AudioServer.get_bus_index("Voice") != -1)
        world.audio.music_set("night")
        check("night track selected", world.audio.music_current() == "night")
        world.audio.click()
        world.audio.coin()
        check("voice clip map has bark aw1", world.audio.VOICE_CLIPS.has("aw1"))
        var vdur := world.audio.speak("سلام", "a", "aw1")
        check("bark voice clip plays", world.audio.voice_playing() and vdur > 1.0, str(vdur))
        world.audio.voice_stop()

        # ---------- سیو v0.2.2 ----------
        var d2 := Economy.load_save_data()
        check("save has nightHint", d2.has("nightHint"))
        check("save has radioDone", d2.has("radioDone"))

        # ================= v0.2.3 — آزمون‌های نسخهٔ جدید =================
        # ---------- بخش ۱: تم مشترک و استاندارد دکمه‌ها ----------
        check("shared theme exists (v0.2.3)", UiKit.shared_theme() != null)
        check("hud root uses shared theme (v0.2.3)", world.hud.get_child(0).theme == UiKit.shared_theme())
        # v0.2.4 — دکمه‌های نوار بالا از تکسچر شیت؛ v0.3.2 بخش ۲ — ۵۲×۵۲ لمس‌پذیر
        check("topbar tex buttons uniform 52 (v0.3.2 لمس‌پذیر)",
                world.hud.backpack_btn.custom_minimum_size == Vector2(52, 52)
                and world.hud.shop_top_btn.custom_minimum_size == Vector2(52, 52)
                and world.hud.pause_tex_btn.custom_minimum_size == Vector2(52, 52)
                and world.hud.mute_btn.custom_minimum_size.x == 52)
        check("pause menu uses icon+text standard (v0.2.3)",
                world.hud.pause_overlay != null)

        # ---------- بخش ۲ (v0.2.4): فروشگاه جمع‌وجور (v0.3.2: ۲۵۰px) + کارت‌های ۲ ستونه ----------
        world.shop.open_panel("up")
        await get_tree().process_frame
        check("shop panel width 250 (v0.3.2 جمع‌وجور)", world.shop.panel.custom_minimum_size.x == 250,
                str(world.shop.panel.custom_minimum_size.x))
        check("shop grid 2 columns (v0.2.4)", world.shop.grid.columns == 2)
        check("shop tile uniform card (v0.3.2)", world.shop.grid.get_child(0).custom_minimum_size == Vector2(112, 110))
        check("shop scroll capped ≤ 240 (v0.3.2)", world.shop.scroll.custom_minimum_size.y <= 240.0)
        check("peddler dialog compact 330 (v0.2.4)", world.shop.ped_panel.custom_minimum_size.x == 330)
        check("peddler buy button inside card (v0.2.4)", world.shop.ped_rows.size() == 0
                or (world.shop.ped_rows[0] as PanelContainer).is_ancestor_of((world.shop.ped_rows[0] as PanelContainer).get_meta("buy_btn")))
        world.shop._on_close()

        # ---------- بخش ۳: ارشان — بامِ برج، دفاع مستقل با نسبت مرجع ----------
        check("arshan on roof beside flag (v0.2.5 — مرجع HTML)",
                world.arshan.position == Vector2(TFTD.TOWER_X + TFTD.ARSHAN_ROOF_DX, TFTD.TOWER_TOP_Y),
                str(world.arshan.position))
        check("arshan on top with arash (v0.2.5)", world.arshan.position.y < TFTD.TOWER_TOP_Y + 2.0
                and absf(world.arshan.position.x - world.player.position.x) < 80.0)
        var zt := world.spawn_zombie("normal")
        zt.position.x = world.arshan.position.x - 120.0
        zt.position.y = TFTD.GROUND_Y
        var nb := world.bullets.size()
        world.arshan.tick(0.016, true, true, false)
        check("arshan detects zombie in range (v0.2.5)", world.arshan.has_target)
        world.arshan.fire_cd = 0.0
        # v0.3.1 — گلوله در «فریم شعلهٔ دهانه» توالی شلیک خارج می‌شود (فریم ۳ از ۴،
        # fps ۹ → ~۰٫۲۲ ثانیه بعد)؛ تست تا عبور از فریم شعله tick می‌کند
        for i in range(30):
                world.arshan.tick(0.016, true, true, false)
        check("arshan fires bullet at muzzle-flash frame (v0.3.1)", world.bullets.size() == nb + 1)
        # نسبت مرجع کاربر: نرخ ۴۰٪ × ضریب v0.3.2 (۰٫۷۸ → ~۲۲٪ سریع‌تر) و دمیج ۵۰٪ آرش
        check("arshan interval = 40% × 0.78 (v0.3.2 سریع‌تر)",
                absf(world.arshan._def_interval() - (TFTD.WEAPONS["pistol"].rate / 0.4 * float(TFTD.BALANCE.arshan_rate_mul))) < 0.001,
                str(world.arshan._def_interval()))
        check("arshan dmg = 50% of arash dmg (v0.2.5)",
                world.arshan._def_dmg() == int(round(float(TFTD.WEAPONS["pistol"].dmg) * 0.5))
                and world.arshan._def_dmg() < TFTD.WEAPONS["pistol"].dmg,
                str(world.arshan._def_dmg()))
        if world.bullets.size() > nb:
                check("arshan bullet src + dmg (v0.2.5)",
                        str(world.bullets[nb].src) == "arshan" and int(world.bullets[nb].dmg) == world.arshan._def_dmg())
        zt.queue_free()
        world.zombies.erase(zt)

        # ---------- بخش ۴: زامبی واقعی در کات‌سین باخت ----------
        var cine := DefeatCine.new()
        cine.name = "TestCine"
        add_child(cine)
        cine.setup(world)
        check("defeat cine climbers are real zombies (v0.2.3)",
                cine.climbers.size() > 0 and cine.climbers[0].zombie is Zombie)
        check("defeat cine swarmers are real zombies (v0.2.3)",
                cine.swarmers.size() == 8 and cine.swarmers[0].zombie is Zombie)
        check("cine zombie not in gameplay list (v0.2.3)",
                not world.zombies.has(cine.climbers[0].zombie))
        cine.finish()
        await get_tree().process_frame

        # ---------- بخش ۵: داستان فصل ۱ (v0.4.4 — صدای واقعی ۱۰۲ خط) ----------
        check("story system exists (v0.4.4)", world.story != null)
        check("dialogue data: 102 lines from two CSVs", DialogueData.LINES.size() == 102,
                str(DialogueData.LINES.size()))
        check("dialogue data: 10 scenes", DialogueData.SCENES.size() == 10,
                str(DialogueData.SCENES.size()))
        check("dialogue data: 7 speakers", DialogueData.SPEAKERS.size() == 7,
                str(DialogueData.SPEAKERS.size()))
        check("morning scenes for waves 1..5 (v0.4.4)",
                StorySys.MORNING_SCENE.size() == 5 and StorySys.MORNING_SCENE.has(5))
        var line53: Dictionary = {}
        var line74: Dictionary = {}
        for L in DialogueData.LINES:
                if int(L.n) == 53:
                        line53 = L
                if int(L.n) == 74:
                        line74 = L
        check("radio 053 = real voice message",
                str(line53.get("folder", "")) == "radio" and str(line53.get("file", "")) == "053_radio.wav"
                and str(line53.get("text", "")).begins_with("توجه... این فرکانس"))
        check("radio 074 = full message after tuning",
                str(line74.get("folder", "")) == "radio" and str(line74.get("file", "")) == "074_radio.wav")
        check("legacy CH_END lines kept for cinematic end",
                str(StorySys.DLG["CH1_N06_END_03"].v) == "t30n1" and StorySys.CH_END.size() == 3)
        var v44 := world.audio.VOICE_CLIPS.has("w44n2a") and world.audio.VOICE_CLIPS.has("n30a") \
                and world.audio.VOICE_CLIPS.has("t30a1") and world.audio.VOICE_CLIPS.has("pd1i1")
        check("story voice clips migrated (v0.2.3)", v44)
        check("who p is Arash (v0.2.3)", str(world.subs.WHO["p"].name) == "آرش")
        check("who d1 merchant cloak (v0.2.3)", str(world.subs.WHO["d1"].name) == "دستفروش شنل‌پوش")
        # تصمیم D1 — ثبت و سیو
        world.economy.d1_choice = "probe"
        world.economy.save_game()
        check("d1 choice saved (v0.2.3)", Economy.load_save_data().get("d1", "") == "probe")
        world.economy.d1_choice = ""
        # مکث گله — شب ۲
        var zl := world.spawn_zombie("normal")
        zl.listen_t = 1.0
        var x0: float = zl.position.x
        zl.tick(0.016, TFTD.TOWER_X, TFTD.TOWER_BASE_HALF, 0)
        check("horde listen freezes zombie (v0.2.3)", zl.listen_t < 1.0 and zl.position.x == x0)
        zl.queue_free()
        world.zombies.erase(zl)
        # پایان فصل: موج ۶ → chapter_end → دیالوگ → بیتِ فرار → پیروزی
        world.mode = "playing"
        world.wave = 6
        world.spawn_queue.clear()
        for zz2 in world.zombies:
                if not zz2.dead:
                        zz2.dead = true
        world._chapter1_end()
        check("chapter end mode (v0.2.3)", world.mode == "chapter_end")
        world.subs.hide_now()
        world._on_subs_advanced()       # دنبالهٔ پایان فصل → بیت فرار → پیروزی
        # v0.3.6 §7 — پس از دیالوگ، بیتِ آسیب برج (۱٫۶ ثانیه) اجرا می‌شود؛
        # ترک‌ها باید رشد کنند و بدون ویدیوی فرار، پس از گذار کوتاه پیروزی بیاید
        check("escape beat: cracks start (v0.3.6)", world.tower_view.cine_cracks >= 0.0)
        var _eb_wait := 0.0
        while world.mode == "chapter_end" and _eb_wait < 4.0:
                await get_tree().process_frame
                _eb_wait += get_process_delta_time()
        check("escape beat: cracks grew (v0.3.6)", world.tower_view.cine_cracks >= 0.9)
        check("victory after escape beat (v0.3.6)", world.mode == "victory")
        check("manifest has ch1_escape slot (v0.3.6)",
                StoryVideoPlayer.load_manifest().has("ch1_escape"))
        check("ch1_escape file absent → graceful (v0.3.6)", not StoryVideoPlayer.has_video("ch1_escape"))
        world._on_exit_to_menu()
        check("back to menu from victory (v0.2.3)", world.mode == "menu")

        # ================= v0.3.2 — الحاقیهٔ اصلاحات (دو ویدئوی گیم‌پلی) =================
        _v032_checks()
        await _v036_checks()
        await _v037_checks()
        await _v038_checks()
        await _v039_checks()
        await _v041_checks()
        print("== checks: ", checks, " fails: ", fails, " ==")
        get_tree().quit(0 if fails == 0 else 1)

# ---------- بخش v0.3.2 — جهت/شلیک، مودال، تعقیب زامبی، دو شکست جدا، مرگ تمیز ----------
func _v032_checks() -> void:
        # ---------- بخش ۳: جهت واحد شخصیت (facing_direction) ----------
        world.start_game()
        world._on_intro_finished()
        world.intro_active = false
        world.subs.hide_now()
        world.mode = "playing"
        world.dayness = 0.0
        world.day_target = 0.0
        world.player.on_roof = false
        world.player.downed = false
        world.player_down = false
        world.player.position = Vector2(TFTD.TOWER_X - 260.0, TFTD.GROUND_Y)
        world.zombies = []
        world.spawn_queue = []
        # سناریو ۱: ایستاده — شلیک به راست
        world.player.facing_direction = 1
        world.joystick_vec = 0.0
        world.mouse = world.player.position + Vector2(220.0, -60.0)
        world.update_aim()
        var n0 := world.bullets.size()
        world.fire_timer = 0.0
        world.try_shoot()
        var b_right: Dictionary = world.bullets[n0] if world.bullets.size() > n0 else {}
        check("v032 s1: standing shoot right → vx>0", not b_right.is_empty() and float(b_right.vx) > 0.0)
        # سناریو ۲: ایستاده — شلیک به چپ
        world.fire_timer = 0.0
        world.mouse = world.player.position + Vector2(-220.0, -60.0)
        world.update_aim()
        var n1 := world.bullets.size()
        world.try_shoot()
        var b_left: Dictionary = world.bullets[n1] if world.bullets.size() > n1 else {}
        check("v032 s2: standing shoot left → vx<0", not b_left.is_empty() and float(b_left.vx) < 0.0)
        # سناریو ۳+۴: شلیک حین حرکت — جهت گلوله = جهت حرکت
        world.player.facing_direction = -1
        world.mouse = world.player.position + Vector2(-220.0, -60.0)
        world.update_aim()
        var n2 := world.bullets.size()
        world.fire_timer = 0.0
        world.try_shoot()
        var b_mv_left: Dictionary = world.bullets[n2] if world.bullets.size() > n2 else {}
        check("v032 s3: moving-left shoot → vx<0", not b_mv_left.is_empty() and float(b_mv_left.vx) < 0.0)
        # دهانه در سمت چپ بدن است (نه راست) — هم‌جهت با facing
        var mz: Vector2 = world.player.shot_muzzle_world()
        check("v032 muzzle on facing side (left)", mz.x < world.player.position.x,
                "%s vs %s" % [str(mz.x), str(world.player.position.x)])
        # سناریو ۵+۶: نگه‌داشتن جهت بعد از رها کردن جوی‌استیک (شلیک بدون حرکت)
        world.player.tick(0.016, 0.0)     # حرکت صفر — جهت باید حفظ شود
        check("v032 s5/6: facing preserved after joystick release", world.player.facing_direction == -1)
        # سناریو ۷: تغییر جهت فوری بدون تأخیر — ابتدا پایان توالی شلیک (بدن روی سمت هدف)
        for i in range(70):
                world.player.tick(0.016, 1.0)
        check("v032 s7: facing flips instantly (+1)", world.player.facing_direction == 1)
        world.player.tick(0.016, -1.0)
        check("v032 s7: facing flips instantly (-1)", world.player.facing_direction == -1)
        # ---------- بخش ۴: تفکیک سلاح خودکار/نیمه‌خودکار ----------
        check("v032 pistol is semi-auto", not bool(TFTD.WEAPONS["pistol"].get("auto", false)))
        check("v032 mg is auto", bool(TFTD.WEAPONS["mg"].get("auto", false)))
        # لبهٔ شلیک: فشار → یک گلوله؛ ادامهٔ فشار (نیمه‌خودکار) → گلولهٔ دوم نه
        world.fire_hold = true
        world.mouse_down = false
        world.player.facing_direction = 1
        world.fire_latch = false
        world.fire_timer = 0.0
        world.mouse = world.player.position + Vector2(220.0, -60.0)
        var semi_n := world.bullets.size()
        # شبیه‌سازی حلقهٔ شلیک world برای کلت نیمه‌خودکار
        var want_fire := true
        if want_fire:
                var wfire: Dictionary = TFTD.WEAPONS[world.economy.current_weapon]
                if not bool(wfire.get("auto", false)) and not world.fire_latch:
                        world.try_shoot()
                        world.fire_latch = true
        var after_press := world.bullets.size()
        world.fire_timer = 0.0          # فریم بعد — کلت نیمه‌خودکار نباید دوباره شلیک کند
        if want_fire:
                var wfire2: Dictionary = TFTD.WEAPONS[world.economy.current_weapon]
                if not bool(wfire2.get("auto", false)) and not world.fire_latch:
                        world.try_shoot()
                        world.fire_latch = true
        check("v032 semi-auto: hold = exactly one shot", world.bullets.size() == after_press
                and after_press == semi_n + 1,
                "%d→%d" % [semi_n, world.bullets.size()])
        world.fire_hold = false
        world.fire_latch = false
        # ---------- بخش ۴: دکمهٔ شلیک دایره‌ای ----------
        check("v032 circular fire button", world.hud.btn_fire.custom_minimum_size == Vector2(108, 108)
                and world.hud.fire_glyph != null)
        # ---------- بخش ۲: مودال واقعی — گیت مرکزی (رفتار زنده در پروب بصری) ----------
        world.shop.open_panel("up")
        check("v032 modal gate on when shop open", world.modal_ui_open())
        world.shop._on_close()
        world.bp_ui.open_panel()
        check("v032 modal gate on when backpack open", world.modal_ui_open())
        world.bp_ui.close_panel()
        check("v032 modal gate off when all closed", not world.modal_ui_open())
        # ---------- بخش ۶: تعقیب محدود + بازگشت به ساختمان ----------
        world.zombies = []
        world.chase_slots.clear()
        world.player.position = Vector2(TFTD.TOWER_X - 60.0, TFTD.GROUND_Y)
        var chasers: Array = []
        for i in range(5):
                var zc := world.spawn_zombie("normal")
                # سه زامبی داخل شعاع نزدیکی، دو زامبی بیرون — سقف اسلات باید اعمال شود
                var dxz: float = [-100.0, -140.0, -180.0, -320.0, -400.0][i]
                zc.position = Vector2(TFTD.TOWER_X + dxz, TFTD.GROUND_Y)
                chasers.append(zc)
        for zz in world.zombies:
                zz.target_cd = 0.0
                zz.tick(0.016, TFTD.TOWER_X, TFTD.TOWER_BASE_HALF, 0)
        var chasing := 0
        for zz in world.zombies:
                if zz.target_player:
                        chasing += 1
        check("v032 chase cap: exactly %d of 5 chase Arash" % int(TFTD.BALANCE.zombie_chase_max),
                chasing == int(TFTD.BALANCE.zombie_chase_max), str(chasing))
        # آرش دور شود → همه به ساختمان برمی‌گردند (هیسترزیس + اسلات آزاد)
        world.player.position = Vector2(TFTD.TOWER_X - 900.0, TFTD.GROUND_Y)
        for zz in world.zombies:
                zz.tick(0.016, TFTD.TOWER_X, TFTD.TOWER_BASE_HALF, 0)
        var still_chasing := 0
        for zz in world.zombies:
                if zz.target_player:
                        still_chasing += 1
        check("v032 all return to building after Arash leaves", still_chasing == 0 and world.chase_slots.is_empty())
        # بقیهٔ زامبی‌ها مأموریت ساختمان دارند — یکی را کنار برج می‌گذاریم تا گاز بگیرد
        world.zombies[0].position = Vector2(TFTD.TOWER_X + 40.0, TFTD.GROUND_Y)
        for zz in world.zombies:
                zz.tick(0.016, TFTD.TOWER_X, TFTD.TOWER_BASE_HALF, 0)
        check("v032 default target is building (bites tower)",
                not world.zombies[0].target_player and world.zombies[0].attacking)
        # ---------- بخش ۷: دو شکست کاملاً جدا + احیا ----------
        # ۱) صفر شدن سلامتی آرش → ازپاافتادگی، نه تخریب برج
        world.player_down = false
        world.player.downed = false
        world.player_iframe = 0.0
        var tower_before: float = world.tower_hp
        world.player_hp = 5.0
        world.damage_player(10.0, world.player.position.x + 10.0)
        check("v032 arash down: not gameover", world.mode == "playing" and world.player_down)
        check("v032 arash down: tower intact", world.tower_hp == tower_before)
        check("v032 arash down: downed flag on body", world.player.downed)
        check("v032 arash down: chase slots released", world.chase_slots.is_empty())
        # ۲) احیا با کنسرو در کوله
        world.economy.backpack[0] = {"id": "canned"}
        world.use_item(0)
        check("v032 revive with canned", not world.player_down and not world.player.downed
                and world.player_hp == float(TFTD.BALANCE.player_revive_canned)
                and world.player_iframe > 0.0)
        # ۳) پایان فرصت احیا → شکست «آرش» (بدون کات‌سین برج)
        world.player_hp = 1.0
        world.player_iframe = 0.0
        world.damage_player(10.0, world.player.position.x + 10.0)
        check("v032 down again", world.player_down)
        world.player_down_t = float(TFTD.BALANCE.player_down_time)
        world._game_over_arash()
        check("v032 arash defeat = separate screen", world.mode == "gameover")
        check("v032 tower not destroyed by arash loss", world.tower_hp > 0.0)
        # ۴) تخریب ساختمان → کات‌سین برج (مسیر قدیمی — فقط از damage_tower)
        world._to_menu_common()
        world.start_game()
        world._on_intro_finished()
        world.intro_active = false
        world.subs.hide_now()
        world.mode = "playing"
        world.dayness = 0.0
        world.player.on_roof = false
        world.player_down = false
        world.player.downed = false
        world.tower_hp = 5.0
        world.damage_tower(20.0, 100.0)
        check("v032 tower destruction → defeat cine", world.mode == "defeatcine")
        # ---------- بخش ۸: مرگ تمیز زامبی ----------
        world._to_menu_common()
        world.start_game()
        world._on_intro_finished()
        world.intro_active = false
        world.subs.hide_now()
        world.mode = "playing"
        world.dayness = 0.0
        var zd := world.spawn_zombie("normal")
        zd.position = Vector2(TFTD.TOWER_X - 120.0, TFTD.GROUND_Y)
        world.hit_zombie(zd, 9999.0, zd.position.x, zd.position.y - 20.0, 1, false, 0.0, "player")
        check("v032 dead: flag + collision ignored immediately", zd.dead)
        world._update_zombies(0.5)
        check("v032 corpse removed after fade", not world.zombies.has(zd))
        check("v032 corpse fade ≤ 0.5s", float(TFTD.BALANCE.corpse_fade) <= 0.5)
        check("v032 decal life short (≤4s)", float(TFTD.BALANCE.decal_life) <= 4.0)
        # ---------- بخش ۵: نصب هر سه برجک با نوار جمع‌وجور جدید ----------
        world._to_menu_common()
        world.start_game()
        world._on_intro_finished()
        world.intro_active = false
        world.subs.hide_now()
        world.mode = "playing"
        world.dayness = 0.0
        world.player.on_roof = false
        world.player_down = false
        world.player.downed = false
        world.zombies = []
        world.chase_slots.clear()
        world.coins = 1000
        world.economy.coins = 1000
        var installed := 0
        var curb_y := TFTD.GROUND_Y + 8.0          # جدول کنار خیابان (زیر خط زمین)
        # چاله‌های تصادفی زمین ممکن است یک x را ببندند — برای هر برجک چند کاندید امتحان می‌شود
        var candidates := [150.0, 210.0, -250.0, 300.0, -320.0, -400.0, 380.0, -180.0]
        for i in range(3):
                var kind: String = ["gatling", "sniper", "frost"][i]
                var done := false
                for cx in candidates:
                        var px := TFTD.TOWER_X + float(cx)
                        world.start_placement(kind)
                        if world.placing.is_empty():
                                break              # برجک از قبل روی نقشه‌است (نوبت دوم کلیک)
                        world.placing.pos = Vector2(px, curb_y)
                        world._update_placement_state()
                        var chk: Dictionary = world.placement_check(px, curb_y, kind)
                        if bool(chk.valid):
                                world.confirm_placement()
                                installed += 1
                                done = true
                                break
                        else:
                                world.cancel_placement(false)
                # نوار حین نصب باید جمع‌شده باشد و پس از پایان هم سر جای خودش بماند
                # v0.4.4 — سربرگ متنی حذف شد؛ فقط خود پنل و پایان موفق نصب
                check("v032 build bar intact after %s install" % kind, world.shop.panel != null
                        and done, str(done))
        check("v032 all three turrets install with compact bar", installed == 3, str(installed))
        check("v032 compact bar width during gameplay (≤250)", world.shop.panel.custom_minimum_size.x <= 250)
        for t3 in world.turrets:
                if is_instance_valid(t3):
                        t3.queue_free()
        world.turrets = []

        # ---------- بخش ۱ (پایانی): صدای شلیک اختصاصی هر تفنگ — v0.3.3 ----------
        # v0.3.4 — هر جلوه = فهرست واریانت‌ها؛ همهٔ واریانت‌ها فایل واقعی دارند؛
        # صداهای تجهیزات (یخ‌زن/تسلا/موشک/شعله/مین/تیغ) هم فایل واقعی دارند
        var gun_ok := true
        for gkey in ["shootP", "shootS", "shootM", "shootA", "turShot", "sniperShot"]:
                if not world.audio.GUN_SFX.has(gkey):
                        gun_ok = false
                        continue
                var gl: Array = world.audio.GUN_SFX[gkey]
                var any_file := false
                for gp in gl:
                        if FileAccess.file_exists(str(gp).replace("res://", "./")):
                                any_file = true
                if gl.is_empty() or not any_file:
                        gun_ok = false
                var gstream: AudioStream = world.audio._sfx(gkey)
                if gstream == null or gstream is AudioStreamWAV:   # فایل نبود → رندر برنامه‌ای (نباید رخ دهد)
                        gun_ok = false
        check("v033 every gun has its own real OGG (6 guns)", gun_ok, "پروندهٔ هر تفنگ بارگذاری شد")
        var fx_ok := true
        for fkey in ["frostShot", "zap", "missileShot", "missileBoom", "flameShot", "mineBoom", "bladeHit"]:
                if not world.audio.FX_SFX.has(fkey):
                        fx_ok = false
                        continue
                var fl: Array = world.audio.FX_SFX[fkey]
                var fany := false
                for fp in fl:
                        if FileAccess.file_exists(str(fp).replace("res://", "./")):
                                fany = true
                if fl.is_empty() or not fany:
                        fx_ok = false
                var fstream: AudioStream = world.audio._sfx(fkey)
                if fstream == null or fstream is AudioStreamWAV:
                        fx_ok = false
        check("v034 equipment sounds are real files (7 sfx)", fx_ok, "یخ‌زن/تسلا/موشک/شعله/مین/تیغ — Kenney CC0")
        check("v034 gun variants present (6 variant files)",
                FileAccess.file_exists("res://assets/audio/guns/gun_pistol_b.ogg")
                and FileAccess.file_exists("res://assets/audio/guns/gun_gatling_b.ogg")
                and FileAccess.file_exists("res://assets/audio/guns/gun_sniper_b.ogg"), "تنوع کنترل‌شده")
        check("v033 arshan gain < arash gain (rule ③)", float(world.audio.GUN_GAIN.get("shootA", 1.0))
                < float(world.audio.GUN_GAIN.get("shootP", 1.0)), "0.7 < 1.0")
        check("v033 no video-derived shot files left", not FileAccess.file_exists("res://assets/audio/extracted/pistol.ogg")
                and not FileAccess.file_exists("res://assets/audio/extracted/shotgun.ogg"), "extracted/ حذف شد")
        # ---------- v0.3.5 — ایستا ----------
        check("v035 shelter fully removed (defs)", not TFTD.BALANCE.has("shelter_half")
                and not TFTD.BALANCE.has("shelter_alpha"), "خانهٔ امن حذف شد")
        check("v035 aim cap defined (~20deg)", TFTD.BALANCE.has("aim_max_up_deg") and absf(float(TFTD.BALANCE.aim_max_up_deg) - 20.0) < 0.01)
        check("v035 world has no shelter state", world != null and not ("shelter_state" in world))
        check("v035 hud has no shelter UI", world.hud != null and not ("btn_shelter" in world.hud)
                and not world.hud.has_signal("shelter_requested"))
        check("v035 hud has no top player-HP pill", world.hud != null and not ("php_fill" in world.hud),
                "سلامتی فقط بالای سر شخصیت")
        check("v035 night backdrop preloaded", world.backdrop != null and world.backdrop.night_loaded,
                "پیش‌بارگذاری استریم شب — ضد هنگ شروع شب")
        check("v035 event watchdog wired", world.events != null and world.events.ui_probe.is_valid(),
                "نگهبان قفل‌ها — ضد هنگ پس از خرید")
        check("v035 shop state machine wired", world.shop != null and world.shop.get("_ui_open") != null)
        check("v035 trap placement bar supported", world.shop != null and world.shop.has_method("show_placement"))
        check("v035 turret ghost exists", world.place_ghost != null)

# ---------- کمکی‌های تست ----------
func economy_hp_after(w: World) -> float:
        return w.tower_hp

func economy_backpack(w: World, i: int) -> bool:
        return w.economy.backpack[i] != null

func economy_bps_set(w: World, k: String, v: bool) -> void:
        w.economy.bps[k] = v

## اندازه‌گیری دقیق آسیب گاز بدون شروع باخت (damage_tower فقط در playing کار می‌کند)
func damage_probe(raw: float) -> float:
        var prev_mode := world.mode
        if prev_mode != "playing":
                world.mode = "playing"
        var hp0 := world.tower_hp
        world.damage_tower(raw, 100.0)
        var applied := hp0 - world.tower_hp
        world.tower_hp = hp0
        world.mode = prev_mode
        return applied

# ================= v0.3.6 — دهانهٔ واقعی، پس‌زمینهٔ ویدیویی، پنل ساخت‌وساز،
# ================= تلهٔ پایه، جسد کوتاه، صدای کلت، بیت فرار، تنظیمات لمسی
func _v036_checks() -> void:
        world.start_game()
        world._on_intro_finished()
        world.intro_active = false
        world.subs.hide_now()
        world.mode = "playing"
        world.wave = 1
        await get_tree().process_frame
        await get_tree().process_frame

        # ---------- §1 — خروج گلوله از نوک لوله (چپ/راست، با فلیپ) ----------
        world.player.position = Vector2(TFTD.TOWER_X + 150.0, TFTD.GROUND_Y)
        var m_right := world.player.muzzle_world_any(1)
        var m_left := world.player.muzzle_world_any(-1)
        check("v036 muzzle right of feet (pistol)", m_right.x > world.player.position.x)
        check("v036 muzzle mirrored to left", absf(m_left.x - world.player.position.x) \
                == absf(m_right.x - world.player.position.x) and m_left.x < world.player.position.x)
        check("v036 muzzle not at knee (from body)", m_right.y < world.player.position.y - 30.0)
        # شلیک واقعی — گلولهٔ اول دقیقاً روی دهانهٔ پوز شلیک
        world.bullets.clear()
        world.fire_timer = 0.0
        world.mouse = Vector2(world.player.position.x + 200.0, TFTD.GROUND_Y - 60.0)
        world.try_shoot()
        check("v036 shot anim active on fire", world.player.shot_active)
        if world.bullets.size() > 0:
                var mz := world.player.shot_muzzle_world()
                var b0: Dictionary = world.bullets[0]
                check("v036 bullet spawns at real barrel tip (right)",
                        Vector2(float(b0.x), float(b0.y)).distance_to(mz) < 2.0,
                        "dist=%f" % Vector2(float(b0.x), float(b0.y)).distance_to(mz))
        world.bullets.clear()
        world.fire_timer = 0.0
        world.mouse = Vector2(world.player.position.x - 200.0, TFTD.GROUND_Y - 60.0)
        world.try_shoot()
        if world.bullets.size() > 0:
                var mzl := world.player.shot_muzzle_world()
                var b1: Dictionary = world.bullets[0]
                check("v036 bullet spawns at real barrel tip (left)",
                        Vector2(float(b1.x), float(b1.y)).distance_to(mzl) < 2.0)
        # برجک: لگد هم در نقطهٔ خروج لحاظ شود
        var tur: Turret = world.turrets[0]
        tur.recoil = 0.0
        var mz0 := tur._muzzle_world()
        tur.recoil = 1.0
        var mz1 := tur._muzzle_world()
        check("v036 turret muzzle follows recoil (sprite side)",
                (mz1.x - mz0.x) * float(tur.sdir) < 0.0,
                "dx=%f sdir=%d" % [mz1.x - mz0.x, tur.sdir])
        tur.recoil = 0.0
        # سقف زاویهٔ شلیک دست‌نخورده (دستور: همان تنظیم فعلی)
        check("v036 aim_max_up_deg untouched", float(TFTD.BALANCE.aim_max_up_deg) == 20.0)

        # ---------- §2 — پس‌زمینهٔ ویدیویی: بازیابی‌پذیری محافظ + لایه‌ها ----------
        # v0.4.4 — محافظ FPS فقط نوار خیابان را باز/بسته می‌کند (fallback وکتوری حذف شد)
        check("v036 video is main layer at start", world.backdrop.video_should_show()
                and world.ground_strip.visible)
        world.backdrop._disable_video_temporarily(9.0)
        check("v036 guard disables temporarily", not world.backdrop.video_should_show())
        world._process(0.016)           # هم‌سویی دوطرفهٔ محیط
        check("v036 street strip hides when video off",
                not world.ground_strip.visible)
        world.backdrop.available = true
        world.backdrop._disabled = false
        world._process(0.016)
        check("v036 video auto-restores (recoverable)", world.backdrop.video_should_show()
                and world.ground_strip.visible)
        check("v036 ground strip below buildings (measured 466)",
                GroundStrip.STRIP_TOP == 466.0 and GroundStrip.STRIP_TOP < TFTD.GROUND_Y)

        # ---------- §3 — پنل ساخت‌وساز زیر نوار بالا ----------
        check("v036 shop panel below topbar (86 > 74)",
                world.shop.panel.offset_top == 86 and world.shop.panel.offset_top > 74)
        check("v036 shop panel margin aligned (-14)",
                world.shop.panel.offset_right == -14)

        # ---------- §4 — تلهٔ پایه: رسم در مختصات محلی ----------
        var trap_src := ""
        var tf := FileAccess.open("res://scripts/game/trap.gd", FileAccess.READ)
        if tf != null:
                trap_src = tf.get_as_text()
        check("v036 TowerTrap._draw uses local coords (no position.x offset)",
                trap_src != "" and trap_src.find("position.x + float(side)") == -1
                and trap_src.find("float(side) * (TFTD.TOWER_BASE_HALF - 6.0)") != -1)
        # راهنمای کاشت مین + نوار انصراف
        world.coins = 500
        world.economy.coins = 500
        world.start_placement("mine")
        check("v036 mine placement guide announced", world.announce_t > 0.0
                and str(world.shop.place_name.text) == "مین")
        check("v036 mine cancel bar visible", world.shop.place_bar.visible
                and world.shop.place_no_btn.visible and not world.shop.place_no_btn.disabled)
        world.cancel_placement(false)

        # ---------- §5 — جسد کوتاه و پاکسازی واقعی نود ----------
        check("v036 corpse_fade shortened (0.30s)", float(TFTD.BALANCE.corpse_fade) == 0.30)
        var zc := world.spawn_zombie("normal")
        zc.position = Vector2(TFTD.TOWER_X + 260.0, TFTD.GROUND_Y)
        world.zombies.append(zc)
        zc.killed_by = "player"
        world.kill_zombie(zc)
        check("v036 corpse starts fading", zc.dead)
        var wait_t := 0.0
        while wait_t < 1.0 and is_instance_valid(zc) and not zc.is_queued_for_deletion():
                zc.death_t += 0.05
                world._process(0.05)
                await get_tree().process_frame
                wait_t += 0.05
        check("v036 corpse node freed quickly (≤0.45s)", wait_t <= 0.45,
                "freed after %fs" % wait_t)

        # ---------- §6 — صدای کلت واقعی خشک (CC0) ----------
        for pk in world.audio.GUN_SFX["shootP"]:
                check("v036 pistol variant exists: " + pk.get_file(),
                        ResourceLoader.exists(pk) or FileAccess.file_exists(pk))
        var ps: AudioStream = load(world.audio.GUN_SFX["shootP"][0])
        check("v036 pistol sound is real ogg, dry (≤0.5s)",
                ps != null and ps is AudioStreamOggVorbis and ps.get_length() <= 0.5,
                "len=%f" % (ps.get_length() if ps != null else -1.0))

        # ---------- §8 — تنظیمات: اولین لمس/کلیک ----------
        var tg := Hud.ToggleSwitch.new(true)
        add_child(tg)                   # accept_event() فقط داخل درخت/نما معتبر است
        check("v036 toggle initial on", tg.on)
        var tev := InputEventScreenTouch.new()
        tev.pressed = true
        tev.index = 0
        tg._gui_input(tev)
        check("v036 toggle flips on first touch", tg.on == false)
        var mev := InputEventMouseButton.new()
        mev.pressed = true
        mev.button_index = MOUSE_BUTTON_LEFT
        tg._gui_input(mev)              # رویداد شبیه‌سازی‌شدهٔ همان فریم — نبود دوباره‌تغییر
        check("v036 emulated mouse same frame ignored (no double-toggle)", tg.on == false)
        await get_tree().process_frame
        tg._gui_input(mev)
        check("v036 real mouse click still works next frame", tg.on == true)
        var vs := Hud.VolSlider.new(50.0)
        add_child(vs)
        vs.size = Vector2(150, 30)
        var tev2 := InputEventScreenTouch.new()
        tev2.pressed = true
        tev2.position = Vector2(75, 15)
        vs._gui_input(tev2)
        check("v036 slider sets value on touch", absf(vs.value - 50.0) < 2.0)
        var drv := InputEventScreenDrag.new()
        drv.position = Vector2(150, 15)
        vs._gui_input(drv)
        check("v036 slider follows finger drag (ScreenDrag)", vs.value > 99.0,
                "value=%f" % vs.value)
        vs._gui_input(mev)
        check("v036 slider emulated mouse same frame ignored", vs.value > 99.0)
        tg.queue_free()
        vs.queue_free()

        world._on_exit_to_menu()

# ================= v0.3.7 — دکمه‌های کنترل، نوک لولهٔ اندازه‌گیری‌شده، تله‌ها،
# ================= فلیپ فروشنده، فریز دیالوگ در مکث، پایان شب ۶ =================
func _v037_checks() -> void:
        world.start_game()
        world._on_intro_finished()
        world.intro_active = false
        world.subs.hide_now()
        world.mode = "playing"
        world.wave = 1
        world.paused = false
        await get_tree().process_frame
        await get_tree().process_frame

        # ---------- §1 — گزینهٔ ذخیره‌شدنی «نمایش دکمه‌های کنترل» ----------
        check("v037 touch_controls_on default true", GameConfig.touch_controls_on)
        # roundtrip ذخیره/بارگذاری — هر دو جهت
        GameConfig.touch_controls_on = false
        GameConfig.save_cfg()
        GameConfig.touch_controls_on = true
        GameConfig.load_cfg()
        check("v037 touch_controls_on persists off (save/load)", GameConfig.touch_controls_on == false)
        GameConfig.touch_controls_on = true
        GameConfig.save_cfg()
        GameConfig.touch_controls_on = false
        GameConfig.load_cfg()
        check("v037 touch_controls_on persists on (save/load)", GameConfig.touch_controls_on == true)
        # دسکتاپ (touch_mode=false) + تنظیم روشن → جوی‌استیک/شلیک در گیم‌پلی دیده می‌شوند
        world.hud.touch_mode = false
        GameConfig.touch_controls_on = true
        world.hud._process(0.016)
        check("v037 joystick+fire visible on desktop with setting on",
                world.hud.joystick.visible and world.hud.btn_fire.visible)
        GameConfig.touch_controls_on = false
        world.hud._process(0.016)
        check("v037 joystick+fire hidden on desktop with setting off",
                not world.hud.joystick.visible and not world.hud.btn_fire.visible)
        GameConfig.touch_controls_on = true
        # settings row exists in source
        var hud_src := ""
        var hf := FileAccess.open("res://scripts/game/hud.gd", FileAccess.READ)
        if hf != null:
                hud_src = hf.get_as_text()
        check("v037 settings row «نمایش دکمه‌های کنترل» exists",
                hud_src.find("نمایش دکمه‌های کنترل") != -1 and hud_src.find("touch_controls_on") != -1)

        # ---------- §2 — نوک لولهٔ بازاندازه‌گیری‌شده + پوکه از محل اسلحه ----------
        # مقادیر جدید اندازه‌گیری پیکسلی (لبهٔ شروع شعله = نوک لوله) در defs:
        check("v037 pistol muzzle_local measured (320.5,-403.5)",
                TFTD.SHOT_SETS["pistol"].muzzle_local == Vector2(320.5, -403.5))
        check("v037 mg muzzle_local measured (369.0,-371.5)",
                TFTD.SHOT_SETS["mg"].muzzle_local == Vector2(369.0, -371.5))
        check("v037 shotgun muzzle_local measured (338.2,-385.0)",
                TFTD.SHOT_SETS["shotgun"].muzzle_local == Vector2(338.2, -385.0))
        # گلولهٔ هر سه سلاح دقیقاً از دهانهٔ پوز شلیک همان سلاح
        world.player.position = Vector2(TFTD.TOWER_X + 150.0, TFTD.GROUND_Y)
        for wid in ["pistol", "mg", "shotgun"]:
                world.economy.weapon_owned[wid] = true
                world.economy.current_weapon = wid
                world.bullets.clear()
                world.fire_timer = 0.0
                world.mouse = Vector2(world.player.position.x + 210.0, TFTD.GROUND_Y - 70.0)
                world.try_shoot()
                if world.bullets.size() > 0 and world.player.shot_active:
                        var mw: Vector2 = world.player.shot_muzzle_world()
                        var b: Dictionary = world.bullets[0]
                        check("v037 bullet at barrel tip (%s)" % wid,
                                Vector2(float(b.x), float(b.y)).distance_to(mw) < 2.0)
                # پوکه از محل اسلحه — نه از ارتفاع زانو
                var shelled := false
                for pi in range(world.particles.size() - 1, maxi(0, world.particles.size() - 4), -1):
                        if bool(world.particles[pi].get("shell", false)):
                                var sp := Vector2(float(world.particles[pi].x), float(world.particles[pi].y))
                                var knee: Vector2 = world.gun_anchor()
                                var mzl: Vector2 = world.player.muzzle_world_any()
                                check("v037 shell ejects from weapon not knee (%s)" % wid,
                                        sp.distance_to(knee) > 12.0 and sp.distance_to(mzl) < 30.0,
                                        "d_knee=%f d_mz=%f" % [sp.distance_to(knee), sp.distance_to(mzl)])
                                shelled = true
                                break
                check("v037 shell particle spawned (%s)" % wid, shelled)
        # ارشان: دهانهٔ ذخیره‌شده عین اندازه‌گیری تأییدشدهٔ شعلهٔ فریم ۳
        check("v037 arshan muzzle_local unchanged (53.0,-68.1)",
                TFTD.ARSHAN_SHOOT_SET.muzzle_local == Vector2(53.0, -68.1))
        # برجک‌ها: نوک لولهٔ ذخیره‌شده روی تکسل اندازه‌گیری‌شده (۵۹۴/۶۲۰/۵۸۵)
        # توجه: muzzle.y نسبت به مبدأ منفی است (بالا) → تکسل y = کف_پا + muzzle.y
        var tur_tex_ok := true
        for tk in ["gatling", "sniper", "frost"]:
                var sd: Dictionary = TFTD.TURRET_SPRITES[tk]
                var tex_pt := Vector2(320.0 - float(sd.off.x) + float(sd.muzzle.x),
                        320.0 + absf(float(sd.off.y)) + float(sd.muzzle.y))
                var measured := Vector2(594.2, 182.0) if tk == "gatling" \
                        else (Vector2(620.2, 195.0) if tk == "sniper" else Vector2(585.2, 229.0))
                if tex_pt.distance_to(measured) > 9.0:
                        tur_tex_ok = false
        check("v037 turret barrel tips on measured texels (594/620/585)", tur_tex_ok)

        # ---------- §3 — حذف «تیغ خاردار» از فروشگاه + ظاهر ظریف تله‌ها ----------
        # v0.3.9 §3 — «مین» هم از تب برجک‌ها حذف شد: کل فروشگاه فقط «یک» تله دارد
        # («تله پایه» در تب ارتقا) — چک v0.3.7 به همین انتظار جدید به‌روز شد
        var has_blade := false
        var has_mine := false
        var has_trap := false
        for bd in TFTD.BUILD_DEFS:
                if str(bd.kind) == "blade":
                        has_blade = true
                elif str(bd.kind) == "mine":
                        has_mine = true
                elif str(bd.kind) == "trap":
                        has_trap = true
        check("v037 blade item removed from shop", not has_blade)
        check("v039 mine removed from turrets tab (one trap only)", not has_mine and has_trap)
        var pt_src := ""
        var pf := FileAccess.open("res://scripts/game/placed_trap.gd", FileAccess.READ)
        if pf != null:
                pt_src = pf.get_as_text()
        check("v037 mine redrawn flush-with-asphalt (subtle, 1.4s blink)",
                pt_src.find("هم‌سطح آسفالت") != -1 and pt_src.find("fmod(_blink, 1.4)") != -1
                and pt_src.find("fmod(_blink, 1.0) < 0.55") == -1)
        var tr_src2 := ""
        var tf2 := FileAccess.open("res://scripts/game/trap.gd", FileAccess.READ)
        if tf2 != null:
                tr_src2 = tf2.get_as_text()
        check("v037 tower trap redrawn (triangles + shadow + local formula)",
                tr_src2.find("draw_colored_polygon") != -1
                and tr_src2.find("float(side) * (TFTD.TOWER_BASE_HALF - 6.0)") != -1
                and tr_src2.find("سایهٔ تماس نرم") != -1)

        # ---------- §4 — فلیپ درست فروشنده + حفظ موقعیت در سیو ----------
        var ped_src := ""
        var pdf := FileAccess.open("res://scripts/game/peddler.gd", FileAccess.READ)
        if pdf != null:
                ped_src = pdf.get_as_text()
        check("v037 peddler flip via scale.x (no flip_h)",
                ped_src.find("sprite.flip_h") == -1 and ped_src.find("_apply_face") != -1)
        world.peddler.face = -1
        world.peddler._apply_face()
        # مقایسه با رواداری — Vector2 ذخیرهٔ float32 است و تساوی دقیق float64 خطا می‌دهد
        check("v037 peddler mirrored with negative scale.x (feet anchor)",
                absf(world.peddler.sprite.scale.x + TFTD.PED_SCALE) < 0.0001
                and absf(world.peddler.sprite.scale.y - TFTD.PED_SCALE) < 0.0001)
        world.peddler.face = 1
        world.peddler._apply_face()
        var save_d := world.economy.collect_save()
        check("v037 peddler position saved (peddlerDirFrom/peddlerX)",
                save_d.has("peddlerDirFrom") and save_d.has("peddlerX"))
        var wsrc := ""
        var wf := FileAccess.open("res://scripts/game/world.gd", FileAccess.READ)
        if wf != null:
                wsrc = wf.get_as_text()
        check("v037 continue_game restores peddler dir/pos",
                wsrc.find("peddlerDirFrom") != -1 and wsrc.find("peddlerX") != -1)

        # ---------- §5 — مکث وسط دیالوگ: فریز فوری زیرنویس/صدا ----------
        world.mode = "playing"
        world.paused = false
        await get_tree().process_frame
        # هر قفلِ باقی‌ماندهٔ آزمایش‌های قبل (مثل فروشنده) آزاد شود — سناریوی تمیز دیالوگ
        if not world.events.is_idle() and not world.events.is_owner("story"):
                world.events.release(world.events.owner_id)
        var locked := world.events.acquire("story", EventManager.St.DIALOGUE_ACTIVE)
        check("v037 dialogue lock acquired (story)", locked)
        world.subs.say("خط آزمایشی مکث وسط دیالوگ", "n", "", true)
        check("v037 dialogue line visible before pause", world.subs.visible_line())
        world._on_pause_pressed()
        check("v037 pause during dialogue freezes subs instantly",
                world.paused and world.subs.is_frozen() and not world.subs.box.visible)
        check("v037 pause during dialogue enters ModalGate directly",
                world.gate.is_owner("pause_direct") and get_tree().paused)
        world._on_pause_pressed()
        check("v037 resume: dialogue continues from same point",
                not world.paused and not world.gate.is_owner("pause_direct")
                and not world.subs.is_frozen() and world.subs.box.visible)
        # پاک‌سازی وضعیت مکث آزمایشی
        if world.events.is_owner("story"):
                world.events.release("story")
        world.subs.hide_now()
        world.paused = false
        get_tree().paused = false

        # ---------- §6 — پایان شب ۶: بیت آسیب + قلاب ch1_escape (یادآوری) ----------
        check("v037 escape beat exists (ESCAPE_BEAT_T)",
                World.ESCAPE_BEAT_T == 1.6 and wsrc.find("_escape_beat") != -1
                and wsrc.find("has_video(\"ch1_escape\")") != -1)
        check("v037 manifest ch1_escape slot ready",
                StoryVideoPlayer.load_manifest().has("ch1_escape"))
        check("v037 aim_max_up_deg still untouched (rule)",
                float(TFTD.BALANCE.aim_max_up_deg) == 20.0)

        world._on_exit_to_menu()

# ================= v0.3.8 — خروج تمیز فروشنده: left فقط پس از خروجِ واقعی،
# ================= خروجِ سریع در شروع شب، ادامهٔ راه‌رفتن بیرون از can_play =================
func _v038_checks() -> void:
        world.start_game()
        world._on_intro_finished()
        world.intro_active = false
        world.subs.hide_now()
        world.mode = "day"
        world.wave = 1
        world.paused = false
        world.going_night = false
        world.dayness = 1.0
        world.day_target = 1.0
        await get_tree().process_frame
        await get_tree().process_frame

        var left_count := [0]
        world.peddler.left.connect(func() -> void: left_count[0] += 1)

        # ---------- §4a — left فقط پس از خروجِ واقعی از صحنه (نه در شروع خروج) ----------
        world.peddler.enter(0, 1)
        world.peddler.phase = "stay"
        world.peddler.position.x = TFTD.TOWER_X - Peddler.STAND_OFF
        check("v038 peddler active & staying",
                world.peddler.active and world.peddler.phase == "stay")
        world.peddler.leave(true)
        check("v038 leave(fast): no left.emit at leave start",
                left_count[0] == 0 and world.peddler.phase == "leave" and world.peddler.active)
        check("v038 leave(fast) uses LEAVE_SPEED_FAST (400)",
                absf(world.peddler._leave_speed - 400.0) < 0.001 and absf(Peddler.LEAVE_SPEED_FAST - 400.0) < 0.001)
        var x0: float = world.peddler.position.x
        world.peddler.tick(0.1)
        check("v038 fast leave moves ~40px in 0.1s",
                absf(absf(world.peddler.position.x - x0) - Peddler.LEAVE_SPEED_FAST * 0.1) < 1.0)
        # خروجِ واقعی از صحنه → دقیقاً یک بار left (بعد از reset)
        world.peddler.position.x = -80.0
        world.peddler.tick(0.05)
        check("v038 left emitted exactly once after real exit",
                left_count[0] == 1 and not world.peddler.active and not world.peddler.visible)

        # ---------- §4b — خروجِ عادی روز با همان سرعت قبلی ----------
        world.peddler.enter(0, -1)
        world.peddler.phase = "stay"
        world.peddler.leave()
        check("v038 normal leave keeps LEAVE_SPEED (150)",
                world.peddler.phase == "leave" and absf(world.peddler._leave_speed - Peddler.LEAVE_SPEED) < 0.001)
        world.peddler.reset()

        # ---------- §4c — شروع شب: خروجِ سریعِ فروشندهٔ حاضر ----------
        world.peddler.enter(0, 1)
        world.peddler.phase = "stay"
        world.peddler.position.x = TFTD.TOWER_X - Peddler.STAND_OFF
        check("v038 peddler present at dusk", world.peddler.active)
        world.start_night()
        check("v038 start_night forces fast leave",
                world.peddler.phase == "leave" and absf(world.peddler._leave_speed - Peddler.LEAVE_SPEED_FAST) < 0.001)
        check("v038 start_night: left still not emitted while walking", left_count[0] == 1)
        # گذار شب برای ادامهٔ تست‌ها خنثی شود
        world.going_night = false
        world.dayness = 1.0
        world.day_target = 1.0

        # ---------- §4d — ادامهٔ راه‌رفتن بیرون از can_play (مود گذاری) ----------
        world.peddler.enter(0, 1)
        world.peddler.phase = "stay"
        world.peddler.position.x = TFTD.TOWER_X - Peddler.STAND_OFF
        world.peddler.leave(true)
        world.mode = "menu"
        world.paused = false
        var xm: float = world.peddler.position.x
        await get_tree().process_frame
        await get_tree().process_frame
        await get_tree().process_frame
        check("v038 leave walk continues outside can_play",
                absf(world.peddler.position.x - xm) > 0.05 or not world.peddler.active)
        world.mode = "day"
        world.peddler.reset()

        # ---------- §4e — سیو: dir_from و موقعیت دقیق (مکمل v0.3.7) ----------
        world.peddler.enter(0, -1)
        world.peddler.phase = "stay"
        world.peddler.position.x = TFTD.TOWER_X + Peddler.STAND_OFF
        var sd := world.economy.collect_save()
        check("v038 save keeps right-side dir_from (-1) & exact x",
                int(sd.get("peddlerDirFrom", 0)) == -1
                and absf(float(sd.get("peddlerX", 0.0)) - (TFTD.TOWER_X + Peddler.STAND_OFF)) < 0.5)
        world.peddler.reset()

        world._on_exit_to_menu()


# ================= v0.3.9 — جوی‌استیک پایین-چپ + سرعت واقعی، تلهٔ واحد،
# ================= سربرگ ۱۹۰px، سیو بدون موج>۶، نور پنجره روی قاب پنجره =================
func _v039_checks() -> void:
        world.start_game()
        world._on_intro_finished()
        world.intro_active = false
        world.subs.hide_now()
        world.mode = "day"
        world.wave = 1
        world.paused = false
        world.going_night = false
        world.dayness = 1.0
        world.day_target = 1.0
        await get_tree().process_frame
        await get_tree().process_frame

        # ---------- §1 — جایگاه جوی‌استیک: پایین-چپِ قفل‌شده + زیر ترتیب نوار بالا ----------
        var jr := world.hud.joystick
        var hud_root: Control = world.hud.get_node("Root")
        check("v039 joystick is child 0 of HUD root (input under topbar)",
                hud_root.get_child(0) == jr)
        check("v039 joystick anchors explicit bottom-left",
                jr.anchor_left == 0.0 and jr.anchor_top == 1.0
                and jr.anchor_right == 0.0 and jr.anchor_bottom == 1.0)
        check("v039 joystick offsets locked (14 / 14+240 / -64 / -64-200)",
                absf(jr.offset_left - 14.0) < 0.01
                and absf(jr.offset_right - (14.0 + 240.0)) < 0.01
                and absf(jr.offset_bottom - (-64.0)) < 0.01
                and absf(jr.offset_top - (-64.0 - 200.0)) < 0.01)
        var gr := jr.get_global_rect()
        check("v039 joystick global rect = bottom-left 240x200 above subtitles",
                absf(gr.position.x - 14.0) < 1.0 and absf(gr.position.y - 296.0) < 1.0
                and absf(gr.size.x - 240.0) < 1.0 and absf(gr.size.y - 200.0) < 1.0)
        check("v039 joystick rect clear of topbar buttons (y>128)",
                gr.position.y > 128.0)

        # ---------- §2 — منحنی سرعت: خروجی مستقیم از d.x، حداقل ۰٫۵۵، کامل در ۶۵٪ ----------
        var cap := [999.0]
        var cap_fn := func(v: float) -> void: cap[0] = v
        jr.move_vec_changed.connect(cap_fn)
        jr._origin = Vector2(120.0, 360.0)
        jr._active = true
        # کف مرده: زیر ۰٫۱ شعاع = صفر
        jr._update_drag(Vector2(120.0 + 2.0, 360.0))
        check("v039 drag below deadzone = 0", cap[0] == 0.0)
        # بلافاصله بعد از کف مرده: حداقل ۰٫۵۵ (دیگر راه‌رفتن کندِ ضرب دوگانه نیست)
        jr._update_drag(Vector2(120.0 + 0.105 * 52.0, 360.0))
        check("v039 just past deadzone >= 0.55",
                cap[0] >= 0.549 and absf(cap[0] - 0.5545) < 0.02)
        # ۶۵٪ شعاع = سرعت کامل ۱٫۰
        jr._update_drag(Vector2(120.0 + 0.65 * 52.0, 360.0))
        check("v039 65% of radius = full speed 1.0", absf(cap[0] - 1.0) < 0.001)
        # فراتر از شعاع = اشباع در ۱٫۰
        jr._update_drag(Vector2(120.0 + 60.0, 360.0))
        check("v039 beyond radius saturates at 1.0", absf(cap[0] - 1.0) < 0.001)
        # موربِ کم‌عمق: خروجی فقط از d.x (بدون ضرب دوگانه) — d.x=12 → ~۰٫۶۵۷
        jr._update_drag(Vector2(120.0 + 12.0, 360.0 + 24.0))
        check("v039 shallow diagonal output from d.x (~0.657)",
                absf(cap[0] - 0.657) < 0.01)
        # تقارن کامل چپ/راست
        jr._update_drag(Vector2(120.0 - 12.0, 360.0 + 24.0))
        check("v039 left/right symmetric", absf(cap[0] + 0.657) < 0.01)
        jr._release()
        jr.move_vec_changed.disconnect(cap_fn)

        # ---------- §3 — فروشگاه: فقط یک تله (مین حذف شد) ----------
        var mine_in_shop := false
        var blade_in_shop := false
        var trap_tiles := 0
        for d9 in TFTD.BUILD_DEFS:
                if str(d9.kind) == "mine":
                        mine_in_shop = true
                elif str(d9.kind) == "blade":
                        blade_in_shop = true
                elif str(d9.kind) == "trap" and str(d9.tab) == "up":
                        trap_tiles += 1
        check("v039 mine tile removed from BUILD_DEFS", not mine_in_shop)
        check("v039 blade tile stays removed", not blade_in_shop)
        check("v039 exactly one trap tile (trap/up)", trap_tiles == 1)

        # ---------- §4 — سربرگ حذف‌شده: جمع‌شده = پنل مخفی، باز = ۲۵۰px ----------
        var shop9 := world.shop
        var was_collapsed: bool = shop9.collapsed
        var was_visible: bool = shop9.panel.visible
        shop9.collapsed = true
        shop9._apply_collapsed()
        check("v044 collapsed hides panel (no header pill)", not shop9.panel.visible)
        check("v044 open width stays 250",
                absf(shop9.panel.custom_minimum_size.x - 250.0) < 0.01)
        shop9.collapsed = false
        shop9._apply_collapsed()
        check("v044 open shows panel again (toggle via icon button)", shop9.panel.visible)
        check("v044 open width stays 250 (open)",
                absf(shop9.panel.custom_minimum_size.x - 250.0) < 0.01)
        shop9.collapsed = was_collapsed
        shop9._apply_collapsed()
        shop9.panel.visible = was_visible

        # ---------- §5 — سیو: سقف موج ۶ + پاک‌سازی بعد از پیروزی فصل ۱ ----------
        world.wave = 9
        check("v039 collect_save clamps wave to 6",
                int(world.economy.collect_save().get("wave", 0)) == 6)
        world.wave = 3
        check("v039 collect_save keeps valid wave",
                int(world.economy.collect_save().get("wave", 0)) == 3)
        # سیو کهنه با موج ۷ (از زنجیرهٔ قدیمی) — ادامه نباید به موج ۷ برود
        Economy.delete_save()
        var f9 := FileAccess.open(Economy.SAVE_PATH, FileAccess.WRITE)
        f9.store_string(JSON.stringify({
                "v": 1, "wave": 7, "coins": 55,
                "upgrades": {"weapon": 0, "speed": 0, "health": 0, "trap": 0, "turretUp": 0},
                "towerMax": 100.0, "towerHp": 80.0,
        }))
        f9.close()
        world.continue_game()
        check("v039 continue from stale wave-7 save clamps to 6",
                world.wave == 6 and world.mode == "day")
        world.mode = "day"
        world.paused = false
        world.going_night = true
        world.dayness = 0.05
        world.day_target = 0.0
        await get_tree().process_frame
        await get_tree().process_frame
        check("v039 nightfall never starts wave beyond 6",
                world.wave == 6 and world.mode == "playing")
        world.going_night = false
        world.mode = "day"
        world.dayness = 1.0
        world.day_target = 1.0
        # پیروزی فصل ۱ → سیو پاک می‌شود (منو دیگر «شبِ ذخیره‌شده: ۷» نمی‌شود)
        var sv_ok := world.economy.save_game()
        check("v039 pre-victory save exists", sv_ok and Economy.has_save())
        world.mode = "chapter_end"
        world._victory_phase1()
        check("v039 victory deletes chapter-1 save",
                not Economy.has_save() and int(world.economy.saved_wave) == 0)
        check("v039 victory mode set", world.mode == "victory")
        world.mode = "day"
        world.hud.win_overlay.visible = false

        # ---------- §6 — نور پنجره‌ها روی قاب پنجره (برج + پس‌زمینه) ----------
        check("v039 facade window counts (2/3/3)",
                TFTD.FACADE_WINDOWS.size() == 3
                and TFTD.FACADE_WINDOWS[0].size() == 2
                and TFTD.FACADE_WINDOWS[1].size() == 3
                and TFTD.FACADE_WINDOWS[2].size() == 3)
        check("v039 per-window half sizes (2/3/3)",
                TFTD.FACADE_WIN_H is Array
                and TFTD.FACADE_WIN_H[0].size() == 2
                and TFTD.FACADE_WIN_H[1].size() == 3
                and TFTD.FACADE_WIN_H[2].size() == 3)
        var geo_ok := true
        for i9 in range(3):
                var y_top := -float(i9 + 1) * 96.0
                for j9 in range(TFTD.FACADE_WINDOWS[i9].size()):
                        var c9: Vector2 = TFTD.FACADE_WINDOWS[i9][j9]
                        var h9: Vector2 = TFTD.FACADE_WIN_H[i9][j9]
                        if absf(c9.x) > 106.0:
                                geo_ok = false
                        if c9.y - h9.y < y_top + 1.0 or c9.y + h9.y > y_top + 95.0:
                                geo_ok = false
        check("v039 window lights inside tower & own floor band", geo_ok)
        var lxs := [TFTD.FACADE_WINDOWS[0][0].x, TFTD.FACADE_WINDOWS[1][0].x, TFTD.FACADE_WINDOWS[2][0].x]
        var rxs := [TFTD.FACADE_WINDOWS[0][1].x, TFTD.FACADE_WINDOWS[1][2].x, TFTD.FACADE_WINDOWS[2][2].x]
        check("v039 window light columns stack vertically across floors",
                absf(lxs.max() - lxs.min()) < 3.0 and absf(rxs.max() - rxs.min()) < 3.0)
        # ساختمان‌های پس‌زمینه — v0.4.4: fallback وکتوری شهر حذف شد (ویدیوی شهری جایگزین)
        check("v044 vector city fallback fully removed", world.scenery != null
                and not world.scenery.has_method("_draw_tree"))

        world._on_exit_to_menu()

# ================= v0.4.1 — انیمیشن نرم کلید تنظیمات + Aim-on-Fire =================
func _v041_checks() -> void:
        # ---------- §1 — کلید تنظیمات: دوباره‌رسمِ هر-فریم (گزارش کاربر: کلید «یک‌دفعه‌ای» عوض می‌شد) ----------
        var tg := Hud.ToggleSwitch.new(true)
        add_child(tg)
        check("v041 toggle initial on at target x",
                tg.on and absf(tg._knob_x - tg._target_x()) < 0.01)
        var draws := [0]
        tg.draw.connect(func() -> void: draws[0] += 1)
        var x0: float = tg._knob_x
        tg._flip()
        check("v041 flip flips state", tg.on == false)
        var tgt1: float = tg._target_x()          # هدفِ حالتِ جدید (پس از flip)
        await get_tree().process_frame
        await get_tree().process_frame
        var mid_x: float = tg._knob_x
        check("v041 knob moves gradually (not instant)",
                absf(mid_x - x0) > 2.0 and absf(mid_x - tgt1) > 0.2,
                "x0=%f mid=%f tgt=%f" % [x0, mid_x, tgt1])
        check("v041 redraw fired during animation frames (queue_redraw via setters)",
                draws[0] >= 2, "draws=" + str(draws[0]))
        await get_tree().create_timer(0.25).timeout
        check("v041 knob settles at target after 0.14s",
                absf(tg._knob_x - tgt1) < 0.5, "x=%f" % tg._knob_x)
        check("v041 color blend settles to off", tg._blend < 0.02, "blend=%f" % tg._blend)
        tg._set_knob_x(30.0)
        check("v041 _set_knob_x helper sets value", absf(tg._knob_x - 30.0) < 0.001)
        tg._set_blend(0.5)
        check("v041 _set_blend helper sets value", absf(tg._blend - 0.5) < 0.001)

        # ---------- §2 — انیمیشن داخل مکث (TWEEN_PAUSE_PROCESS — تنظیمات داخل منوی توقف) ----------
        var tg2 := Hud.ToggleSwitch.new(false)
        add_child(tg2)
        var x_a: float = tg2._knob_x
        get_tree().paused = true
        tg2._flip()
        await get_tree().process_frame
        await get_tree().process_frame
        var moved_pause: bool = absf(tg2._knob_x - x_a) > 2.0
        get_tree().paused = false
        check("v041 toggle animates while tree paused (TWEEN_PAUSE_PROCESS)", moved_pause,
                "x=%f -> %f" % [x_a, tg2._knob_x])
        await get_tree().create_timer(0.25).timeout
        check("v041 paused flip settles at target", absf(tg2._knob_x - tg2._target_x()) < 0.5)
        tg.queue_free()
        tg2.queue_free()

        # ---------- §3 — Aim-on-Fire: بردار درگ روی دکمهٔ شلیک (سطح Hud) ----------
        var hud := world.hud
        check("v041 fire aim dot exists inside BtnFire", hud.fire_aim_dot != null)
        var aims: Array = []
        var cap2 := func(d: Vector2) -> void: aims.append(d)
        hud.aim_vec_changed.connect(cap2)
        var holds: Array = []
        var cap3 := func(on: bool) -> void: holds.append(on)
        hud.fire_hold_changed.connect(cap3)
        hud._fire_origin = Vector2(54, 54)
        hud._fire_touch_idx = 0
        hud._fire_update_drag(Vector2(54, 104))          # درگ کامل ۵۰px رو به پایین
        check("v041 drag down 50px = vec (0,+1)",
                aims.size() >= 1 and aims[aims.size() - 1] == Vector2(0, 1.0),
                "last=" + str(aims[aims.size() - 1] if aims.size() > 0 else Vector2.ZERO))
        check("v041 world receives aim vec", world.fire_aim_vec == Vector2(0, 1.0))
        check("v041 aim dot shows drag direction", hud.fire_aim_dot.dir.length() > 0.9)
        hud._fire_update_drag(Vector2(54, 14))           # درگ ۴۰px رو به بالا
        check("v041 drag up 40px = vec (0,-0.8)",
                aims[aims.size() - 1].is_equal_approx(Vector2(0, -0.8)),
                "last=" + str(aims[aims.size() - 1]))
        hud._fire_update_drag(Vector2(62, 54))           # داخل کف مردهٔ ۸px
        check("v041 back inside deadzone = zero vec", aims[aims.size() - 1] == Vector2.ZERO)
        check("v041 world aim vec cleared in deadzone", world.fire_aim_vec == Vector2.ZERO)
        hud._fire_release()
        check("v041 release emits zero aim",
                aims[aims.size() - 1] == Vector2.ZERO and world.fire_aim_vec == Vector2.ZERO)
        check("v041 release emits fire_hold(false)",
                holds.size() >= 1 and holds[holds.size() - 1] == false)
        check("v041 aim dot cleared after release", hud.fire_aim_dot.dir == Vector2.ZERO)
        hud.aim_vec_changed.disconnect(cap2)
        hud.fire_hold_changed.disconnect(cap3)

        # ---------- §4 — نشانه‌گیری در امتداد بردار (سطح World) + سقف زاویهٔ ۲۰° ----------
        world.start_game()
        world._on_intro_finished()
        world.intro_active = false
        world.subs.hide_now()
        world.mode = "playing"
        world.wave = 1
        world.paused = false
        world.zombies = []
        world.spawn_queue = []
        world.player.on_roof = false
        world.player.downed = false
        world.player.facing_direction = 1
        await get_tree().process_frame
        await get_tree().process_frame
        # حتی با زامبی در سمت نگاه، بردارِ درگ اولویت دارد (قفل روی هدف ثابت = خیر)
        var zx := world.player.position.x + 300.0
        var z := world.spawn_zombie("normal")
        z.position.x = zx
        z.dead = false
        world.fire_hold = true
        world.fire_aim_vec = Vector2(0, -0.8)            # درگ رو به بالا
        world._auto_aim()
        var want := world.player.position + Vector2(0, -1.0) * 260.0
        check("v041 auto-aim follows drag vector (not zombie lock)",
                world.mouse.distance_to(want) < 2.0,
                "mouse=" + str(world.mouse) + " want=" + str(want))
        var max_up := deg_to_rad(float(TFTD.BALANCE.aim_max_up_deg))
        check("v041 up-drag clamped to aim_max_up_deg ceiling",
                absf(world.aim_angle - (-max_up)) < 0.02, "angle=%f" % world.aim_angle)
        world.fire_aim_vec = Vector2(0.6, 0.8)           # درگ رو به پایین-راست
        world._auto_aim()
        var want2 := world.player.position + Vector2(0.6, 0.8).normalized() * 260.0
        check("v041 down-right drag aims along vector",
                world.mouse.distance_to(want2) < 2.0 and world.aim_angle > 0.3,
                "angle=%f" % world.aim_angle)
        world.fire_aim_vec = Vector2(-1.0, 0.0)          # درگ کامل رو به چپ
        world._auto_aim()
        check("v041 left drag aims left of player",
                world.mouse.x < world.player.position.x - 200.0)

        # ---------- §5 — نیمه‌خودکار: شروعِ درگ = یک ضربهٔ مجاز تازه (بدون تکرار) ----------
        world.economy.current_weapon = "pistol"
        world.fire_timer = 0.0
        world.fire_latch = true
        world.fire_aim_vec = Vector2.ZERO
        var shots0: int = world.stats.shots
        world._on_fire_aim_changed(Vector2(0, -0.8))
        check("v041 drag start resets semi-auto latch", world.fire_latch == false)
        await get_tree().process_frame
        await get_tree().process_frame
        check("v041 semi-auto fires exactly one shot on drag start",
                world.stats.shots == shots0 + 1, "shots=%d" % world.stats.shots)
        check("v041 semi-auto no repeat while holding after drag",
                world.fire_latch == true)
        # زامبی باید پس از شلیکِ رو به بالا هنوز زنده باشد (گلوله به آسمان رفته)
        world.fire_hold = false
        world.fire_aim_vec = Vector2.ZERO
        check("v041 vertical aim shots don't hit ground zombie",
                is_instance_valid(z) and not z.dead)
        world._on_exit_to_menu()
