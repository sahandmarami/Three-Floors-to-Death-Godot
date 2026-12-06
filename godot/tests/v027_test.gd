extends Node
## تست نسخهٔ v0.2.7 — اجرا هدلس (به‌صورت صحنه؛ autoloadها لازم‌اند):
##   godot --headless --path . res://tests/v027_test.tscn
## پوشش بند ۱۰ (سیستم مرکزی مدیریت تعاملات) و بند ۱۳ (اندازهٔ شخصیت‌ها +
## گوشهٔ دکمهٔ فروشگاه) درخواست کاربر + رگرسیون سریع بند ۱ (ویدیو):
##   A) دروازهٔ مودال: توقف واقعی SceneTree + انجماد زیرنویس + آزادسازی از همان وضعیت
##   B) زیرنویس: انجماد وسط دیالوغ → مخفی؛ thaw → ادامه از همان نقطه (نه از ابتدا)
##   C) پنجرهٔ توضیحات شب ۱: قفل INFO + توقف دنیا؛ هیچ دیالوگی پشت پنجره؛
##      «فهمیدم» → آزادسازی → دیالوگ afterWave فقط بعد از بستن پنجره پخش می‌شود
##   D) کوک بی‌سیم: بدون صدای راهنمای آرشان؛ زیرنویس/دیالوگ حین تنظیم ممنوع؛
##      نتیجهٔ کوک فقط پس از بستن پنجره نمایش داده می‌شود
##   E) کارت تصمیم D1: مودال + توقف واقعی + آزادسازی با انتخاب
##   F) پنجرهٔ دستفروش: مودال با اجازهٔ دیالوگِ خودش (keep_subs)
##   G) منوی توقف: توقف واقعی دنیا + ادامهٔ سالم
##   H) بند ۱۳: مقیاس ۰٫۱۱۵، هندسهٔ اسلحه هم‌مقیاس، لنگر کف پا، نسبت ۱٫۳۵ فروشنده
##   I) بند ۱۳: دکمهٔ فروشگاه در گوشهٔ بالا-راست (لنگر گروه راست)
##   J) سیو سالم + رگرسیون ویدیو (پخش/رد/ورود به شب ۱ بدون هنگ)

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
        process_mode = Node.PROCESS_MODE_ALWAYS   # تست هنگام توقفِ دنیا هم زنده بماند
        print("== TFTD v0.2.7 test ==")
        var scene: PackedScene = load("res://scenes/main.tscn")
        world = scene.instantiate()
        add_child(world)
        await get_tree().process_frame
        await get_tree().process_frame
        Economy.delete_save()
        await get_tree().process_frame
        for i in range(10):
                await get_tree().process_frame

        # ---------- رگرسیون بند ۱: ویدیو/انتقال (بدون هنگ) ----------
        check("has_video(intro)", StoryVideoPlayer.has_video("intro"))
        world.start_game()
        await get_tree().process_frame
        check("intro video visible (mode=intro)", world.mode == "intro" and world.video_player.visible)
        check("video playing immediately (no hang)", world.video_player._player.is_playing())
        world.video_player._finish_now(true)
        await get_tree().process_frame
        await get_tree().process_frame
        check("skip → night1 flow OK", world.mode == "intermission" and not world.intro_active)
        check("tree NOT paused after video", not get_tree().paused)
        check("gate clear after video", not world.gate.is_modal_open())

        # ---------- A) دروازهٔ مودال — پایه ----------
        world.gate.enter("tA", true)
        check("gate enter pauses SceneTree", get_tree().paused)
        check("subs frozen by gate", world.subs.is_frozen())
        check("subs box hidden while modal", not world.subs.visible_line())
        world.gate.exit("tA")
        check("gate exit unpauses tree", not get_tree().paused)
        check("subs thawed after exit", not world.subs.is_frozen())

        # ---------- B) زیرنویس — انجماد وسط دیالوگ → ادامه از همان نقطه ----------
        world.subs.say("خط اول برای آزمایش انجماد", "a", "", true)
        check("blocking line visible", world.subs.visible_line() and world.subs.is_blocking())
        world.gate.enter("tB", true)
        check("dialog hidden behind modal", not world.subs.box.visible)
        world.subs.say("خط دوم پشت پنجره", "a", "", true)
        check("new line queued while frozen (not shown)", world.subs._queue.size() == 1
                and not world.subs.box.visible)
        world.gate.exit("tB")
        check("current line restored after thaw (not restarted)", world.subs.box.visible)
        print("   [debug B] queue=", world.subs._queue.size(), " chunks=", world.subs._chunks.size(),
                " idx=", world.subs._chunk_idx)
        world.subs.advance()
        print("   [debug B2] after advance: queue=", world.subs._queue.size(),
                " vis=", world.subs.box.visible, " meta=", world.subs._cur_meta,
                " text='", world.subs.rtl_text.text, "'")
        await get_tree().process_frame
        print("   [debug B] text=", world.subs.rtl_text.text)
        check("queued line shows after modal closes", world.subs.visible_line()
                and str(world.subs.rtl_text.get_parsed_text()).contains("خط دوم"))
        world.subs.hide_now()
        world.events.reset_all()

        # ---------- C) پنجرهٔ توضیحات شب ۱ — بند ۱۰-الف ----------
        world.economy.night_hint_shown = false
        GameConfig.night_hint_shown = false
        world.economy.peddler.cd = 1          # قطع تصادفِ فروشنده — تست قطعی
        world._ped_pending = {}
        world.mode = "playing"
        world.wave = 1
        world.zombies = []
        world.spawn_queue = []
        world.wave_complete()
        await get_tree().process_frame
        check("night hint window open", world.hud.night_hint_visible())
        check("world really paused (SceneTree)", get_tree().paused)
        check("INFO_WINDOW lock held", world.events.is_owner("info")
                and world.events.state == EventManager.St.INFO_WINDOW)
        check("subs hidden behind window", not world.subs.box.visible)
        # هیچ دیالوگی پشت پنجره شروع نمی‌شود — تایمر afterWave در توقف منتظر می‌ماند
        await get_tree().create_timer(1.7).timeout
        check("no dialog behind info window (1.7s)", not world.subs.box.visible
                and world.events.is_owner("info"))
        check("peddler not entering behind window", not world.peddler.active)
        # «فهمیدم» (شبیه‌سازی لمس دکمه: بستن اورلی + سیگنال) → آزادسازی از همان وضعیت
        world.hud.night_hint_overlay.visible = false
        world.hud.night_hint_ack.emit()
        await get_tree().process_frame
        await get_tree().process_frame
        check("window closed + world resumed", not get_tree().paused
                and not world.hud.night_hint_visible())
        check("events idle after ack (grace aside)", world.events.state == EventManager.St.IDLE)
        # دیالوگ afterWave فقط پس از بستن پنجره پخش می‌شود (تایمر ۱٫۲s متوقف‌مانده)
        await get_tree().create_timer(1.6).timeout
        check("afterWave dialog starts only after window", world.subs.box.visible
                and str(world.subs.rtl_text.get_parsed_text()).contains("ارشان"))
        # پاکسازی مسیر دیالوگ برای تست‌های بعدی
        world.subs.hide_now()
        if world.events.is_owner("story"):
                world.events.release("story")
        world._story_on_done = Callable()
        world.economy.night_hint_shown = true
        GameConfig.night_hint_shown = true
        await get_tree().process_frame

        # ---------- D) کوک بی‌سیم — بند ۱۰-ب ----------
        world.events.reset_all()
        world._ped_pending = {}
        world.peddler.reset()
        await get_tree().process_frame
        world.economy.saved_wave = 5
        world._open_radio()
        await get_tree().process_frame
        check("radio panel open", world.radio.panel_open())
        check("radio pauses world (SceneTree)", get_tree().paused)
        check("RADIO_ACTIVE lock held", world.events.is_owner("radio"))
        check("subs hidden during tuning", not world.subs.box.visible and world.subs.is_frozen())
        # اسلایدر در حین توقف کار می‌کند (رابط پنجره ALWAYS است)
        world.radio.slider._set_from_x(200.0)
        await get_tree().process_frame
        check("slider responsive while paused", world.radio.read_label.text != "96.0")
        # نتیجهٔ کوک — در صف؛ تا پایان تعامل نمایش داده نمی‌شود
        world.on_radio_solved(TFTD.RADIO_TARGET)
        check("radio result queued, not shown while open", world.subs._queue.size() >= 1
                and not world.subs.box.visible)
        world.radio.close_panel()
        await get_tree().process_frame
        await get_tree().process_frame
        check("radio closed → world resumed", not get_tree().paused)
        check("radio result shown after interaction", world.subs.box.visible
                and str(world.subs.rtl_text.get_parsed_text()).contains("مسیر کانال"))
        check("radio reward granted", world.economy.radio_done and world.economy.coins >= TFTD.RADIO_REWARD)
        world.subs.hide_now()
        world.economy.radio_done = false
        world.economy.coins = maxi(0, world.economy.coins - TFTD.RADIO_REWARD)
        world.events.reset_all()
        await get_tree().process_frame

        # ---------- E) کارت تصمیم D1 — بند ۱۰ ----------
        world.economy.d1_choice = ""
        world.story._show_decision_d1()
        await get_tree().process_frame
        check("decision card open", world.story._decision_open)
        check("decision pauses world", get_tree().paused)
        check("DECISION_ACTIVE lock held", world.events.is_owner("decision"))
        world.story._choose_d1("probe", world.story.get_node("DecisionD1"))
        await get_tree().process_frame
        await get_tree().process_frame
        check("decision closed → world resumed", not get_tree().paused
                and not world.story._decision_open)
        check("d1 choice saved", str(world.economy.d1_choice) == "probe")
        world.subs.hide_now()
        if world.events.is_owner("story"):
                world.events.release("story")
        world._story_on_done = Callable()
        world.events.reset_all()
        await get_tree().process_frame

        # ---------- F) پنجرهٔ دستفروش — مودال با دیالوگِ زنده ----------
        world.peddler_stock = [{"id": "vest", "bought": false}]
        world.shop.open_ped_dialog()
        await get_tree().process_frame
        check("ped dialog open", world.shop.ped_dialog_open())
        check("ped dialog pauses world", get_tree().paused)
        check("ped dialog keeps subs alive (keep_subs)", not world.subs.is_frozen())
        world.subs.say("خداحافظی فروشنده پشت پنجرهٔ خودش", "d1", "", true)
        check("dialog of the interaction itself visible", world.subs.box.visible)
        world.subs.hide_now()
        world.shop.close_ped_dialog()
        await get_tree().process_frame
        check("ped dialog closed → world resumed", not get_tree().paused)
        world.peddler_stock = []

        # ---------- G) منوی توقف — توقف واقعی ----------
        world._on_pause_pressed()
        await get_tree().process_frame
        check("pause menu pauses world (SceneTree)", get_tree().paused)
        check("PAUSED lock held", world.events.is_owner("pause"))
        check("pause overlay visible", world.hud.pause_overlay.visible)
        check("subs hidden during pause", not world.subs.box.visible)
        world._on_pause_pressed()
        await get_tree().process_frame
        check("resume → world unpaused", not get_tree().paused)
        world.events.reset_all()

        # ---------- H) بند ۱۳ — اندازهٔ شخصیت‌ها ----------
        # v0.2.8 بند ۶ — مقیاس به ۰٫۱۳۵ ارتقا یافت (درخواست مجدد کاربر برای شخصیت‌های بزرگ‌تر)
        check("arash scale = 0.135 (v0.2.8)", is_equal_approx(TFTD.ARASH_SCALE, 0.1350))
        check("gun scale factor consistent", is_equal_approx(TFTD.GUN_K, 0.1350 / 0.0820))
        check("gun knee scaled with body", is_equal_approx(TFTD.GUN_KNEE_Y, -17.0 * TFTD.GUN_K))
        check("arshan muzzle radius scaled", is_equal_approx(TFTD.GUN_MUZZLE_R, 20.0 * TFTD.GUN_K))
        check("arash sprite uses new scale", is_equal_approx(world.player.sprite.scale.x, 0.1350)
                and is_equal_approx(world.arshan.sprite.scale.x, 0.1350))
        check("feet anchor unchanged (no physics shift)", is_equal_approx(world.player.sprite.offset.y, -288.0))
        check("gun anchor follows body scale", world.gun_anchor().is_equal_approx(
                world.player.position + Vector2(0, TFTD.GUN_KNEE_Y)))
        check("peddler keeps 1.35x of new base", is_equal_approx(TFTD.PED_SCALE, 0.1350 * 1.35))
        check("character taller than one floor (readable)",
                TFTD.ARASH_SCALE * 592.0 >= TFTD.TOWER_FLOOR_H * 0.95)

        # ---------- I) بند ۱۳ — دکمهٔ فروشگاه در گوشهٔ بالا-راست ----------
        var right: Node = world.hud._topbar_nodes[0].get_node_or_null("HudRight")
        check("shop btn is LAST member of right group (corner-most)",
                right != null and right.get_child(right.get_child_count() - 1) == world.hud.shop_top_btn)
        var rr: Control = right as Control
        check("right group anchored to right edge", rr != null and rr.anchor_right == 1.0
                and rr.grow_horizontal == Control.GROW_DIRECTION_BEGIN)
        await get_tree().process_frame
        await get_tree().process_frame
        var shop_rect := world.hud.shop_top_btn.get_global_rect()
        var vp_w := get_viewport().get_visible_rect().size.x
        check("shop btn physically near top-right corner",
                shop_rect.position.y < 70.0 and shop_rect.end.x > vp_w - 40.0,
                str(shop_rect))
        var wave_pill := right.get_child(0) as Control
        check("info pills stay grouped before shop button", wave_pill != null
                and wave_pill.get_global_rect().position.x < shop_rect.position.x)

        # ---------- J) سیو + پایان ----------
        check("save written & readable", Economy.has_save() and not Economy.load_save_data().is_empty())
        var d := Economy.load_save_data()
        check("save keeps coins/backpack structure", d.has("coins") and d.has("backpack"))
        check("gate idle at end", not world.gate.is_modal_open() and not get_tree().paused)
        check("EventManager idle at end", world.events.is_idle())

        print("V027-RESULT: checks=%d fails=%d" % [checks, fails])
        print("V027-TEST-PASSED" if fails == 0 else "V027-TEST-FAILED")
        get_tree().quit(0 if fails == 0 else 1)
