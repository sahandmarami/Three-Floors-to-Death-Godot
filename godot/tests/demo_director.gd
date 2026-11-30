extends Node
## کارگردان دموی فاز ۲ — فقط وقتی متغیر محیطی TFTD_DEMO تنظیم شده باشد فعال می‌شود.
## یک بازی واقعی را با مسیرهای واقعی ورودی اجرا می‌کند: منو → موج ۱ → روز → خرید سلاح →
## فروشنده → خرید کالای کمیاب → نصب برجک → ارتقا → شب ۲ → مصرف آیتم → حملهٔ هوایی.
## خروجی: ویدیو با ffmpeg خارجی ضبط می‌شود؛ در لحظه‌های کلیدی اسکرین‌شات هم ذخیره می‌کند.

var world: World
var out_dir := "/tmp/demo_shots"
var t := 0.0
var step := 0
var step_t := 0.0
var fired := {}                  # کلیدهای یک‌بارمصرف

const STEP_TIMES := {
        0: 2.6,      # منوی شروع
        1: 3.4,      # شمارش معکوس + شروع
        2: 26.0,     # موج ۱ — جنگ واقعی
        3: 7.0,      # روز: پیام آموزشی شب (یک‌بار) + فروشنده (اجباری)
        4: 5.0,      # گفتگو با فروشنده (۳ خط)
        5: 8.0,      # دیالوگ دستفروش + خرید
        6: 8.0,      # پنل ساخت‌وساز: خرید شاتگان + ارتقا
        7: 6.0,      # نصب برجک دوم
        8: 3.4,      # توقف (نمایش منوی توقف)
        9: 2.6,      # شب شود
        10: 30.0,    # موج ۲ — جنگ با شاتگان + آدرنالین + حملهٔ هوایی
        11: 2.0,     # پایان
}

func _ready() -> void:
        print("[DemoDirector] فعال شد → ", out_dir)
        DirAccess.make_dir_recursive_absolute(out_dir)
        world = get_parent() as World

func _process(delta: float) -> void:
        t += delta
        step_t += delta
        var dur: float = float(STEP_TIMES.get(step, 2.0))
        _drive(step, step_t, dur)
        if step_t >= dur:
                step += 1
                step_t = 0.0
                if step > 11:
                        get_tree().quit(0)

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

func _drive(s: int, st: float, dur: float) -> void:
        match s:
                0:
                        # منو — ثابت
                        world.mouse = Vector2(480, 300)
                        if st > 2.0 and _once("shot_menu"):
                                _shot("s01_menu")
                1:
                        # شروع بازی و شمارش معکوس
                        if _once("start"):
                                world.start_game()
                        if st > 2.8 and _once("shot_count"):
                                _shot("s02_countdown")
                2:
                        # موج ۱: نشانه‌گیری واقعی به نزدیک‌ترین زامبی + شلیک + حرکت
                        _aim_nearest()
                        world.mouse_down = true
                        world.move_dir = -1 if fmod(st, 2.0) < 1.0 else 1
                        if st > 8.0 and _once("shot_wave1"):
                                _shot("s03_wave1")
                        if st > dur - 1.0 or world.mode == "day":
                                if _once("force_day"):
                                        _finish_wave_fast()
                3:
                        world.mouse_down = false
                        world.move_dir = 0
                        if _once("day_entered"):
                                if not bool(world.economy.peddler.here):
                                        world.peddler_roll(true)
                        # پیام آموزشی شب (فقط روز اول) — چند لحظه نمایش و بعد تأیید
                        if world.hud.night_hint_visible() and st > 2.2 and _once("hint_ack"):
                                world.hud.night_hint_overlay.visible = false
                                world._on_night_hint_ack()
                        if world.economy.peddler.here and world.peddler.phase == "enter" and _once("ped_wait"):
                                world.peddler.position.x = TFTD.TOWER_X - 84.0
                        if st > dur - 1.0 and _once("shot_day"):
                                _shot("s04_day_peddler")
                4:
                        # گفتگو: سه خط با لمس حباب
                        if _once("talk0"):
                                if world.peddler.phase == "enter":
                                        world.peddler.position.x = TFTD.TOWER_X - 84.0
                                        world.peddler.talk()
                                world._on_bubble_advanced()
                        if st > 1.6 and _once("talk1"):
                                world._on_bubble_advanced()
                        if st > 3.2 and _once("talk2"):
                                world._on_bubble_advanced()
                        if st > 4.6 and _once("shot_bubble"):
                                _shot("s05_peddler_bubble")
                5:
                        # پنل دستفروش باز است — خرید کالای کمیاب
                        if _once("open_ped_panel") and world.peddler.phase == "talk":
                                world.peddler.open_shop()
                        if st > 1.5 and _once("grant_coins"):
                                # اعتبار نمایشی برای اجرای خرید واقعی در دمو
                                world.coins = maxi(world.coins, 520)
                                world.economy.coins = world.coins
                                world._update_hud()
                        if st > 2.5 and _once("buy_rare"):
                                world.buy_rare(0)
                        if st > 4.0 and _once("shot_pedshop"):
                                _shot("s06_peddler_shop")
                6:
                        # فروشگاه اصلی: شاتگان + ارتقا + کنسرو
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
                        if st > 5.0 and _once("tab_sur"):
                                world.shop.open_panel("sur")
                        if st > 5.8 and _once("buy_canned"):
                                world.buy_gear("canned")
                        if st > dur - 1.0 and _once("shot_shop"):
                                _shot("s07_shop")
                7:
                        # نصب برجک دوم روی زمین
                        if _once("start_place"):
                                world.shop._on_close()
                                world.start_placement("gatling")
                        if st > 1.5 and _once("place_move"):
                                world.mouse = Vector2(200, TFTD.GROUND_Y)
                        if st > 3.0 and _once("place_click"):
                                world.mouse = Vector2(200, TFTD.GROUND_Y)
                                world.handle_place_click()
                        if st > dur - 1.0 and _once("shot_placed"):
                                _shot("s08_turret_placed")
                8:
                        # منوی توقف — نمایش پنل m27
                        world.mouse_down = false
                        world.move_dir = 0
                        if _once("pause_on") and not world.paused:
                                world._on_pause_pressed()
                        if st > dur - 1.0 and _once("shot_pause"):
                                _shot("s09_pause_menu")
                9:
                        # بستن توقف + شب شود
                        if _once("pause_off") and world.paused:
                                world._on_pause_pressed()
                        if _once("night") and world.mode == "day":
                                world.start_night()
                10:
                        # موج ۲: شلیک + آدرنالین + حملهٔ هوایی در اوج
                        _aim_nearest()
                        world.mouse_down = true
                        if st > 3.0 and _once("use_adren"):
                                _use_adrenaline()
                        if st > 12.0 and _once("shot_night"):
                                _shot("s10_night_wave")
                        if st > 18.0 and _once("use_airstrike"):
                                _use_airstrike_item()
                        if st > dur - 1.5 or world.mode == "day":
                                if _once("finish_wave2"):
                                        _finish_wave_fast()
                11:
                        world.mouse_down = false
                        if world.mode == "day" and _once("shot_day2"):
                                _shot("s11_day2_no_hint")

func _use_adrenaline() -> void:
        for i in range(6):
                var s = world.economy.backpack[i]
                if s != null and str(s.id) == "adrenaline":
                        world.use_item(i)
                        return

func _use_airstrike_item() -> void:
        for i in range(6):
                var s = world.economy.backpack[i]
                if s != null and str(s.id) == "airstrike":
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
