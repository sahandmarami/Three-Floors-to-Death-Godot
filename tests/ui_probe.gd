extends Node
## پروب بررسی UI در اندازه‌های پنجرهٔ مختلف — همهٔ صفحه‌های کلیدی بازی را در
## اندازهٔ پنجرهٔ فعلی عکس می‌گیرد تا چیدمان/مقیاس در 1280x720 و 1366x768 و 1920x1080
## به‌صورت چشمی کنترل شود. اجرا:
##   Xvfb + TFTD_UIPROBE_DIR=/tmp/uishots godot --path . res://tests/ui_probe.tscn
## اندازهٔ پنجره با --resolution تعیین می‌شود.

var world: World

func _ready() -> void:
        var scene: PackedScene = load("res://scenes/main.tscn")
        world = scene.instantiate()
        add_child(world)
        await get_tree().process_frame
        await get_tree().process_frame
        var out := OS.get_environment("TFTD_UIPROBE_DIR")
        if out == "":
                out = "/tmp/uishots"
        DirAccess.make_dir_recursive_absolute(out)
        var win := DisplayServer.window_get_size()
        print("[UiProbe] window = ", win)
        # عیب‌یابی چیدمان: مستطیل واقعی گروه‌های HUD/فروشگاه/کوله
        var hudn: Control = world.hud.get_node("Root")
        for pair in [["HudRight", hudn.get_node("TopBar/HudRight")],
                        ["HudLeft", hudn.get_node("TopBar/HudLeft")],
                        ["ShopPanel", world.shop.panel],
                        ["NightBtn", world.shop.night_btn],
                        ["Backpack", world.shop.bp_box]]:
                var n: Control = pair[1]
                if n != null:
                        print("[UiProbe] rect ", pair[0], " rtl=", n.is_layout_rtl(), " ", n.get_global_rect())

        # ۱) منو
        await _shot(out + "/01_menu.png")

        # ۲) کات‌سین افتتاحیه — یک اسکرین‌شات از صحنهٔ سینمایی
        Economy.delete_save()
        world.start_game()
        await _wait(2.6)
        await _shot(out + "/02_intro_cine.png")
        # پایان سریع اینترو برای ادامهٔ پروب
        world._on_intro_finished()
        await _wait(1.0)
        await _shot(out + "/02_countdown.png")

        # ۳) موج واقعی با زامبی + HUD
        world.intermission = 0.001
        await get_tree().process_frame
        await get_tree().process_frame
        var z1 := world.spawn_zombie("normal")
        z1.position = Vector2(700, TFTD.GROUND_Y)
        var z2 := world.spawn_zombie("fast")
        z2.position = Vector2(810, TFTD.GROUND_Y - 9)
        var z3 := world.spawn_zombie("tank")
        z3.position = Vector2(760, TFTD.GROUND_Y)
        world.mouse = Vector2(700, 420)
        world.update_aim()
        world.fire_flash = 0.07
        world.coins = 145
        world.economy.coins = 145
        await _wait(0.35)
        await _shot(out + "/03_wave_hud.png")

        # ۴) فروشگاه — تب سلاح‌ها
        world.shop.open_panel("wpn")
        await _wait(0.2)
        await _shot(out + "/04_shop_weapons.png")

        # ۵) تب ارتقاء
        world.shop.open_panel("up")
        await _wait(0.2)
        await _shot(out + "/05_shop_upgrades.png")

        # ۶) تب برجک‌ها
        world.shop.open_panel("tur")
        await _wait(0.2)
        await _shot(out + "/06_shop_turrets.png")

        # ۷) تب بقا
        world.shop.open_panel("sur")
        await _wait(0.2)
        await _shot(out + "/07_shop_survival.png")

        # ۸) بستن فروشگاه + بازگشت به بازی
        world.shop._on_close()
        await _wait(0.15)
        await _shot(out + "/08_back_to_game.png")

        # ۹) روز + فروشنده + حباب گفتگو
        # وضعیت پیام آموزشی باید قبل از پایان موج قطعی شود (پایان روز اول)
        GameConfig.night_hint_shown = false
        GameConfig.save_cfg()
        world.economy.night_hint_shown = false
        for z in world.zombies:
                if not z.dead:
                        world.hit_zombie(z, 9999, z.position.x, z.position.y, 1, false, 0.0, "player")
        world.spawn_queue.clear()
        await get_tree().process_frame
        await get_tree().process_frame
        await _shot(out + "/09_night_hint_first_day.png")
        world.hud.night_hint_overlay.visible = false
        world._on_night_hint_ack()
        if not bool(world.economy.peddler.here):
                world.peddler_roll(true)
        world.peddler.position.x = TFTD.TOWER_X - 84.0
        world.peddler.talk()
        await _wait(0.4)
        await _shot(out + "/10_day_peddler_bubble.png")

        # ۱۰) فروشگاه دستفروش — پنجرهٔ جمع‌وجور سمت راست (v0.2.3)
        world.peddler.open_shop()
        await _wait(0.3)
        await _shot(out + "/10_peddler_shop.png")
        world.shop.close_ped_dialog()
        world.peddler.reset()
        world.economy.peddler.here = false

        # ۱۰-ب) شب + شلیک دفاعی ارشان پای برج (v0.2.3 بخش ۳)
        world.start_night()
        world.dayness = 0.0
        var za := world.spawn_zombie("normal")
        za.position = Vector2(TFTD.TOWER_X + 240.0, TFTD.GROUND_Y)
        world.arshan.fire_cd = 0.0
        await _wait(0.5)
        await _shot(out + "/11_arshan_defense.png")

        # ۱۲) توقف
        world._on_pause_pressed()
        await _wait(0.15)
        await _shot(out + "/13_pause.png")

        # ۱۳) تنظیمات و درباره از منوی توقف
        world.hud._open_settings("pause")
        await _wait(0.15)
        await _shot(out + "/14_settings.png")
        world.hud._close_settings()
        world.hud._open_about("pause")
        await _wait(0.15)
        await _shot(out + "/15_about.png")
        world.hud._close_about()
        world._on_pause_pressed()

        # ۱۴) باخت
        world.damage_tower(9999, 300)
        await _wait(0.2)
        await _shot(out + "/16_gameover.png")

        print("[UiProbe] saved all to ", out)
        get_tree().quit(0)

func _wait(sec: float) -> void:
        await get_tree().create_timer(sec).timeout

func _shot(path: String) -> void:
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png(path)
        print("[UiProbe] saved ", path, " ", img.get_width(), "x", img.get_height())
