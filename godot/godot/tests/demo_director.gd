extends Node
## کارگردان دموی v0.2.4 — فقط وقتی متغیر محیطی TFTD_DEMO تنظیم شده باشد فعال می‌شود.
## یک بازی واقعی را با مسیرهای واقعی ورودی اجرا می‌کند و همهٔ اصلاحات نسخه را نشان می‌دهد:
##   منوی تصویری جدید → کات‌سین افتتاحیه → موج ۱ → گفت‌وگوی داستانی صبح →
##   پیام آموزشی شب → ملاقات ۱ فروشنده (M1) → پنجرهٔ جدید فروشنده (خرید داخل کارت +
##   غیرفعالیِ بی‌پولی) → کوله‌پشتی → فروشگاه کوچک ۳۵٪ → منوی توقف تصویری → ماه →
##   موج شب ۲ → سناریوی رادیو/فروشنده (۱: فروشنده حین رادیو ظاهر نمی‌شود؛
##   ۲: رادیوی در صف تا پایان تعامل فروشنده) → کات‌سین مرگ → باخت → منو.
## برای ساخت ویدئو: با Movie Maker گودو ضبط می‌شود (صدا داخل AVI) و با ffmpeg MP4 می‌شود.

var world: World
var out_dir := "/tmp/demo_shots"
var t := 0.0
var step := 0
var step_t := 0.0
var fired := {}                  # کلیدهای یک‌بارمصرف

func _ready() -> void:
        print("[DemoDirector] فعال شد → ", out_dir)
        DirAccess.make_dir_recursive_absolute(out_dir)
        world = get_parent() as World

func _process(delta: float) -> void:
        t += delta
        step_t += delta
        _drive(step, step_t)
        if step_t >= float(STEPS.get(step, 2.0)):
                step += 1
                step_t = 0.0
                if step > STEPS.size():
                        get_tree().quit(0)

const STEPS := {
        0: 5.0,      # منو با دکمه‌های تصویری شیت + پس‌زمینهٔ ویدیویی جدید
        1: 22.0,     # ویدیوی اینتروی نهایی کاربر (پخش واقعی) + Skip در ثانیه ۲۰
        2: 17.0,     # موج ۱ — جنگ واقعی با دفاع توأم آرش+ارشان روی بام
        3: 7.5,      # روز + گفت‌وگوی داستانی afterWave
        4: 4.5,      # پیام آموزشی شب (فقط یک‌بار)
        5: 10.5,     # ملاقات ۱ فروشنده — شنل‌پوش + دیالوگ کامل M1 (سه خط)
        6: 9.0,      # پنجرهٔ جدید فروشنده: بی‌پولی (دکمه غیرفعال) → خرید واقعی
        7: 4.5,      # پنجرهٔ کوله‌پشتی — کالای خریداری‌شده داخل کوله
        8: 9.0,      # فروشگاه کوچک ۳۵٪ (۲ ستون، بدون تب دستفروش)
        9: 4.5,      # منوی توقف با دکمه‌های تصویری
        10: 5.5,     # آیکون شب + شروع شب
        11: 14.0,    # موج شب ۲ — مکث گله + شلیک دفاعی ارشان
        12: 9.0,     # سناریو ۱ (الف): رادیو باز → فروشنده حین رادیو ظاهر نمی‌شود
        13: 11.0,    # سناریو ۱ (ب): رادیو بسته → فاصلهٔ کوتاه → فروشنده وارد می‌شود
        14: 11.0,    # سناریو ۲: حین تعامل با فروشنده، رادیو در صف؛ پس از رفتن او باز می‌شود
        15: 9.5,     # کات‌سین مرگ — زامبی‌های واقعی بازی
        16: 5.0,     # صفحهٔ باخت → بازگشت به منو
}

func _once(key: String) -> bool:
        if fired.has(key):
                return false
        fired[key] = true
        return true

func _shot(name_: String) -> void:
        _defer_shot(name_)

func _defer_shot(name_: String) -> void:
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png("%s/%s.png" % [out_dir, name_])

func _drive(s: int, st: float) -> void:
        match s:
                0:
                        # منو — دکمه‌های تصویری شیت + پس‌زمینهٔ ویدیویی متحرک جدید (بند ۳ v0.2.5)
                        world.mouse = Vector2(480, 300)
                        if st > 1.2 and _once("shot_menu1"):
                                _shot("s01_menu_video_bg")
                        if st > 4.2 and _once("shot_menu2"):
                                _shot("s01b_menu_hover")
                1:
                        # ویدیوی اینتروی نهایی کاربر — پخش واقعی + نمایش دکمهٔ Skip (بند ۲ v0.2.5)
                        if _once("start"):
                                Economy.delete_save()
                                world.start_game()
                        if st > 2.5 and _once("shot_intro_video1"):
                                _shot("s02_intro_video_scene")
                        if st > 12.0 and _once("shot_intro_video2"):
                                _shot("s02b_intro_video_mid")
                        # نمایش دکمهٔ Skip — پرش سالم در ثانیه ۲۰ (بعد از دو قطعه)
                        if st > 20.0 and _once("skip_video"):
                                if world.intro_active and world.video_player.visible:
                                        world.video_player._finish_now(true)
                                elif world.intro_active:
                                        world._on_intro_finished()
                        if st > 21.2 and _once("shot_after_skip"):
                                _shot("s02c_after_skip_night1")
                2:
                        # موج ۱: نشانه‌گیری واقعی + شلیک + حرکت
                        _aim_nearest()
                        world.mouse_down = true
                        world.move_dir = -1 if fmod(st, 2.4) < 1.2 else 1
                        if st > 9.0 and _once("shot_wave1"):
                                _shot("s03_wave1")
                        if st > dur_left(2) - 0.5 or world.mode == "day":
                                if _once("force_day"):
                                        _finish_wave_fast()
                3:
                        # صبح + گفت‌وگوی داستانی afterWave (شب ۱ مرجع)
                        world.mouse_down = false
                        world.move_dir = 0
                        if st > 1.6 and fmod(st, 1.1) < 0.03:
                                world.subs.advance()
                        if st > 2.4 and _once("shot_story"):
                                _shot("s04_story_afterwave")
                4:
                        if world.hud.night_hint_visible() and st > 1.6 and _once("shot_hint"):
                                _shot("s05_night_hint_once")
                        if world.hud.night_hint_visible() and st > 3.2 and _once("hint_ack"):
                                world.hud.night_hint_overlay.visible = false
                                world._on_night_hint_ack()
                5:
                        # ملاقات ۱ فروشنده — شنل‌پوش + دیالوگ کامل M1 (هر سه خط)
                        if _once("ped_m1"):
                                world.peddler.meeting = "m1"
                                world.peddler_roll(true)
                        if world.economy.peddler.here and world.peddler.phase == "enter" and _once("ped_wait"):
                                world.peddler.position.x = TFTD.TOWER_X - 84.0
                        if world.peddler.phase == "talk" and st > 0.8 and fmod(st, 1.25) < 0.03:
                                world.subs.advance()
                        if st > 2.2 and _once("shot_m1"):
                                _shot("s06_m1_meeting")
                        if st > dur_left(5) - 0.6 and _once("shot_peddler"):
                                _shot("s06b_peddler_shop_dialog")
                6:
                        # پنجرهٔ جدید فروشنده: اول بی‌پولی (دکمهٔ خرید غیرفعال + پیام) بعد خرید واقعی
                        if _once("zero_coins"):
                                world.coins = 0
                                world.economy.coins = 0
                                world.shop._refresh_ped_rows()
                        if st > 1.4 and _once("shot_nopay"):
                                _shot("s07_peddler_buy_disabled")
                        if st > 2.6 and _once("grant_coins"):
                                world.coins = maxi(world.coins, 520)
                                world.economy.coins = world.coins
                                world.shop._refresh_ped_rows()
                        if st > 4.2 and _once("buy_rare"):
                                world.buy_rare(0)
                        if st > 6.4 and _once("shot_pedshop"):
                                _shot("s07b_peddler_bought_state")
                7:
                        # پنجرهٔ کوله‌پشتی از دکمهٔ نوار بالا — کالای خریداری‌شده داخل کوله
                        if _once("bp_items"):
                                if world.economy.count_item("medkit") == 0:
                                        world.economy.give_item("medkit")
                                if world.economy.count_item("canned") == 0:
                                        world.economy.give_item("canned")
                                world.economy.backpack_changed.emit()
                        if _once("open_bp"):
                                world._toggle_backpack()
                        if st > 1.6 and _once("shot_bp"):
                                _shot("s08_backpack")
                        if st > 3.0 and _once("close_bp"):
                                if world.bp_ui.panel_open():
                                        world._toggle_backpack()
                8:
                        # فروشگاه کوچک: شاتگان + ارتقا — ۲ ستون در ۳۴۰px
                        if _once("open_shop"):
                                world.shop.open_panel("wpn")
                        if st > 1.0 and _once("grant_shop_coins"):
                                world.coins = maxi(world.coins, 460)
                                world.economy.coins = world.coins
                                world._update_hud()
                        if st > 2.0 and _once("buy_shotgun"):
                                world.attempt_buy("shotgun")
                        if st > 3.2 and _once("tab_up"):
                                world.shop.open_panel("up")
                        if st > 4.0 and _once("buy_upgrade"):
                                world.attempt_buy("weapon")
                        if st > dur_left(8) - 1.2 and _once("shot_shop"):
                                _shot("s09_shop_compact_v024")
                9:
                        # منوی توقف — دکمه‌های تصویری شیت
                        world.mouse_down = false
                        world.move_dir = 0
                        if _once("close_shop") and world.shop.panel_open():
                                world.shop._on_close()
                        if _once("pause_on") and not world.paused:
                                world._on_pause_pressed()
                        if st > 2.8 and _once("shot_pause"):
                                _shot("s10_pause_menu_tex")
                10:
                        # بستن توقف + آیکون شب + شروع شب
                        if _once("pause_off") and world.paused:
                                world._on_pause_pressed()
                        if st > 1.2 and _once("shot_moon"):
                                _shot("s11_night_icon_button")
                        if st > 3.2 and _once("night") and world.mode == "day":
                                world.start_night()
                11:
                        # موج شب ۲: مکث گله + شلیک دفاعی ارشان
                        _aim_nearest()
                        world.mouse_down = true
                        if st > 3.0 and _once("use_adren"):
                                _use_item_id("adrenaline")
                        if st > 6.0 and _once("shot_listen"):
                                _shot("s12_horde_listen")
                        if st > dur_left(11) - 1.2 or world.mode == "day":
                                if _once("finish_wave2"):
                                        _shot("s12b_arshan_defense")
                                        _finish_wave_fast()
                12:
                        # سناریو ۱ (الف) — رادیو باز است؛ زمان فروشنده می‌رسد؛ فروشنده ظاهر نمی‌شود
                        world.mouse_down = false
                        world.move_dir = 0
                        if _once("bump_wave"):
                                world.wave = maxi(world.wave, 4)
                                world.economy.saved_wave = maxi(int(world.economy.saved_wave), 4)
                        # فروشندهٔ خودکارِ صبح کنار می‌رود تا سناریو از حالت آزاد شروع شود
                        if _once("clear_morning_ped"):
                                world.peddler.meeting = ""
                                world.peddler.reset()
                                world.events.reset_all()
                                world.economy.peddler.here = false
                                # خطوط afterWave شب ۲ برای اجرای تمیزِ دمو علامت‌خورده می‌شوند
                                # (این دیالوگ‌ها در بازی واقعی پس از رادیو در صف می‌مانند)
                                for sid in StorySys.AFTER_WAVE.get(2, []):
                                        world.story._seen[str(sid)] = true
                                world.story._queued_play = {}
                        if st > 0.8 and _once("open_radio"):
                                world._open_radio()
                        if st > 1.8 and _once("radio_tune"):
                                world.radio.slider.value = 104.3
                                world.radio._on_freq(104.3)
                        if st > 3.0 and _once("ped_during_radio"):
                                world.peddler_roll(true)     # زمان رسیدن فروشنده حین رادیو
                        if st > 5.0 and _once("shot_radio_block"):
                                _shot("s13_radio_active_no_merchant")
                        if st > dur_left(12) - 0.4 and _once("radio_close"):
                                if world.radio.panel_open():
                                        world.radio.close_panel()
                13:
                        # سناریو ۱ (ب) — رادیو بسته شد؛ پس از مهلت آرام فروشنده با همان کالا وارد می‌شود
                        if world.peddler.phase == "enter" and _once("ped_wait3"):
                                world.peddler.position.x = TFTD.TOWER_X - 84.0
                        if world.peddler.phase == "talk" and st > 0.6 and fmod(st, 1.2) < 0.03:
                                world.subs.advance()
                        if st > 3.0 and _once("shot_ped_after_radio"):
                                _shot("s13b_merchant_entered_after_radio")
                        if st > 5.0 and _once("open_ped_dlg2"):
                                if not world.shop.ped_dialog_open() and world.peddler.phase == "stay":
                                        world.shop.open_ped_dialog()
                        if st > dur_left(13) - 0.8 and _once("shot_peddlg2"):
                                _shot("s13c_peddler_window_after_radio")
                14:
                        # سناریو ۲ — حین تعامل با فروشنده: درخواست رادیو در صف می‌ماند؛
                        # پس از پایان تعامل و رفتن فروشنده، رادیو خودکار باز می‌شود
                        if st > 0.8 and _once("radio_try2"):
                                world._open_radio()          # باید در صف برود، نه باز شود
                        if st > 1.8 and _once("shot_queue2"):
                                _shot("s14_radio_queued_merchant_active")
                        if st > 3.0 and _once("ped_leave"):
                                world.shop.close_ped_dialog()
                                world.peddler.leave()
                        if st > 8.6 and _once("shot_radio_after"):
                                _shot("s14b_radio_opened_after_merchant_left")
                15:
                        # کات‌سین مرگ — زامبی‌های واقعی بازی
                        world.mouse_down = false
                        world.move_dir = 0
                        if _once("close_radio") and world.radio.panel_open():
                                world.radio.close_panel()
                        if _once("kill_tower") and world.mode in ["day", "playing"]:
                                world.mode = "playing"
                                world.tower_hp = 3.0
                                world.damage_tower(9999.0, 200.0)
                        if world.cine != null:
                                if world.cine.t > 1.0 and _once("shot_cine0"):
                                        _shot("s15_defeat_climb")
                                if world.cine.t > 2.4 and _once("shot_cine1"):
                                        _shot("s15b_defeat_floors")
                                if world.cine.t > 4.3 and _once("shot_cine2"):
                                        _shot("s15c_defeat_roof")
                16:
                        # صفحهٔ باخت → بازگشت به منو
                        if world.mode == "gameover" and st > 1.6 and _once("shot_gameover"):
                                _shot("s16_gameover_tex_buttons")
                        if st > 3.4 and _once("to_menu"):
                                world._on_exit_to_menu()

func dur_left(s: int) -> float:
        return float(STEPS.get(s, 2.0))

func _use_item_id(id: String) -> void:
        for i in range(Economy.BACKPACK_SLOTS):
                var s2 = world.economy.backpack[i]
                if s2 != null and str(s2.id) == id:
                        world.use_item(i)
                        return

func _aim_nearest() -> void:
        var best: Node2D = null
        var bd := INF
        for z in world.zombies:
                if z.dead:
                        continue
                var d: float = absf(z.position.x - TFTD.TOWER_X)
                if d < bd:
                        bd = d
                        best = z
        if best != null:
                world.mouse = Vector2(best.position.x, best.position.y - 22.0)
        else:
                world.mouse = Vector2(480 + sin(world.anim_time * 0.7) * 300.0, 330.0)
        world.update_aim()

## پایان سریع موج برای پیشبرد دمو: کشتن همهٔ زامبی‌های زنده با آسیب واقعی hit_zombie
func _finish_wave_fast() -> void:
        for z in world.zombies:
                if not z.dead:
                        world.hit_zombie(z, 9999.0, z.position.x, z.position.y, 1, false, 0.0, "player")
        world.spawn_queue.clear()
