extends Node
## v0.2.9 — صحنهٔ ضبط/آزمایش رابط نصب برجک (بند ۶ دستور کاربر)
## جریان واقعی: اینترو رد می‌شود → سکهٔ آزمایشی → انتخاب تک‌تیرانداز →
## پیش‌نمایش در نقطهٔ مجاز (شبح سبز + نوار تأیید) → نقطهٔ غیرمجاز (قرمز + دلیل فارسی)
## → تأیید نصب واقعی → برجک دوم روی نقشه + کم‌شدن سکه + پنهان‌شدن نوار
## خروجی: /tmp/v029_place/*.png + لاگ وضعیت

var world: World
var t := 0.0
var step := 0
var out_dir := "/tmp/v029_place"

func _ready() -> void:
        print("[V029Shot] فعال شد → ", out_dir)
        DirAccess.make_dir_recursive_absolute(out_dir)
        world = load("res://scenes/main.tscn").instantiate()
        add_child(world)

func _process(dt: float) -> void:
        t += dt
        match step:
                0:
                        if t > 0.8:
                                # پیام آموزشی شب را از قبل مصرف کن تا مودال، گذر روز را متوقف نکند
                                GameConfig.night_hint_shown = true
                                world.start_game()
                                step = 1
                                t = 0.0
                1:
                        # حالت لمسی آزمایشی — رویدادهای موسِ محیط، pos پیش‌نمایش را خراب نکنند
                        world.hud.touch_mode = true
                        # رد کردن واقعی اینترو با همان مسیر کاربر (دکمهٔ رد کردن = ESC)
                        if t > 1.5 and world.mode == "intro":
                                var ev := InputEventKey.new()
                                ev.keycode = KEY_ESCAPE
                                ev.pressed = true
                                Input.parse_input_event(ev)
                                step = 2
                                t = 0.0
                        elif t > 8.0:
                                step = 2
                                t = 0.0
                2:
                        if world.mode == "playing":
                                world.coins = 600
                                world.economy.coins = 600
                                world._update_hud()
                                world.mouse = Vector2(250, 496)
                                world.start_placement("sniper")
                                print("[V029Shot] placement started: ", str(world.placing))
                                step = 3
                                t = 0.0
                3:
                        if t > 2.5:
                                _shot("place_valid.png")
                                world.mouse = Vector2(TFTD.TOWER_X, TFTD.GROUND_Y)
                                step = 4
                                t = 0.0
                4:
                        if t > 1.2:
                                _shot("place_invalid.png")
                                print("[V029Shot] invalid state: ", str(world.placing.get("reason")))
                                world.mouse = Vector2(250, 496)
                                step = 5
                                t = 0.0
                5:
                        if t > 0.8:
                                var before := world.coins
                                var n_before := world.turrets.size()
                                world.confirm_placement()
                                print("[V029Shot] confirm: coins ", before, "→", world.coins,
                                        " turrets ", n_before, "→", world.turrets.size(),
                                        " placing_empty=", str(world.placing.is_empty()))
                                step = 6
                                t = 0.0
                6:
                        if t > 1.2:
                                _shot("place_done.png")
                                step = 7
                                t = 0.0
                7:
                        # پایان فوری موج آزمایشی → روز واقعی (پس‌زمینهٔ روز کاربر)
                        if world.mode == "playing":
                                world.spawn_queue = []          # جلوی زامبی‌های صفی
                                world._clear_zombies()
                                world.bullets = []
                                world.economy.peddler.cd = 9    # دستفروش در تصویر نباشد
                                step = 8
                                t = 0.0
                        elif t > 12.0:
                                step = 8
                                t = 0.0
                8:
                        # صبر تا رسیدن کامل به روز (بدون مودال، روز واقعاً می‌آید)
                        if world.dayness > 0.9 and world.mode == "day":
                                _shot("day_bg.png")
                                step = 9
                                t = 0.0
                        elif t > 14.0:
                                _shot("day_bg.png")
                                step = 9
                                t = 0.0
                9:
                        # فروشگاه در روزِ کامل — تب برجک‌ها با آیکون‌های اسپرایتی کاربر
                        if t > 0.6 and world.mode == "day" and world.dayness > 0.85:
                                world.shop.open_panel("tur")
                                step = 10
                                t = 0.0
                10:
                        # گرفتن تصویر تب برجک‌ها با آیکون‌های اسپرایتی کاربر (فقط یک‌بار)
                        if t > 0.35 and not has_shot("shop_turrets.png"):
                                _shot("shop_turrets.png")
                        if t > 1.0:
                                world.shop._on_close()
                                step = 11
                                t = 0.0
                11:
                        # شب دوباره — پس‌زمینهٔ شب کاربر + موج ۲ + شلیک
                        if t > 0.8 and world.mode == "day":
                                world.start_night()
                                step = 12
                                t = 0.0
                12:
                        if t > 3.5 and world.mode == "playing":
                                world.mouse = Vector2(TFTD.TOWER_X + 300.0, 330.0)
                                world.mouse_down = true
                                step = 13
                                t = 0.0
                13:
                        if t > 0.45:
                                _shot("night_fight.png")
                                world.mouse_down = false
                                get_tree().quit()

var _shots := {}
func has_shot(nm: String) -> bool:
        return _shots.has(nm)

func _shot(nm: String) -> void:
        _shots[nm] = true
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png(out_dir + "/" + nm)
        print("[V029Shot] saved ", nm)
