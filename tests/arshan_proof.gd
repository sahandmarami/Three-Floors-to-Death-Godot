extends Node
## مدرک بصری ادغام انیمیشن‌های ارشان از زیپ Drive (بخش ۷):
## ارشان را در شب با زامبی در برد کپچر می‌کند — IDLE و فریم شعلهٔ SHOOT.
## خروجی: /tmp/arshan_proof/game_idle.png , game_shoot.png + لاگ موقعیت

var world: World
var t := 0.0
var step := 0
var out_dir := "/tmp/arshan_proof"
var _got_idle := false
var _got_shoot := false

func _ready() -> void:
        DirAccess.make_dir_recursive_absolute(out_dir)
        world = load("res://scenes/main.tscn").instantiate()
        add_child(world)

func _shot(name_: String) -> void:
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png("%s/%s.png" % [out_dir, name_])
        var p: Vector2 = world.arshan.get_global_transform_with_canvas().origin
        print("[PROOF] %s | arshan_screen=%.0f,%.0f | shot_active=%s | has_target=%s" % [
                name_, p.x, p.y, str(world.arshan.shot_active), str(world.arshan.has_target)])

func _process(dt: float) -> void:
        t += dt
        match step:
                0: # شروع بازی و رد اینترو
                        if t > 0.8:
                                GameConfig.night_hint_shown = true
                                world.start_game()
                                step = 1; t = 0.0
                1:
                        if t > 1.2 and world.mode == "intro":
                                var ev := InputEventKey.new()
                                ev.keycode = KEY_ESCAPE
                                Input.parse_input_event(ev)
                                step = 2; t = 0.0
                2: # پرش مستقیم به شب
                        if world.mode == "intermission" or world.mode == "day":
                                world.start_night()
                                step = 3; t = 0.0
                3: # کاشت زامبی در برد ارشان (۱۵۰px چپ بام)
                        if t > 0.5:
                                var z := world.spawn_zombie("normal")
                                z.position = Vector2(world.arshan.position.x - 150.0, TFTD.GROUND_Y)
                                var z2 := world.spawn_zombie("normal")
                                z2.position = Vector2(world.arshan.position.x + 210.0, TFTD.GROUND_Y)
                                step = 4; t = 0.0
                4: # کپچر IDLE — وقتی هدف دارد ولی هنوز شلیک نکرده
                        if world.arshan.has_target and not world.arshan.shot_active and not _got_idle:
                                _got_idle = true
                                _shot("game_idle")
                                step = 5; t = 0.0
                5: # کپچر فریم شعلهٔ SHOOT — دقیقاً وقتی گلوله خارج می‌شود
                        var ss: Dictionary = TFTD.ARSHAN_SHOOT_SET
                        if world.arshan.shot_active:
                                var idx := int(world.arshan.shot_t * float(ss.fps))
                                if idx >= int(ss.fire) and not _got_shoot:
                                        _got_shoot = true
                                        _shot("game_shoot")
                                        step = 6; t = 0.0
                        elif t > 3.0 and not _got_shoot:
                                # اگر نوبت شلیک هنوز نرسیده، صبر ادامه دارد
                                pass
                6:
                        if t > 0.5:
                                print("[PROOF] done idle=%s shoot=%s" % [str(_got_idle), str(_got_shoot)])
                                get_tree().quit()
