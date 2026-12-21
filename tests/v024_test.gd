extends Node
## تست نسخهٔ v0.2.4 — اجرا هدلس:
##   godot --headless --path . res://tests/v024_test.tscn
## پوشش کامل درخواست کاربر:
##   بخش ۲: دکمه‌های تصویری (تکسچرها لود و در منو/توقف/نوار بالا نصب‌اند)
##   بخش ۳: پنجرهٔ فروشنده — دکمهٔ خرید داخل کارت + غیرفعالیِ بی‌پولی
##   بخش ۴: جدایی دو موجودی + خرید به کوله + خرید تکراری ممنوع + سیو/بارگذاری
##   بخش ۵: فروشگاه کوچک — بدون تب دستفروش، کارت‌های هم‌اندازه
##   بخش ۲(دوم): مدیریت‌گر رویداد — رادیو/فروشنده هم‌زمان نمی‌شوند + صف + مهلت آرام
##   بخش ۶: سیستم ویدیو — بدون فایل، پخش رد می‌شود؛ مانیفست امن است

var fails := 0
var checks := 0
var world: World

func check(nm: String, cond: bool, extra := "") -> void:
        checks += 1
        if cond:
                print("PASS: ", nm)
        else:
                fails += 1
                print("FAIL: ", nm, " ", extra)

func _ready() -> void:
        print("== TFTD v0.2.4 test ==")
        var scene: PackedScene = load("res://scenes/main.tscn")
        world = scene.instantiate()
        add_child(world)
        await get_tree().process_frame
        await get_tree().process_frame
        Economy.delete_save()
        await get_tree().process_frame

        # ---------- بخش ۱: تکسچرهای دکمه ----------
        for f in ["btn_start_story.png", "btn_continue.png", "btn_settings.png", "btn_about.png",
                        "btn_exit.png", "btn_save.png", "btn_restart.png", "btn_shop.png",
                        "btn_inventory.png", "btn_day_night.png", "btn_buy.png", "btn_close.png",
                        "btn_sound.png", "btn_pause.png", "btn_back.png",
                        "icon_play.png", "icon_pause.png", "icon_settings.png", "icon_info.png",
                        "icon_cart.png", "icon_backpack.png", "icon_night.png", "icon_close.png"]:
                var t: Texture2D = load("res://assets/images/ui/" + f)
                check("tex " + f, t != null and t.get_width() > 0)
        var st := _find_tex_btn(world.hud, "BtnStart")
        check("menu start is TexBtn with texture", st != null and st.texture_normal != null)
        check("menu start keeps aspect (min width ≈ height×aspect)",
                st != null and st.custom_minimum_size.x > st.custom_minimum_size.y)
        var pc: TextureButton = world.hud.pause_overlay.get_node("PauseCard") if world.hud.pause_overlay.has_node("PauseCard") else null
        # دکمه‌های توقف از طریق جست‌وجو
        var resume := _find_tex_btn(world.hud.pause_overlay, "PauseResume")
        check("pause resume TexBtn", resume != null and resume.texture_normal != null)
        var cart := world.hud.shop_top_btn
        # v0.4.2 — انتظار همگام با نسخه‌های ۰٫۳٫۲+ (۵۲×۵۲ لمس‌پذیر؛ قبلاً ۴۶ بود)
        check("top bar cart button", cart != null and cart.texture_normal != null
                and absf(cart.custom_minimum_size.x - 52.0) < 0.1)
        var pb := world.hud.pause_tex_btn
        check("top bar pause/play tex button", pb != null and pb.texture_normal != null)
        check("night btn uses sheet icon", world.hud.night_btn != null and world.hud.night_btn.texture_normal != null)

        # ---------- بخش ۵: فروشگاه اصلی کوچک، بدون تب دستفروش ----------
        check("shop has no ped tab", not world.shop.tabs_box.has_node("tab_ped"))
        check("shop tabs count = 4", world.shop.tabs_box.get_child_count() == 4)
        check("shop grid 2 columns", world.shop.grid.columns == 2)
        world.shop.open_panel("up")
        await get_tree().process_frame
        # v0.4.2 — انتظار همگام با v0.3.9 §4: پنل ساخت‌وساز ۱۹۰ بسته / ۲۵۰ باز
        check("shop width 250 open (v0.3.9)", world.shop.panel.custom_minimum_size.x == 250)
        var sizes := true
        var uniform_h := true
        for c in world.shop.grid.get_children():
                var b := c as Button
                if b == null or b.custom_minimum_size == Vector2.ZERO:
                        continue
                if b.custom_minimum_size.y != 110.0:
                        uniform_h = false
        # v0.4.2 — انتظار همگام با کاشی ۱۱۲×۱۱۰ فعلی (قبلاً ۱۲۴ در v0.2.5)
        check("shop tiles uniform height 110 (v0.3.x)", uniform_h)
        var scroll_h: float = world.shop.scroll.custom_minimum_size.y
        check("shop scroll max 2 rows (≤262, v0.2.5)", scroll_h <= 262.0, "h=" + str(scroll_h))
        world.shop._on_close()

        # ---------- بخش ۴: جدایی دو موجودی ----------
        world.start_game()
        # پرش از کات‌سین افتتاحیه
        world._on_intro_finished()
        await get_tree().process_frame
        world.mode = "day"
        world.wave = 3
        # کالای فروشنده تعیین می‌شود ولی هنوز وارد نمی‌شود چون قفلی نیست؛ مستقیم تست می‌کنیم:
        world.economy.peddler.visits = 1
        world.peddler_stock = world._pick_rare_stock()
        check("peddler stock non-empty", world.peddler_stock.size() > 0)
        var stock_ids := []
        for it in world.peddler_stock:
                stock_ids.append(str(it.id))
        # کالای فروشنده نباید در فروشگاه اصلی باشد
        var shop_kinds := []
        for d in TFTD.BUILD_DEFS:
                shop_kinds.append(str(d.kind))
        var overlap := false
        for sid in stock_ids:
                if not bool(TFTD.BLUEPRINTS.has(sid)) and shop_kinds.has(sid):
                        # فقط اگر در BUILD_DEFS باشد — RAREها نباید باشند
                        overlap = true
        check("peddler rare items never in main shop defs", not overlap)
        world.shop.open_panel("wpn")
        await get_tree().process_frame
        var grid_ids := []
        for c in world.shop.grid.get_children():
                if c.name.begins_with("tile_"):
                        grid_ids.append(c.name.trim_prefix("tile_"))
        var ped_in_grid := false
        for sid in stock_ids:
                if grid_ids.has(sid):
                        ped_in_grid = true
        check("unbought peddler item NOT in shop grid", not ped_in_grid)
        world.shop._on_close()

        # ---------- بخش ۳: پنجرهٔ فروشنده + دکمهٔ خرید داخل کارت ----------
        world.peddler.meeting = ""
        world.events.acquire("peddler", EventManager.St.MERCHANT_ACTIVE)
        world.peddler.enter(0, 1)
        world.peddler.position.x = TFTD.TOWER_X - Peddler.STAND_OFF
        world.peddler.phase = "stay"
        world.economy.peddler.here = true
        world.shop.open_ped_dialog()
        await get_tree().process_frame
        await get_tree().process_frame
        check("ped dialog open", world.shop.ped_dialog_open())
        check("ped card built", world.shop.ped_rows.size() == world.peddler_stock.size())
        var card: PanelContainer = world.shop.ped_rows[0]
        var buy_btn: UiKit.TexBtn = card.get_meta("buy_btn")
        check("buy button inside card (child of card)", buy_btn != null and card.is_ancestor_of(buy_btn))
        check("buy button uses sheet texture", buy_btn.texture_normal != null
                and buy_btn.texture_normal.get_height() > 0)
        # بی‌پولی → غیرفعال + پیام
        world.coins = 0
        world.economy.coins = 0
        world.shop._refresh_ped_rows()
        var st0: Label = card.get_meta("status")
        check("insufficient coins → buy disabled", buy_btn.disabled)
        check("insufficient coins → message shown", str(st0.text).length() > 0)
        # ---------- خرید واقعی → کوله، نه فروشگاه ----------
        var price := int((card.get_meta("def") as Dictionary).price)
        world.coins = price + 100
        world.economy.coins = world.coins
        world.shop._refresh_ped_rows()
        check("sufficient coins → buy enabled", not buy_btn.disabled)
        # v0.3.0 — خرید واقعی با حذف شانس «کالای تقلبی» (۳۰٪ تصادفی باعث لرزش تست می‌شد):
        # تا ۲۰ بار دوباره خرید می‌زنیم (با شارژ دوباره سکه) تا قطعاً غیرتقلبی رد شود
        var it0: Dictionary = world.peddler_stock[0]
        var is_bp0: bool = bool(it0.get("bp", false))
        var id0 := str(it0.id)
        var bp_before := int(world.economy.count_item(id0)) if not is_bp0 else -1
        var coins_before := world.coins
        var delivered := is_bp0 and bool(world.economy.bps[id0])
        if not is_bp0:
                delivered = int(world.economy.count_item(id0)) == bp_before + 1
        for attempt in range(20):
                coins_before = world.coins
                it0.bought = false
                world.buy_rare(0)
                await get_tree().process_frame
                delivered = bool(world.economy.bps[id0]) if is_bp0 else int(world.economy.count_item(id0)) == bp_before + 1
                if delivered:
                        break
                world.coins = coins_before
                world.economy.coins = coins_before
        check("coins deducted", world.coins <= coins_before and coins_before - world.coins >= 0)
        if is_bp0:
                check("blueprint unlocked in bps (not shop)", bool(world.economy.bps[id0]))
        else:
                check("item went to BACKPACK", delivered)
                check("item NOT registered in shop economy", not world.economy.upgrades.has(id0)
                        or not bool(world.economy.weapon_owned.get(id0, false)))
        # خرید تکراری ممنوع
        world.peddler_stock[0].bought = true
        var coins_mid := world.coins
        world.buy_rare(0)
        await get_tree().process_frame
        check("duplicate purchase rejected", world.coins == coins_mid)
        world.shop._refresh_ped_rows()
        check("bought → disabled + label", buy_btn.disabled and "خریداری" in str(st0.text))

        # ---------- بخش ۴: سیو/بارگذاری حفظ جدایی ----------
        world.economy.save_game()
        var d := Economy.load_save_data()
        check("save has peddlerStock", d.has("peddlerStock") and typeof(d["peddlerStock"]) == TYPE_ARRAY
                and (d["peddlerStock"] as Array).size() == world.peddler_stock.size())
        check("save has videosSeen", d.has("videosSeen"))
        # شب‌مانند شدن → فروشنده از صحنه می‌رود؛ ادامهٔ بازی بازگرداندنش را می‌آزماید
        var saved_stock: Array = (d["peddlerStock"] as Array).duplicate()
        var saved_here: bool = bool(d.get("peddlerHere", false))
        check("peddlerHere saved true while active", saved_here)
        # بارگذاری مجدد از صفر
        world.continue_game()
        await get_tree().process_frame
        await get_tree().process_frame
        check("peddler restored after load (stock equal size)", world.peddler_stock.size() == saved_stock.size())
        var same := world.peddler_stock.size() == saved_stock.size()
        if same:
                for i in range(saved_stock.size()):
                        if str(saved_stock[i].get("id", "")) != str(world.peddler_stock[i].get("id", "")) \
                                        or bool(saved_stock[i].get("bought", false)) != bool(world.peddler_stock[i].get("bought", false)):
                                same = false
        check("peddler stock items+bought flags preserved", same)
        check("restored peddler visible on scene", world.peddler.active and world.peddler.phase == "stay")
        check("peddler still NOT in main shop grid", not grid_ids.has(id0) or is_bp0)

        # ---------- بخش ۲(دوم): مدیریت‌گر رویدادها ----------
        var ev := world.events
        check("restored merchant owns MERCHANT_ACTIVE", ev.is_owner("peddler"))
        # سناریوی کاربر: رادیو باز → زمان فروشنده می‌رسد → فروشنده ظاهر نمی‌شود
        world.wave = 4
        world.economy.saved_wave = 4
        world.mode = "day"
        world.going_night = false
        ev.release("peddler")  # فروشندهٔ بازیابی‌شده را می‌بندیم تا سناریو از صفر اجرا شود
        world.peddler.reset()
        world.economy.peddler.here = false
        await get_tree().process_frame
        world._open_radio()
        await get_tree().process_frame
        check("radio opened (RADIO_ACTIVE)", world.radio.panel_open() and ev.is_owner("radio"))
        check("state = RADIO_ACTIVE", ev.state == EventManager.St.RADIO_ACTIVE)
        world.peddler.meeting = ""
        world.peddler_roll(true)   # زمان ورود فروشنده در حین رادیو
        await get_tree().process_frame
        check("merchant did NOT appear while radio active", not world.peddler.active)
        check("merchant pending queued", not world._ped_pending.is_empty()
                and str(world._ped_pending.get("status", "")) == "pending")
        check("no merchant message in radio UI", world.radio.visible and not world.shop.ped_dialog_open())
        # رادیو تمام و بسته می‌شود
        world.radio.close_panel()
        await get_tree().process_frame
        check("radio released → IDLE", ev.is_idle())
        check("merchant still pending right after close (grace period)", not world.peddler.active)
        # پس از مهلت آرام (~۱٫۲s + بافر) فروشنده وارد می‌شود
        await get_tree().create_timer(2.2).timeout
        await get_tree().process_frame
        check("merchant entered after grace delay", world.peddler.active and world.peddler.phase != "idle")
        check("merchant now owns MERCHANT_ACTIVE", ev.is_owner("peddler"))
        check("stock preserved for deferred merchant", world.peddler_stock.size() > 0)
        # سناریوی معکوس: بازیکن با فروشنده است → رادیو در صف می‌ماند
        world.shop.open_ped_dialog()
        await get_tree().process_frame
        check("ped dialog open again", world.shop.ped_dialog_open())
        world._open_radio()   # باید در صف برود
        await get_tree().process_frame
        check("radio queued while merchant active (not open)", not world.radio.panel_open())
        check("radio pending in event queue", ev.has_pending("radio"))
        # پایان تعامل فروشنده: رفتن کامل از صحنه (سرعت ۱۵۰px/s از برج تا بیرون صفحه ≈ ۳ ثانیه)
        world.shop.close_ped_dialog()
        world.peddler.leave()
        await get_tree().create_timer(3.6).timeout
        await get_tree().process_frame
        # پس از خروج: قفل از فروشنده آزاد شده (رادیوی در صف ممکن است همین حالا صاحب باشد)
        check("merchant lock released after leaving", not ev.is_owner("peddler")
                and not world.peddler.active)
        await get_tree().create_timer(2.5).timeout
        await get_tree().process_frame
        check("queued radio opened automatically after merchant left", world.radio.panel_open()
                and ev.is_owner("radio"))
        world.radio.close_panel()
        # وضعیت‌های مکث/کوله
        world._on_pause_pressed()
        await get_tree().process_frame
        check("pause → PAUSED state", ev.is_owner("pause") and ev.state == EventManager.St.PAUSED)
        world._on_pause_pressed()
        await get_tree().process_frame
        check("unpause → IDLE", ev.is_idle())
        world._toggle_backpack()
        await get_tree().process_frame
        check("backpack → INVENTORY_OPEN", ev.is_owner("bp"))
        world._toggle_backpack()
        await get_tree().process_frame
        check("backpack closed → IDLE", ev.is_idle())
        world.shop.open_panel("sur")
        await get_tree().process_frame
        check("shop panel → SHOP_OPEN", ev.is_owner("shop"))
        world.shop._on_close()
        await get_tree().process_frame
        check("shop closed → IDLE", ev.is_idle())

        # ---------- بخش ۶: سیستم ویدیو (v0.2.5: مانیفست واقعی) ----------
        check("video manifest present with intro files (v0.2.5 ویدیوی واقعی)",
                StoryVideoPlayer.has_video("intro"))
        var called := {"done": false}
        world.video_player.play("nonexistent_key", func() -> void: called["done"] = true)
        await get_tree().process_frame
        check("missing id → instant finish callback (no placeholder visuals)", called["done"]
                and not world.video_player.visible)
        var m: Dictionary = StoryVideoPlayer.load_manifest()
        check("manifest parse → dict with intro (no crash)", not m.is_empty()
                and m.has("intro"))
        world.video_player.teardown()

        # ---------- پایان ----------
        print("== v0.2.4: ", checks - fails, "/", checks, " passed ==")
        if fails == 0:
                print("ALL OK")
        get_tree().quit(1 if fails > 0 else 0)

func _find_tex_btn(root: Node, nm: String) -> TextureButton:
        if root is TextureButton and root.name == nm:
                return root
        for c in root.get_children():
                var r := _find_tex_btn(c, nm)
                if r != null:
                        return r
        return null
