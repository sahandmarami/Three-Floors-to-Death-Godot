extends Node
## شات بصری v0.4.1 — راستی‌آزمایی تصویری دو اصلاح:
##  §2 نشانگر جهت نشانه‌گیری داخل حلقهٔ دکمهٔ شلیک (دو جهت: پایین و بالا)
##  §1 کلید تنظیمات در میانهٔ انیمیشن (دسته در حال حرکت + گذر رنگ)
## اجرا:  xvfb-run godot --path . res://tests/v041_shot.tscn  (TFTD_PROBE_DIR)

var world: World

func _ready() -> void:
        var scene: PackedScene = load("res://scenes/main.tscn")
        world = scene.instantiate()
        add_child(world)
        await get_tree().process_frame
        GameConfig.night_hint_shown = true
        world.start_game()
        # صبر برای ورود به اینترو + رد کردن با ESC (همان مسیر آزمودهٔ پروب)
        var guard := 0
        while world.mode != "intro" and guard < 90:
                await get_tree().process_frame
                guard += 1
        await get_tree().create_timer(0.5).timeout
        var sk := InputEventKey.new()
        sk.keycode = KEY_ESCAPE
        sk.pressed = true
        Input.parse_input_event(sk)
        Input.flush_buffered_events()
        guard = 0
        while world.mode == "intro" and guard < 120:
                await get_tree().process_frame
                guard += 1
        world.intro_active = false
        world.subs.hide_now()
        world.mode = "playing"
        world.wave = 1
        world.intermission = 0.0
        world.paused = false
        world.dayness = 0.0
        world.day_target = 0.0
        world.economy.night_hint_shown = true
        # یک زامبی دور — تا wave_complete حالت را به روز نبرد
        var z := world.spawn_zombie("normal")
        z.position.x = world.player.position.x + 900.0
        world.player.position.x = TFTD.TOWER_X
        await get_tree().process_frame
        await get_tree().process_frame
        await get_tree().process_frame
        var hud := world.hud
        var out := OS.get_environment("TFTD_PROBE_DIR")
        if out == "":
                out = "/tmp/probe"
        DirAccess.make_dir_recursive_absolute(out)

        # ---------- شات ۱: درگ رو به پایین-راست — نشانگر جهت + نشانهٔ پایین ----------
        var fr: Rect2 = hud.btn_fire.get_global_rect()
        var fc: Vector2 = fr.get_center()
        # شبیه‌سازی نشستِ درگ: لمسِ فعال روی دکمه + بردار پایین-راست
        hud._fire_touch_idx = 1
        hud._fire_origin = Vector2(54, 54)
        hud._fire_update_drag(Vector2(54 + 35, 54 + 35))          # درگ ۳۵px پایین-راست
        world.fire_aim_vec = Vector2(0.6, 0.8)
        world.fire_hold = true
        world._auto_aim()
        await get_tree().process_frame
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png(out + "/v041_fire_down.png")

        # ---------- شات ۲: درگ رو به بالا — نشانه روی سقف زاویهٔ ۲۰° ----------
        hud._fire_update_drag(Vector2(54 + 24, 54 - 40))          # درگ بالا-راست
        world.fire_aim_vec = Vector2(0.45, -0.89)
        world._auto_aim()
        await get_tree().process_frame
        await RenderingServer.frame_post_draw
        img = get_viewport().get_texture().get_image()
        img.save_png(out + "/v041_fire_up.png")

        # ---------- شات ۳: کلید تنظیمات در میانهٔ انیمیشن ----------
        world.fire_aim_vec = Vector2.ZERO
        world.fire_hold = false
        hud._fire_release()
        world.hud.show_pause(true)
        world.hud._open_settings("pause")
        await get_tree().process_frame
        var toggles := []
        for n in world.hud.settings_overlay.find_children("*", "Control", true, false):
                if n.has_signal("toggled"):
                        toggles.append(n)
        if toggles.size() > 0:
                var sw: Control = toggles[0]
                sw._flip()          # شروع انیمیشن ۰٫۱۴ ثانیه‌ای
                sw._tw.kill()       # نرخ فریمِ متغیرِ Xvfb — میانهٔ انیمیشن قطعی رندر می‌شود
                sw._set_knob_x(28.0)
                sw._set_blend(0.5)
                await get_tree().process_frame
                await RenderingServer.frame_post_draw
                img = get_viewport().get_texture().get_image()
                img.save_png(out + "/v041_toggle_mid.png")
                print("[V041Shot] toggle mid-anim knob=", sw._knob_x,
                        " target=", sw._target_x(), " blend=", sw._blend)
        print("[V041Shot] saved to ", out)
        get_tree().quit(0)
