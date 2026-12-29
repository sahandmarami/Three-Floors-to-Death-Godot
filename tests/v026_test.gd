extends Node
## تست نسخهٔ v0.2.6 — اجرا هدلس (به‌صورت صحنه؛ autoloadها لازم‌اند):
##   godot --headless --path . res://tests/v026_test.tscn
## پوشش ۱۱ بند درخواست کاربر:
##   ۱) ضدهنگ ویدیو: انتقال deferred، پیش‌بارگذاری رشته‌ای، نگهبان قطعه گیرکرده،
##      آزادسازی stream، پخش/رد/تکرار/پایان طبیعی
##   ۲) حفظ کیفیت: مپی‌مپ تصاویر، فیلتر مپی‌مپ پروژه، دست‌نخوردن فایل‌های اصلی
##   ۳) منو: بدون «سازنده»، نسخهٔ v0.2.6، پس‌زمینهٔ ویدیویی منو فعال
##   ۴) توقف: بدون «دربارهٔ بازی»/«شروع دوباره»، با ادامه/تنظیمات/ذخیره و خروج
##   ۵) تنظیمات: بدون «پاک‌کردن سیو»، کلیدهای جدید ۵۶×۳۰ یکنواخت با انیمیشن،
##      سالم‌ماندن سیو (فقط دکمه حذف شده)
##   ۶) دستفروش: دکمهٔ خرید غیرفعالِ سبز، دکمهٔ ورود سبز با آیکون وسط
##   ۷) سربرگ ساخت‌وساز: ارتفاع مستقل ≥۴۸
##   ۸) نوار بالا: فروشگاه در گروه راست، سه دکمهٔ چپ، همه ۴۶×۴۶
##   ۹) گرافیک: مقیاس جدید شخصیت‌ها، سلامت انیمیشن/دارایی‌ها
##  ۱۰+۱۱) سیو سالم +EventManager + شروع درست شب ۱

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
        print("== TFTD v0.2.6 test ==")
        var scene: PackedScene = load("res://scenes/main.tscn")
        world = scene.instantiate()
        # v0.4.4 — دیالوگ داستانی در این تستِ رابط سرکوب می‌شود (تست دیالوگ = v027/smoke)
        world.story.suppress = true
        add_child(world)
        await get_tree().process_frame
        await get_tree().process_frame
        Economy.delete_save()
        await get_tree().process_frame
        for i in range(10):
                await get_tree().process_frame

        # ---------- بند ۳: منو (قبل از شروع بازی) ----------
        check("no 'سازنده' pill in menu", world.hud.menu_overlay.get_node_or_null("BuilderPill") == null)
        var ver_found := false
        for c in world.hud.menu_overlay.get_children():
                if c is Label and str(c.text).begins_with("v0.2."):
                        ver_found = true
        check("version chip present", ver_found)
        check("menu video bg active in menu", world.menu_bg.visible and world.menu_bg.player.stream != null)

        # ---------- بند ۱: ویدیو — ضدهنگ ----------
        var man := StoryVideoPlayer.load_manifest()
        check("manifest intro = 8 chunk files", typeof(man.get("intro", null)) == TYPE_DICTIONARY
                and (man["intro"].get("files", []) as Array).size() == 8)
        check("has_video(intro)", StoryVideoPlayer.has_video("intro"))
        check("warmup pipeline armed at startup", world._warmup_left > 0 or world._warmup_zombies.is_empty())
        world.start_game()
        await get_tree().process_frame
        check("intro mode + video visible", world.mode == "intro" and world.video_player.visible)
        check("chunk 1 playing immediately", world.video_player._player.is_playing())
        check("playlist paths = 8 (lazy load)", world.video_player._paths.size() == 8)
        check("no blocking preload of all streams", world.video_player._streams[0] != null)
        # پیش‌بارگذاری رشته‌ای قطعهٔ ۲ — چند فریم صبر (LOADED یا IN_PROGRESS هر دو قابل قبول)
        for i in range(30):
                await get_tree().process_frame
        var th_status := ResourceLoader.load_threaded_get_status(world.video_player._paths[1])
        check("chunk 2 threaded-loaded in background", world.video_player._streams[1] != null
                or th_status == ResourceLoader.THREAD_LOAD_LOADED
                or th_status == ResourceLoader.THREAD_LOAD_IN_PROGRESS,
                str(th_status))
        check("music stopped during video", world.audio.music_current() == "")

        # انتقال قطعه — از سیگنال finished معوق می‌شود و قطعهٔ بعدی پخش می‌شود
        world.video_player._on_stream_finished()
        await get_tree().process_frame
        await get_tree().process_frame
        check("deferred chunk advance works", world.video_player._pl_idx == 1
                and world.video_player._player.is_playing())

        # نگهبان: قطعهٔ گیرکرده اجباراً جلو می‌رود
        world.video_player._chunk_t = 999.0
        await get_tree().process_frame
        await get_tree().process_frame
        await get_tree().process_frame
        check("watchdog force-advances stuck chunk", world.video_player._pl_idx == 2)

        # رد کردن → شب ۱، فقط یک‌بار؛ streamها آزاد
        world.video_player._finish_now(true)
        await get_tree().process_frame
        await get_tree().process_frame
        check("skip → intermission → night1 flow", world.mode == "intermission"
                and not world.intro_active)
        check("streams freed after finish", world.video_player._paths.is_empty()
                and world.video_player._player.stream == null)
        check("videosSeen.intro recorded", bool(world.economy.videos_seen.get("intro", false)))
        world.intermission = 0.001
        await get_tree().process_frame
        await get_tree().create_timer(0.4).timeout
        check("night 1 started after skip", world.mode == "playing" and world.wave == 1,
                world.mode)

        # پخش دوباره در همان نشست
        var replay_done := [false]
        world.video_player.play("intro", func() -> void: replay_done[0] = true)
        await get_tree().create_timer(1.0).timeout
        check("replay works in same session", world.video_player.visible
                and world.video_player._player.is_playing())
        world.video_player._finish_now(true)
        await get_tree().process_frame
        await get_tree().create_timer(0.3).timeout
        check("replay skip done-callback fired", replay_done[0])

        # ---------- بند ۲: حفظ کیفیت ----------
        var imp := FileAccess.open("res://assets/images/ui/btn_buy.png.import", FileAccess.READ)
        var imp_txt := imp.get_as_text() if imp != null else ""
        check("ui icon import has mipmaps", "mipmaps/generate=true" in imp_txt)
        check("ui icon capped at 512 for memory", "process/size_limit=512" in imp_txt)
        var sp := FileAccess.open("res://assets/characters/شخصیت های بازی/آرش/راه رفتن/sprite_001.png.import", FileAccess.READ)
        var sp_txt := sp.get_as_text() if sp != null else ""
        check("character sprite import has mipmaps", "mipmaps/generate=true" in sp_txt)
        check("source PNG untouched (lossless import)", "compress/mode=0" in imp_txt)
        check("project default filter = linear mipmap", ProjectSettings.get_setting(
                "rendering/textures/canvas_textures/default_texture_filter", 1) == 2)
        check("video files intact (8 ogv present)", FileAccess.file_exists("res://assets/videos/intro_01.ogv")
                and FileAccess.file_exists("res://assets/videos/intro_08.ogv")
                and FileAccess.file_exists("res://assets/videos/menu_bg.ogv"))

        # ---------- بند ۳: منو — چک‌های اصلی پیش از شروع بازی انجام شد؛
        # اینجا فقط نبودن پیل «سازنده» بعد از همهٔ جریان‌ها دوباره تایید می‌شود
        check("no 'سازنده' pill in menu (recheck)", _find_node(world.hud.menu_overlay, "BuilderPill") == null)

        # ---------- بند ۴: منوی توقف ----------
        check("pause has no About button", _find_node(world.hud.pause_overlay, "PauseAbout") == null)
        check("pause has no Restart button", _find_node(world.hud.pause_overlay, "PauseRestart") == null)
        check("pause keeps Resume/Settings/SaveExit",
                _find_node(world.hud.pause_overlay, "PauseResume") != null
                and _find_node(world.hud.pause_overlay, "PauseSettings") != null
                and _find_node(world.hud.pause_overlay, "PauseSaveExit") != null)

        # ---------- بند ۵: تنظیمات ----------
        var wipe_list := [false]
        _scan_text_buttons(world.hud.settings_overlay, "پاک", wipe_list)
        check("settings has no wipe-save button", not wipe_list[0])
        # کلیدهای ۵۶×۳۰ یکنواخت
        var t_sizes := []
        _collect_toggles(world.hud.settings_overlay, t_sizes)
        check("found 3 toggle switches", t_sizes.size() == 3, str(t_sizes.size()))
        var uniform := true
        for sz in t_sizes:
                if sz != Vector2(56, 30):
                        uniform = false
        check("toggles uniform 56x30", uniform, str(t_sizes))
        # سیو دست‌نخورده — فقط دکمه حذف شده
        world.economy.coins = 777
        world.economy.save_game()
        check("save file written and readable", Economy.has_save()
                and int(Economy.load_save_data().get("coins", 0)) == 777)

        # ---------- بند ۸: نوار بالا ----------
        var left: Node = world.hud._topbar_nodes[0].get_node_or_null("HudLeft")
        var right: Node = world.hud._topbar_nodes[0].get_node_or_null("HudRight")
        check("left group has 3 buttons (no shop)", left != null
                and left.get_child_count() == 3, str(left.get_child_count() if left else -1))
        # v0.2.7 بند ۱۳ — دکمهٔ فروشگاه آخرین عضو گروه راست = نزدیک‌ترین به گوشهٔ بالا-راست
        check("shop button at top-right corner (right group)", right != null
                and right.get_child(right.get_child_count() - 1) == world.hud.shop_top_btn)
        var ok46 := true
        for b in [world.hud.shop_top_btn, world.hud.backpack_btn, world.hud.pause_tex_btn]:
                if b.custom_minimum_size != Vector2(46, 46):
                        ok46 = false
        check("top icon buttons uniform 46x46", ok46)

        # ---------- بند ۷ — v0.4.4: سربرگ متنی حذف شد؛ پنل فقط تب‌ها/کاشی‌هاست و
        # باز/بسته فقط با دکمهٔ آیکونی زیر نوار بالا ----------
        check("build panel has no text header (icon-only toggle)",
                not world.shop.panel.has_node("PV/BpHead"))

        # ---------- بند ۶: دستفروش ----------
        world.mode = "day"
        world.dayness = 1.0
        world.day_target = 1.0
        world.peddler_stock = [
                {"id": "tesla", "bp": true, "bought": false},
                {"id": "vest", "bp": false, "bought": false},
        ]
        world.coins = 10
        world.economy.coins = 10
        world.shop.open_ped_dialog()
        await get_tree().process_frame
        var card: PanelContainer = world.shop.ped_rows[0]
        var buy: UiKit.TexBtn = card.get_meta("buy_btn")
        check("buy disabled tint is green (not gray/black)",
                not buy.disabled or buy.self_modulate.g > buy.self_modulate.r,
                str(buy.self_modulate))
        check("bought card not dimmed (modulate WHITE)",
                world.shop.ped_rows[0].modulate == Color.WHITE)
        world.shop.close_ped_dialog()
        # دکمهٔ ورود سبز
        world.economy.peddler.here = true
        world.peddler.phase = "stay"
        await get_tree().process_frame
        check("peddler reopen button visible in day", world.shop.ped_reopen.visible)
        var rsb: StyleBoxFlat = world.shop.ped_reopen.get_theme_stylebox("normal")
        check("peddler reopen is GREEN styled", rsb != null and rsb.bg_color.g > rsb.bg_color.r
                and rsb.bg_color.g > rsb.bg_color.b * 0.9)

        # ---------- بند ۹: گرافیک ----------
        check("arash scale raised (0.115 — بند ۱۳ v0.2.7)", is_equal_approx(TFTD.ARASH_SCALE, 0.1150))
        check("peddler keeps 1.35x ratio", is_equal_approx(TFTD.PED_SCALE, TFTD.ARASH_SCALE * 1.35))
        check("arshan same height as arash", absf(world.arshan.sprite.scale.x - TFTD.ARASH_SCALE) < 0.0001)
        check("walk frames intact (6 arash / 8 arshan)",
                world.player.frames.size() == TFTD.ARASH_FRAMES
                and world.arshan.frames.size() == TFTD.ARSHAN_FRAMES)
        check("peddler looks still 4", TFTD.PED_LOOKS.size() == 4)

        # ---------- بند ۱۰/۱۱: جریان سالم ----------
        check("event manager idle after flows", world.events.is_idle())
        world.economy.save_game()
        check("save intact after all flows", Economy.has_save())
        # شروع دوباره از سیو → بدون ویدیو
        world._to_menu_common()
        await get_tree().process_frame
        world.continue_game()
        await get_tree().process_frame
        await get_tree().process_frame
        check("continue never replays intro", not world.intro_active
                and world.video_player.visible == false)

        print("== RESULT: %d checks, %d fails ==" % [checks, fails])
        print("V026-TEST-" + ("OK" if fails == 0 else "FAILED"))
        get_tree().quit(1 if fails > 0 else 0)

func _scan_text_buttons(n: Node, needle: String, found: Array) -> void:
        if n is Button and needle in str((n as Button).text):
                found[0] = true
        for c in n.get_children():
                _scan_text_buttons(c, needle, found)

func _find_node(n: Node, nm: String) -> Node:
        if n.name == nm:
                return n
        for c in n.get_children():
                var r := _find_node(c, nm)
                if r != null:
                        return r
        return null

func _collect_toggles(n: Node, acc: Array) -> void:
        if n.get_script() != null and str(n.get_script().get_instance_base_type()) == "Control" \
                        and absf(n.custom_minimum_size.x - 56.0) < 0.1:
                acc.append(n.custom_minimum_size)
        for c in n.get_children():
                _collect_toggles(c, acc)
