extends Node
## ضبط تصاویر اثباتی v0.2.7 — فقط با متغیر محیطی TFTD_SHOT_DIR (تحت xvfb)
## حالت‌ها: منو | گیم‌پلی روز (اندازهٔ شخصیت‌ها + گوشهٔ دکمهٔ فروشگاه) |
## پنجرهٔ توضیحات با دیالوگ پشت‌صفحه | کوک بی‌سیم | تنظیمات | پنجرهٔ دستفروش
## اجرا: xvfb-run godot --path . res://tests/v027_shot.tscn

var world: World
var out_dir := "/tmp/v027_shots"

func _ready() -> void:
        process_mode = Node.PROCESS_MODE_ALWAYS
        var d := OS.get_environment("TFTD_SHOT_DIR")
        if d != "":
                out_dir = d
        DirAccess.make_dir_recursive_absolute(out_dir)
        print("[V027Shot] خروجی: ", out_dir)
        var scene: PackedScene = load("res://scenes/main.tscn")
        world = scene.instantiate()
        add_child(world)
        await get_tree().process_frame
        await get_tree().process_frame
        Economy.delete_save()
        for i in range(8):
                await get_tree().process_frame
        await _run()

func _snap(nm: String) -> void:
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png("%s/%s.png" % [out_dir, nm])
        print("[V027Shot] ذخیره: ", nm)

func _wait(sec: float) -> void:
        await get_tree().create_timer(sec, true).timeout

func _run() -> void:
        # ---------- ۱) منوی اصلی ----------
        await _snap("v027_menu")
        # ---------- ۲) گیم‌پلی روز — شخصیت‌ها + نوار بالا ----------
        world.start_game()
        world.video_player.teardown()
        world._on_intro_finished()
        world.intro_active = false
        world.mode = "day"
        world.dayness = 1.0
        world.day_target = 1.0
        world.intermission = 9999.0
        world.economy.coins = 120
        world.coins = 120
        world._update_hud()
        world.player.face_dir = 1
        for i in range(12):
                await get_tree().process_frame
        await _snap("v027_day_chars")
        # نمای شب هم برای مقایسهٔ خوانایی
        world.dayness = 0.0
        for i in range(10):
                await get_tree().process_frame
        await _snap("v027_night_chars")
        world.dayness = 1.0
        world.day_target = 1.0
        # ---------- ۳) پنجرهٔ توضیحات — دیالوگ پشت پنجره ممنوع ----------
        # اول یک دیالوغ مسدودکننده شروع می‌شود، بعد پنجره باز می‌شود
        world.subs.say("این خط نباید پشت پنجره دیده شود", "a", "", true)
        await _wait(0.3)
        if not world.events.is_owner("info"):
                world.events.acquire("info", EventManager.St.INFO_WINDOW)
        world.hud.show_night_hint()
        await _wait(0.4)
        await _snap("v027_info_window_no_dialog")
        # بستن پنجره → دیالوغ از همان وضعیت ادامه پیدا می‌کند
        world.hud.night_hint_overlay.visible = false
        world.hud.night_hint_ack.emit()
        await _wait(0.25)
        await _snap("v027_info_window_resumed_dialog")
        world.subs.hide_now()
        world.events.reset_all()
        await _wait(0.1)
        # ---------- ۴) کوک بی‌سیم — بدون هیچ دیالوگ اضافه ----------
        world.subs.say("زیرنویسی که حین کوک باید مخفی شود", "a", "", true)
        await _wait(0.2)
        world.economy.saved_wave = 5
        world.events.reset_all()
        world._open_radio()
        await _wait(0.4)
        await _snap("v027_radio_clean")
        world.radio.slider.value = TFTD.RADIO_TARGET
        world.radio._on_freq(TFTD.RADIO_TARGET)
        await _snap("v027_radio_signal")
        world.radio.close_panel()
        world.subs.hide_now()
        world.events.reset_all()
        await _wait(0.15)
        # ---------- ۵) تنظیمات — کلیدهای بازطراحی‌شده ----------
        world.hud._open_settings("menu")
        await _wait(0.4)
        await _snap("v027_settings")
        world.hud._close_settings()
        # ---------- ۶) پنجرهٔ دستفروش ----------
        world.peddler_stock = [{"id": "vest", "bought": false}, {"id": "airstrike", "bought": false}]
        world.shop.open_ped_dialog()
        await _wait(0.4)
        await _snap("v027_ped_dialog")
        world.shop.close_ped_dialog()
        world.peddler_stock = []
        world.events.reset_all()
        await _wait(0.2)
        print("[V027Shot] تمام شد")
        get_tree().quit(0)
