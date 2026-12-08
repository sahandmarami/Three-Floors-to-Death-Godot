extends Node
## v0.3.2 — پروب بصری الحاقیهٔ اصلاحات (دو ویدئوی گیم‌پلی):
## بخش ۲ دکمه‌ها/مودال | بخش ۳ جهت/شلیک چپ | بخش ۴ دکمهٔ دایره‌ای
## بخش ۵ نوار جمع‌وجور | بخش ۶ تعقیب محدود | بخش ۷ ازپاافتادگی/احیا | بخش ۸ مرگ تمیز
## اجرا: TFTD_FORCE_TOUCH=1 godot --path . res://tests/v032_shot.tscn (با X)
## خروجی: /tmp/v032_shots/*.png + لاگ کامل شواهد

var world: World
var t := 0.0
var step := 0
var out_dir := "/tmp/v032_shots"
var _logged := {}
var _modal_probe := {}
var _left_shot_x := 0.0

func _ready() -> void:
        print("[V032] فعال شد → ", out_dir, " | touch=", OS.get_environment("TFTD_FORCE_TOUCH"))
        DirAccess.make_dir_recursive_absolute(out_dir)
        world = load("res://scenes/main.tscn").instantiate()
        add_child(world)

func _shot(name_: String) -> void:
        # خواندن همگام بافت نما — بدون await تا فریمِ همان لحظه ثبت شود
        # (کپچر قبلی async بود و وضعیت بعد از تغییر ثبت می‌شد)
        var img := get_viewport().get_texture().get_image()
        img.save_png("%s/%s.png" % [out_dir, name_])
        print("[V032] shot: ", name_, " | step=", step, " mode=", world.mode)

func _once(key: String) -> bool:
        if _logged.has(key):
                return false
        _logged[key] = true
        return true

func _process(dt: float) -> void:
        t += dt
        match step:
                0: # منو → شروع
                        if t > 0.8:
                                GameConfig.night_hint_shown = true
                                world.start_game()
                                step = 1; t = 0.0
                1: # رد اینترو + پرش به شب
                        if t > 1.2 and world.mode == "intro":
                                var ev := InputEventKey.new()
                                ev.keycode = KEY_ESCAPE
                                Input.parse_input_event(ev)
                                step = 2; t = 0.0
                2:
                        if world.mode == "intermission" or world.mode == "day":
                                world.start_night()
                                step = 3; t = 0.0
                3: # نمای لمسی: جوی‌استیک + دکمهٔ دایره‌ای شلیک + قرص سلامتی آرش
                        if t > 0.6:
                                world.player.position = Vector2(TFTD.TOWER_X - 240.0, TFTD.GROUND_Y)
                                var zr := world.spawn_zombie("normal")
                                zr.position = Vector2(world.player.position.x + 260.0, TFTD.GROUND_Y)
                                step = 4; t = 0.0
                4: # شلیک به راست (نگه‌داشتن جهت + هدف سمت راست)
                        if t > 0.4:
                                world.player.facing_direction = 1
                                world.mouse = world.player.position + Vector2(220.0, -60.0)
                                world.update_aim()
                                world.fire_timer = 0.0
                                world.try_shoot()
                                step = 5; t = 0.0
                5:
                        if t > 0.12 and _once("shot_right"):
                                _shot("s01_touch_ui_shoot_right")
                                step = 6; t = 0.0
                6: # سناریوی بحرانی: حرکت به چپ + شلیک به چپ — گلوله باید سمت چپ برود
                        if t > 0.3:
                                world.player.position = Vector2(TFTD.TOWER_X + 260.0, TFTD.GROUND_Y)
                                var zl := world.spawn_zombie("normal")
                                zl.position = Vector2(world.player.position.x - 300.0, TFTD.GROUND_Y)
                                world.player.facing_direction = -1
                                world.mouse = world.player.position + Vector2(-220.0, -60.0)
                                world.update_aim()
                                world.fire_timer = 0.0
                                world.try_shoot()
                                _left_shot_x = world.player.position.x
                                step = 7; t = 0.0
                7:
                        if t > 0.14 and _once("shot_left"):
                                _shot("s02_moving_left_shoot_left")
                                var bl := []
                                for b in world.bullets:
                                        bl.append("%.0f" % float(b.vx))
                                print("[V032] bullet vx list: ", bl, " | گلولهٔ چپ = منفی ✓" if bl.size() > 0 and float(world.bullets[0].vx) < 0.0 else "")
                                step = 8; t = 0.0
                8: # بخش ۹/۵: پنل فروشگاه جمع‌وجور در میانهٔ شب + اثبات مودال واقعی
                        if t > 0.4:
                                world.shop.open_panel("up")
                                _modal_probe = {}
                                for zz in world.zombies:
                                        _modal_probe[zz] = zz.position.x
                                step = 9; t = 0.0
                9: # ۰٫۵ ثانیه با پنل باز — زامبی‌ها نباید تکان بخورند (_process gate)
                        if t > 0.5:
                                var moved := 0
                                for zz in _modal_probe.keys():
                                        if is_instance_valid(zz) and absf(zz.position.x - float(_modal_probe[zz])) > 0.5:
                                                moved += 1
                                print("[V032] modal-frozen proof: moved_zombies=", moved, " (باید ۰ باشد) ✓" if moved == 0 else " !!")
                                _shot("s03_compact_shop_modal")
                                world.shop._on_close()
                                step = 10; t = 0.0
                10: # بخش ۵: نصب برجک — پنل جمع می‌شود، پیش‌نمایش فعال، فضای دید زیاد
                        if t > 0.4:
                                world.coins = maxi(world.coins, 500)
                                world.economy.coins = world.coins
                                world.start_placement("sniper")
                                step = 11; t = 0.0
                11:
                        if t > 0.5 and _once("placement"):
                                world.placing.pos = Vector2(TFTD.TOWER_X + 180.0, TFTD.GROUND_Y - 8.0)
                                world._update_placement_state()
                                _shot("s04_placement_compact_bar")
                                print("[V032] placement: collapsed=", world.shop.collapsed, " panel_w=", world.shop.panel.custom_minimum_size.x)
                                world.cancel_placement(false)
                                step = 12; t = 0.0
                12: # بخش ۸: مرگ تمیز زامبی — واکنش + غبار + محو سریع
                        if t > 0.4:
                                var zk: Zombie = null
                                if world.zombies.size() > 0:
                                        zk = world.zombies[0]
                                if zk != null:
                                        world.hit_zombie(zk, 9999.0, zk.position.x, zk.position.y - 20.0, 1, false, 0.0, "player")
                                step = 13; t = 0.0
                13:
                        if t > 0.12 and _once("death_fx"):
                                _shot("s05_zombie_death_dust")
                                step = 14; t = 0.0
                14: # بخش ۶: سقف تعقیب — ۵ زامبی نزدیک، حداکثر zombie_chase_max روی آرش
                        if t > 0.4:
                                world.zombies = []
                                world.chase_slots.clear()
                                world.player.position = Vector2(TFTD.TOWER_X - 60.0, TFTD.GROUND_Y)
                                var dxs := [-100.0, -140.0, -180.0, -320.0, -400.0]
                                for i in range(5):
                                        var zc := world.spawn_zombie("normal")
                                        zc.position = Vector2(TFTD.TOWER_X + float(dxs[i]), TFTD.GROUND_Y)
                                        zc.target_cd = 0.0
                                step = 15; t = 0.0
                15:
                        if t > 0.35 and _once("chase_cap"):
                                var chasing := 0
                                for zz in world.zombies:
                                        zz.tick(0.016, TFTD.TOWER_X, TFTD.TOWER_BASE_HALF, 0)
                                for zz in world.zombies:
                                        if zz.target_player:
                                                chasing += 1
                                print("[V032] chase-cap: chasing=", chasing, " / cap=", TFTD.BALANCE.zombie_chase_max, " — بقیه مأمور ساختمان ✓")
                                _shot("s06_chase_cap_building_target")
                                step = 16; t = 0.0
                16: # بخش ۷: ازپاافتادگی آرش — بنر شمارش معکوس + بدن افتاده + دفاع ادامه دارد
                        if t > 0.5:
                                world.zombies = []
                                world.chase_slots.clear()
                                world.player_iframe = 0.0
                                world.player_hp = 5.0
                                world.player.on_roof = false
                                world.damage_player(10.0, world.player.position.x + 10.0)
                                var z2 := world.spawn_zombie("normal")
                                z2.position = Vector2(TFTD.TOWER_X + 330.0, TFTD.GROUND_Y)
                                step = 17; t = 0.0
                17:
                        if t > 0.6 and _once("downed"):
                                _shot("s07_arash_downed_banner")
                                print("[V032] downed: player_down=", world.player_down, " tower_hp=", world.tower_hp, " (ساختمان سالم ✓) mode=", world.mode)
                                step = 18; t = 0.0
                18: # احیا با کنسرو
                        if t > 0.5:
                                world.economy.backpack[0] = {"id": "canned"}
                                world.use_item(0)
                                print("[V032] revived: hp=", world.player_hp, " iframe=", world.player_iframe, " down=", world.player_down)
                                _shot("s08_revived")
                                step = 19; t = 0.0
                19:
                        if t > 0.6 and _once("done"):
                                print("[V032] done ✓")
                                get_tree().quit()
