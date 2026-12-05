extends Node
## تشخیص v0.2.6 — بازتولید هنگ بعد از ویدیو + تصاویر تشخیصی UI
## TFTD_DIAG_MODE:
##   freeze   — پخش طبیعی کامل ویدیو و بررسی ادامهٔ بازی بعد از آن
##   skip     — رد کردن ویدیو با _finish_now(true) و بررسی ورود به شب اول
##   shots    — تصاویر تشخیصی از همهٔ صفحه‌های UI
var world: World
var mode := "freeze"
var t := 0.0
var last_log := ""
var log_n := 0
var dir := ""

func _shot(nm: String) -> void:
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png("%s/%s.png" % [dir, nm])
        print("[diag] shot ", nm)

func _ready() -> void:
        mode = OS.get_environment("TFTD_DIAG_MODE")
        if mode == "":
                mode = "freeze"
        dir = OS.get_environment("TFTD_DIAG_DIR")
        if dir == "":
                dir = "/tmp/v026_diag"
        DirAccess.make_dir_recursive_absolute(dir)
        print("[diag] mode=", mode)
        var scene: PackedScene = load("res://scenes/main.tscn")
        world = scene.instantiate()
        add_child(world)
        await get_tree().process_frame
        await get_tree().process_frame
        if mode == "shots":
                await _do_shots()
                get_tree().quit(0)
                return
        # --- حالت‌های freeze / skip ---
        Economy.delete_save()
        print("[diag] t=%.2f start_game — ویدیو باید شروع شود" % t)
        world.start_game()
        await get_tree().create_timer(1.2).timeout
        await _shot("diag_video_playing")
        print("[diag] t=%.2f video visible=%s playing=%s" % [t, world.video_player.visible, world.video_player._player.is_playing()])
        if mode == "skip":
                await get_tree().create_timer(2.0).timeout
                var t0 := Time.get_ticks_msec()
                world.video_player._finish_now(true)
                print("[diag] skip took %d ms" % (Time.get_ticks_msec() - t0))
                await get_tree().create_timer(2.0).timeout
                print("[diag] t=%.2f after skip: mode=%s intro_active=%s ann_visible=%s" % [
                        t, world.mode, world.intro_active, world.hud.ann_big.text != ""])
                await _shot("diag_after_skip")
                # ادامهٔ بازی: موج شروع شود
                await get_tree().create_timer(3.0).timeout
                print("[diag] t=%.2f later: mode=%s wave=%d" % [t, world.mode, world.wave])
                await _shot("diag_night_started")
                # اجرای دوبارهٔ ویدیو (تکرار پخش)
                print("[diag] --- اجرای دوبارهٔ ویدیو در همان نشست ---")
                var t1 := Time.get_ticks_msec()
                world.video_player.play("intro", func() -> void: print("[diag] replay done cb at t=%.2f" % t))
                await get_tree().create_timer(1.5).timeout
                print("[diag] replay playing=%s visible=%s (took %d ms to start)" % [
                        world.video_player._player.is_playing(), world.video_player.visible, Time.get_ticks_msec() - t1])
                await get_tree().create_timer(3.0).timeout
                world.video_player._finish_now(true)
                await get_tree().create_timer(1.5).timeout
                print("[diag] t=%.2f after replay skip: mode=%s alive" % [t, world.mode])
                print("[diag] DONE-OK")
                get_tree().quit(0)

func _process(dt: float) -> void:
        t += dt
        if mode == "freeze" and world != null:
                # هر ۴ ثانیه وضعیت را چاپ کن — اگر جریان چاپ قطع شد یعنی هنگ واقعی
                if int(t) % 4 == 0 and last_log != "t%d" % int(t):
                        last_log = "t%d" % int(t)
                        log_n += 1
                        var vp := world.video_player
                        var st := "?"
                        if vp != null and vp._player != null:
                                st = "vis=%s play=%s" % [str(vp.visible), str(vp._player.is_playing())]
                        print("[diag] t=%.1f mode=%s %s ann=%s" % [t, world.mode, st, str(world.hud.ann_big.text != "")])
                        if log_n >= 25:
                                await _shot("diag_freeze_end_state")
                                print("[diag] FREEZE-TEST-DONE")
                                get_tree().quit(0)

func _do_shots() -> void:
        # ۱) منوی اصلی (با پس‌زمینهٔ ویدیویی)
        await get_tree().create_timer(1.6).timeout
        await _shot("ui_menu")
        # ۲) دربارهٔ بازی
        world.hud._open_about("menu")
        await get_tree().create_timer(0.4).timeout
        await _shot("ui_about")
        world.hud._close_about()
        # ۳) تنظیمات
        world.hud._open_settings("menu")
        await get_tree().create_timer(0.4).timeout
        await _shot("ui_settings")
        world.hud._close_settings()
        # ۴) شروع بازی (رد ویدیو) → شب اول
        Economy.delete_save()
        world.start_game()
        await get_tree().create_timer(1.0).timeout
        world.video_player._finish_now(true)
        await get_tree().create_timer(0.8).timeout
        await _shot("ui_night1_hud")
        # ۵) منوی توقف
        world.hud.pause_pressed.emit()
        await get_tree().create_timer(0.4).timeout
        await _shot("ui_pause")
        world.hud.show_pause(false)
        world.paused = false
        # ۶) پنل ساخت‌وساز باز
        world.mode = "day"
        world.dayness = 1.0
        world.day_target = 1.0
        world.shop.open_panel("up")
        await get_tree().create_timer(0.5).timeout
        await _shot("ui_build_panel")
        # ۷) دیالوگ دستفروش — با کالاها
        world.peddler_stock = [
                {"id": "tesla", "bp": true, "bought": false},
                {"id": "vest", "bp": false, "bought": false},
                {"id": "airstrike", "bp": false, "bought": false},
        ]
        world.shop.open_ped_dialog()
        await get_tree().create_timer(0.6).timeout
        await _shot("ui_peddler_dialog")
        # ۸) حالت خریداری‌شده/ناکافی — چرایی خاکستری/سیاه شدن
        for it in world.peddler_stock:
                it["bought"] = true
        world.coins = 5
        world.economy.coins = 5
        world.shop._refresh_ped_rows()
        await get_tree().create_timer(0.4).timeout
        await _shot("ui_peddler_bought")
        for it in world.peddler_stock:
                it["bought"] = false
        world.coins = 500
        world.economy.coins = 500
        world.shop._refresh_ped_rows()
        # ۹) دکمهٔ ورود سبز دستفروش (پیل بازگشایی)
        world.shop.close_ped_dialog()
        world.economy.peddler.here = true
        world.peddler.phase = "stay"
        await get_tree().create_timer(0.4).timeout
        await _shot("ui_ped_reopen")
        # ۱۰) کوله‌پشتی
        world.bp_ui.open_panel()
        await get_tree().create_timer(0.5).timeout
        await _shot("ui_backpack")
        world.bp_ui.close_panel()
        # ۱۰) رادیو
        world.economy.saved_wave = 5
        world._radio_open_now()
        await get_tree().create_timer(0.5).timeout
        await _shot("ui_radio")
        world.radio.close_panel()
        # ۱۱) باخت
        world.hud.show_gameover(120, 8, 3)
        await get_tree().create_timer(0.3).timeout
        await _shot("ui_gameover")
        world.hud.over_overlay.visible = false
        # ۱۲) پیروزی
        world.hud.show_victory(900, 4300, 22, 300, 60)
        await get_tree().create_timer(0.3).timeout
        await _shot("ui_victory")
        print("[diag] shots done")
