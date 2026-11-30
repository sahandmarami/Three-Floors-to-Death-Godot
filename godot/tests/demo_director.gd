extends Node
## کارگردان دموی v0.2.3 — فقط وقتی متغیر محیطی TFTD_DEMO تنظیم شده باشد فعال می‌شود.
## یک بازی واقعی را با مسیرهای واقعی ورودی اجرا می‌کند و همهٔ اصلاحات نسخه را نشان می‌دهد:
##   منوی متحرک → کات‌سین سینمایی افتتاحیه (۴ صحنهٔ داستانی) → موج ۱ →
##   گفت‌وگوی داستانی صبح (afterWave) → پیام آموزشی شب → ملاقات ۱ فروشنده (M1) →
##   فروشگاه دستفروش → کوله‌پشتی → فروشگاه ساخت‌وساز جمع‌وجور → توقف → ماه →
##   موج شب ۲ + شلیک دفاعی ارشان → رادیو → کات‌سین مرگ با زامبی‌های واقعی → باخت → منو.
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
        0: 5.0,      # منو با پس‌زمینهٔ متحرک
        1: 40.0,     # کات‌سین افتتاحیه — صحنه‌های داستانی + دیالوگ صداگذاری‌شده
        2: 17.0,     # موج ۱ — جنگ واقعی
        3: 7.5,      # روز + گفت‌وگوی داستانی afterWave (شب ۱)
        4: 4.5,      # پیام آموزشی شب (فقط یک‌بار)
        5: 10.5,     # ملاقات ۱ فروشنده — شنل‌پوش + دیالوگ M1
        6: 7.0,      # فروشگاه دستفروش + خرید واقعی
        7: 4.5,      # پنجرهٔ کوله‌پشتی
        8: 9.0,      # فروشگاه ساخت‌وساز جمع‌وجور (۴۰٪ عرض) + ارتقا
        9: 4.5,      # منوی توقف
        10: 5.5,     # آیکون ماه + شروع شب
        11: 16.0,    # موج شب ۲ — مکث گله + شلیک دفاعی ارشان
        12: 7.0,     # رادیو — معمای کوک بی‌سیم
        13: 9.5,     # کات‌سین مرگ — زامبی‌های واقعی بازی
        14: 5.0,     # صفحهٔ باخت → بازگشت به منو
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
                        # منو — پس‌زمینهٔ هنری متحرک (پارالاکس/ابر/ماه/آتش‌ها)
                        world.mouse = Vector2(480, 300)
                        if st > 1.2 and _once("shot_menu1"):
                                _shot("s01_menu_a")
                        if st > 4.2 and _once("shot_menu2"):
                                _shot("s01_menu_b")
                1:
                        # کات‌سین افتتاحیه — ۴ صحنهٔ مرجع؛ زیرنویس با لمسِ خودکار جلو می‌رود
                        if _once("start"):
                                Economy.delete_save()
                                world.start_game()
                        if world.intro_active and st > 1.0 and fmod(st, 1.05) < 0.03:
                                world.subs.advance()
                        if st > 3.0 and _once("shot_intro_city"):
                                _shot("s02_intro_scene1_city")
                        if st > 15.0 and _once("shot_intro_find"):
                                _shot("s02b_intro_scene2_find")
                        if st > 24.0 and _once("shot_intro_street"):
                                _shot("s02c_intro_scene3_street")
                        if st > 33.0 and _once("shot_intro_fort"):
                                _shot("s02d_intro_scene4_fort")
                        if st > 39.0 and world.intro_active:
                                world._on_intro_finished()   # ضمانت پیشروی دمو
                2:
                        # موج ۱: نشانه‌گیری واقعی + شلیک + حرکت — HUD بدون نوشتهٔ اضافی
                        _aim_nearest()
                        world.mouse_down = true
                        world.move_dir = -1 if fmod(st, 2.4) < 1.2 else 1
                        if st > 9.0 and _once("shot_wave1"):
                                _shot("s03_wave1")
                        if st > dur_left(2) - 0.5 or world.mode == "day":
                                if _once("force_day"):
                                        _finish_wave_fast()
                3:
                        # صبح + گفت‌وگوی داستانی afterWave (شب ۱ مرجع — w44n1a/b)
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
                        # ملاقات ۱ فروشنده — شنل‌پوش + دیالوگ داستانی M1 (بخش ۵)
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
                        # فروشگاه دستفروش باز + خرید واقعی (پنجرهٔ جمع‌وجور سمت راست)
                        if _once("grant_coins"):
                                world.coins = maxi(world.coins, 520)
                                world.economy.coins = world.coins
                                world._update_hud()
                        if st > 1.6 and _once("buy_rare"):
                                world.buy_rare(0)
                        if st > 3.4 and _once("shot_pedshop"):
                                _shot("s07_peddler_compact")
                7:
                        # پنجرهٔ کوله‌پشتی از دکمهٔ نوار بالا
                        if _once("bp_items"):
                                if world.economy.count_item("medkit") == 0:
                                        world.economy.give_item("medkit")
                                if world.economy.count_item("canned") == 0:
                                        world.economy.give_item("canned")
                                world.economy.backpack_changed.emit()
                        if _once("open_bp"):
                                world._toggle_backpack()
                        if st > 1.6 and _once("use_medkit_bp"):
                                world.use_item_by_id("medkit")
                        if st > 2.6 and _once("shot_bp"):
                                _shot("s08_backpack")
                        if st > dur_left(7) - 0.3 and _once("close_bp"):
                                if world.bp_ui.panel_open():
                                        world._toggle_backpack()
                8:
                        # فروشگاه ساخت‌وساز: شاتگان + ارتقا + کنسرو — پنل ۴۰٪ با اسکرول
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
                        if st > 5.0 and _once("tab_tur"):
                                world.shop.open_panel("tur")
                        if st > dur_left(8) - 1.2 and _once("shot_shop"):
                                _shot("s09_shop_compact")
                9:
                        # منوی توقف — نمایش پنل m27
                        world.mouse_down = false
                        world.move_dir = 0
                        if _once("close_shop") and world.shop.panel_open():
                                world.shop._on_close()
                        if _once("pause_on") and not world.paused:
                                world._on_pause_pressed()
                        if st > 2.8 and _once("shot_pause"):
                                _shot("s10_pause_menu")
                10:
                        # بستن توقف + آیکون ماه + شروع شب
                        if _once("pause_off") and world.paused:
                                world._on_pause_pressed()
                        if st > 1.2 and _once("shot_moon"):
                                _shot("s11_moon_button")
                        if st > 3.2 and _once("night") and world.mode == "day":
                                world.start_night()
                11:
                        # موج شب ۲: مکث گله + شلیک دفاعی ارشان در صحنه
                        _aim_nearest()
                        world.mouse_down = true
                        if st > 3.0 and _once("use_adren"):
                                _use_item_id("adrenaline")
                        if st > 6.0 and _once("shot_listen"):
                                _shot("s12_horde_listen")
                        if st > 11.0 and _once("shot_night"):
                                _shot("s12b_arshan_defense")
                        if st > dur_left(11) - 1.2 or world.mode == "day":
                                if _once("finish_wave2"):
                                        _finish_wave_fast()
                12:
                        # رادیو — معمای «کوک بی‌سیم» (موج ≥۴)
                        world.mouse_down = false
                        world.move_dir = 0
                        if _once("bump_wave"):
                                world.wave = maxi(world.wave, 4)
                        if st > 0.8 and _once("open_radio"):
                                world._open_radio()
                        if st > 1.6 and _once("radio_tune"):
                                world.radio.slider.value = 104.3
                                world.radio._on_freq(104.3)
                        if st > 3.2 and _once("shot_radio"):
                                _shot("s13_radio")
                        if st > 4.6 and _once("radio_lock"):
                                world.radio._on_lock()
                        if st > dur_left(12) - 0.4 and _once("radio_close"):
                                if world.radio.panel_open():
                                        world.radio.close_panel()
                13:
                        # کات‌سین مرگ — زامبی‌های واقعی بازی بالا می‌آیند و هجوم می‌آورند
                        world.mouse_down = false
                        world.move_dir = 0
                        if _once("kill_tower") and world.mode in ["day", "playing"]:
                                world.mode = "playing"
                                world.tower_hp = 3.0
                                world.damage_tower(9999.0, 200.0)
                        if world.cine != null:
                                if world.cine.t > 1.0 and _once("shot_cine0"):
                                        _shot("s14_defeat_climb")
                                if world.cine.t > 2.4 and _once("shot_cine1"):
                                        _shot("s14b_defeat_floors")
                                if world.cine.t > 4.3 and _once("shot_cine2"):
                                        _shot("s14c_defeat_roof")
                14:
                        # صفحهٔ باخت → بازگشت به منو
                        if world.mode == "gameover" and st > 1.6 and _once("shot_gameover"):
                                _shot("s15_gameover")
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
