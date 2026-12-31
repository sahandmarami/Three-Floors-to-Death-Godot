extends Node
## شات v0.4.5 — مدرک تصویری حذف دیالوگ‌های قدیمی:
##   ۱) اینتروی برداری (fallback) — فقط تصویر و عنوان؛ هیچ زیرنویسی نیست
##   ۲) سینمایی باخت — فقط بصری؛ هیچ زیرنویس DF_CAPS نیست
## اجرا: DISPLAY=:99 godot --path . --rendering-method gl_compatibility res://tests/v045_shot.tscn

func _ready() -> void:
        var out := OS.get_environment("TFTD_PROBE_DIR")
        if out == "":
                out = "/tmp/probe45b"
        DirAccess.make_dir_recursive_absolute(out)
        var scene: PackedScene = load("res://scenes/main.tscn")
        var world = scene.instantiate()
        add_child(world)
        world.story.suppress = true          # دیالوگ CSV در این شات خاموش
        await get_tree().process_frame
        GameConfig.night_hint_shown = true
        Economy.delete_save()

        # ---------- ۱) اینتروی برداری — مسیر fallback ----------
        # manifest اینترو را موقتاً بی‌اثر می‌کنیم تا IntroCine برداری ساخته شود
        var mfile := "res://assets/videos/manifest.json"
        var m_backup := FileAccess.get_file_as_string(mfile)
        var mj: Dictionary = JSON.parse_string(m_backup) if m_backup != "" else {}
        if mj.has("intro"):
                (mj["intro"] as Dictionary)["file"] = "res://assets/videos/__missing__.oggv"
                (mj["intro"] as Dictionary)["files"] = []
                var fa := FileAccess.open(mfile, FileAccess.WRITE)
                fa.store_string(JSON.stringify(mj))
                fa.close()
                # مانیفست هر بار از نو خوانده می‌شود — کش ندارد
        world.start_game()
        var guard := 0
        while world.mode != "intro" and guard < 120:
                await get_tree().process_frame
                guard += 1
        var intro: IntroCine = null
        for c in world.get_children():
                if c is IntroCine:
                        intro = c
        if intro != null:
                intro.t = 4.0        # میانهٔ صحنهٔ ۱ — شهر + عنوان
                intro.fade = 0.0
                await get_tree().create_timer(0.25).timeout
                await RenderingServer.frame_post_draw
                var img := get_viewport().get_texture().get_image()
                img.save_png(out + "/v045_intro_vector_no_dialogue.png")
                # advance کامل صحنه‌ها تا پایان — بدون هنگ و بدون دیالوگ
                var guard2 := 0
                while is_instance_valid(intro) and not intro.ended and guard2 < 60 * 70:
                        intro.t += 0.25
                        await get_tree().process_frame
                        guard2 += 1
                print("[V045Shot] intro vector ended OK, mode=", world.mode)
        else:
                print("[V045Shot] WARN: vector intro not built — manifest?")
        # بازگردانی manifest
        if m_backup != "":
                var fb := FileAccess.open(mfile, FileAccess.WRITE)
                fb.store_string(m_backup)
                fb.close()
        world.video_player.teardown()
        world.intro_active = false
        world.mode = "intermission"
        world.paused = false
        world.events.reset_all()
        await get_tree().process_frame

        # ---------- ۲) سینمایی باخت — بدون زیرنویس ----------
        world.mode = "playing"
        world._game_over()
        await get_tree().process_frame
        var cine: DefeatCine = world.cine
        if cine != null:
                cine.t = 2.2          # لحظهٔ فرو ریختن طبقه — قبلاً زیرنویس داشت
                await get_tree().create_timer(0.2).timeout
                await RenderingServer.frame_post_draw
                var img2 := get_viewport().get_texture().get_image()
                img2.save_png(out + "/v045_defeat_cine_no_captions.png")
        print("[V045Shot] DONE → ", out)
        get_tree().quit(0)
