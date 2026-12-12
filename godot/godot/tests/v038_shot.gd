extends Node
## v0.3.8 — پروب تصویری: خروجِ تمیز و سریع فروشنده در شروع شب + سلامت کنترل‌ها/دهانهٔ لوله
## ---------------------------------------------------------------------------
## اجرا (با Xvfb):
##   DISPLAY=:77 godot --path . --rendering-driver opengl3 res://tests/v038_shot.tscn
## خروجی: /tmp/v038_shots/*.png
## سناریو: روز → فروشنده پای برج → «شب شود» → خروجِ سریع (~۴۰۰px/s ≈ هم‌گام با تاریکی)
## → بیرون از قاب → سیگنال left دقیقاً یک بار پس از خروجِ واقعی.

var world: World
var t := 0.0
var step := 0
var _busy := false
var _left_count := [0]
const OUT := "/tmp/v038_shots"

func _ready() -> void:
        process_mode = Node.PROCESS_MODE_ALWAYS
        DirAccess.make_dir_recursive_absolute(OUT)
        print("[V038S] shot started")
        GameConfig.night_hint_shown = true
        GameConfig.touch_controls_on = true
        world = load("res://scenes/main.tscn").instantiate()
        add_child(world)

func _snap(name: String) -> void:
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png("%s/%s.png" % [OUT, name])
        print("[V038S] snap ", name)

func _process(_dt: float) -> void:
        if _busy:
                return
        t += _dt
        match step:
                0:
                        if t > 0.5:
                                world.peddler.left.connect(func() -> void: _left_count[0] += 1)
                                world.start_game()
                                step = 1; t = 0.0
                1:
                        if t > 1.0 and world.mode == "intro":
                                var ev := InputEventKey.new()
                                ev.keycode = KEY_ESCAPE
                                Input.parse_input_event(ev)
                                step = 2; t = 0.0
                2:
                        if world.mode == "playing" or world.mode == "intermission" or world.mode == "day":
                                world.coins = 900
                                world.economy.coins = 900
                                world.economy.upgrades.trap = 1
                                world.economy.weapon_owned["shotgun"] = true
                                world.economy.weapon_owned["mg"] = true
                                world._add_trap("mine", TFTD.TOWER_X - 380.0, 6)
                                step = 3; t = 0.0
                3: # کنترل‌ها روی دسکتاپ — جوی‌استیک + دکمهٔ شلیک (بند ۱ — پایدار از v0.3.7)
                        if t > 0.8:
                                world.hud._process(0.016)
                                _busy = true
                                await _snap("v038_controls_joystick_fire")
                                _busy = false
                                step = 4; t = 0.0
                4: # فروشنده از راست می‌آید و پای برج (سمت راست) می‌ایستد — رو به برج
                        if t > 0.3:
                                world.peddler.enter(0, -1)
                                world.peddler.position.x = TFTD.TOWER_X + Peddler.STAND_OFF
                                world.peddler.phase = "stay"
                                world.peddler.t = 1.0
                                step = 5; t = 0.0
                5:
                        if t > 1.2:
                                _busy = true
                                await _snap("v038_peddler_at_tower_day")
                                _busy = false
                                step = 6; t = 0.0
                6: # «شب شود» — start_night: خروجِ سریع از همان سمتِ آمدن
                        if t > 0.4:
                                # شبیه‌سازی فشردن دکمهٔ «شب شود» در روزِ عادی (مود روز تضمین شود)
                                world.mode = "day"
                                world.going_night = false
                                world.dayness = 1.0
                                world.day_target = 1.0
                                world.start_night()
                                print("[V038S] night started — mode=", world.mode,
                                        " peddler phase=", world.peddler.phase,
                                        " speed=", world.peddler._leave_speed)
                                step = 7; t = 0.0
                7: # وسط راهِ خروجِ سریع — در قاب دیده می‌شود و از همان سمت (راست) دور می‌شود
                        if t > 0.9:
                                _busy = true
                                await _snap("v038_night_peddler_leaving_fast")
                                _busy = false
                                step = 8; t = 0.0
                8: # پس از ~۳٫۲ ثانیه — فروشنده کاملاً بیرون از قاب/دنیا؛ موج شب شروع شده
                        if t > 3.2:
                                _busy = true
                                await _snap("v038_night_peddler_gone")
                                _busy = false
                                print("[V038S] peddler active=", world.peddler.active,
                                        " phase=", world.peddler.phase,
                                        " x=", world.peddler.position.x,
                                        " left_count=", _left_count[0])
                                step = 9; t = 0.0
                9: # شلیک کلت — جرقه روی نوک لوله (بند ۳ — پایدار از v0.3.7)
                        if t > 0.4 and not world.peddler.active:
                                world.player.position = Vector2(TFTD.TOWER_X + 240.0, TFTD.GROUND_Y)
                                world.mouse = world.player.position + Vector2(260.0, -50.0)
                                world.economy.current_weapon = "pistol"
                                world.fire_timer = 0.0
                                world.try_shoot()
                                step = 10; t = 0.0
                10:
                        if t > 0.12:
                                _busy = true
                                await _snap("v038_muzzle_at_barrel_tip")
                                _busy = false
                                step = 11; t = 0.0
                11:
                        if t > 0.3:
                                print("[V038S] done — left emitted ", _left_count[0], " time(s)")
                                get_tree().quit()
