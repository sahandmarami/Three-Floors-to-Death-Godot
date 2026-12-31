extends Node
## پروب v0.4.5 — حذف کامل دیالوگ‌های قدیمی:
##   ۱) اینترو: هیچ خط دیالوگ قدیمی ندارد و صحنه‌ها با زمان‌بندی خودشان جلو می‌روند
##   ۲) سینمایی باخت: بدون زیرنویس DF_CAPS — فقط بصری
##   ۳) پایان فصل: بدون سه خط t30 — فقط پیام اعلان + بیت فرار
##   ۴) زیرنویس قدیمی/بلیپ/کلیپ‌های قدیمی: از سیستم حذف شده‌اند
## اجرا: godot --headless --path . res://tests/v045_probe.tscn

var checks := 0
var fails := 0

func check(name: String, ok: bool, extra := "") -> void:
        checks += 1
        if not ok:
                fails += 1
        print(("PASS: " if ok else "FAIL: ") + name + ((" | " + extra) if extra != "" else ""))

func _ready() -> void:
        # ---------- ۱) ساختار اینترو — بدون دیالوگ قدیمی ----------
        check("intro scenes = 4", IntroCine.SCENES.size() == 4)
        var any_lines := false
        for S in IntroCine.SCENES:
                if "lines" in S:
                        any_lines = true
        check("intro has NO old dialogue lines", not any_lines)
        var durs := 0.0
        for S in IntroCine.SCENES:
                durs += float(S.dur)
        check("intro total duration kept (60s)", is_equal_approx(durs, 60.0), str(durs))
        check("intro titles kept (scene1+4)",
                not (IntroCine.SCENES[0].title as Array).is_empty()
                and not (IntroCine.SCENES[3].title as Array).is_empty())

        # ---------- پیشروی واقعی اینترو (زمان‌بندی dur) ----------
        var world_scene: PackedScene = load("res://scenes/main.tscn")
        var world = world_scene.instantiate()
        add_child(world)
        await get_tree().process_frame
        world.story.suppress = true           # دیالوگ CSV در این پروب خاموش
        GameConfig.night_hint_shown = true
        Economy.delete_save()
        world.start_game()
        var guard := 0
        while world.mode != "intro" and guard < 90:
                await get_tree().process_frame
                guard += 1
        check("intro mode reached", world.mode == "intro")
        # مسیر ویدیوی اینترو (کاربر) یا مسیر برداری — هر دو بدون دیالوگ قدیمی
        var intro: IntroCine = null
        for c in world.get_children():
                if c is IntroCine:
                        intro = c
        var video_path := intro == null and StoryVideoPlayer.has_video("intro")
        check("intro path is video or vector", video_path or intro != null)
        # هیچ زیرنویس/دیالوگی از اینترو نمی‌آید — نوار دیالوگ نباید روشن شود
        var bar_seen := false
        guard = 0
        while world.mode == "intro" and guard < 60 * 3:
                if world.hud.dialogue_bar_visible():
                        bar_seen = true
                if intro != null and is_instance_valid(intro) and not intro.ended:
                        intro.t += 0.2   # شتاب‌سازی مسیر برداری — هر فریم ۰٫۲ ثانیه جلو
                await get_tree().process_frame
                guard += 1
        check("no dialogue bar during intro (no old dialogues)", not bar_seen)
        # پایان سریع اینترو — مسیر ویدیو: فینیش فوری؛ مسیر برداری تا اتمام accel شده
        guard = 0
        while world.mode == "intro" and guard < 60 * 75:
                if world.video_player.visible:
                        world.video_player._finish_now(true)
                if intro != null and is_instance_valid(intro) and not intro.ended:
                        intro.t += 0.25
                await get_tree().process_frame
                guard += 1
        check("intro finished cleanly (no hang)", world.mode != "intro", world.mode)
        check("after intro → intermission", world.mode == "intermission", world.mode)
        world.video_player.teardown()
        await get_tree().process_frame

        # ---------- ۲) سینمایی باخت — بدون زیرنویس ----------
        world.mode = "playing"
        world._game_over()
        await get_tree().process_frame
        check("defeat cine started", world.mode == "defeatcine")
        var cine: DefeatCine = world.cine
        check("defeat cine exists", cine != null)
        check("defeat has NO DF_CAPS captions", not ("DF_CAPS" in cine))
        if cine != null:
                cine.t = float(DefeatCine.DF_T.end) - 0.05
                guard = 0
                while world.mode == "defeatcine" and guard < 240:
                        await get_tree().process_frame
                        guard += 1
                check("defeat cine ends clean", world.mode != "defeatcine")

        # ---------- ۳) پایان فصل — بدون سه خط t30 ----------
        world.mode = "playing"
        world.wave = 6
        world._chapter1_end()
        await get_tree().process_frame
        check("chapter end runs (announce + escape beat)", world.mode == "chapter_end")
        check("no old dialogue queue at chapter end",
                world.story._queue.is_empty() and not world.story.busy())
        check("announce visible (UI — نه دیالوگ)", world.hud.ann_big != null
                and world.hud.ann_big.visible and world.hud.ann_big.text != "")

        # ---------- ۴) حذف سیستم‌های قدیمی ----------
        check("world has no subs layer", not ("subs" in world))
        check("gate has no subs link", not ("subs" in world.gate))
        check("audio has no VOICE_CLIPS", not ("VOICE_CLIPS" in world.audio))
        check("audio has no blip/speak", not world.audio.has_method("speak")
                and not world.audio.has_method("blip"))
        check("audio keeps dialogue player", world.audio.has_method("dialogue_play")
                and world.audio.dialogue_voice_player != null)
        check("defs has no ARSHAN_BARKS", not ("ARSHAN_BARKS" in TFTD))
        check("defs has no SUB_* consts", not ("SUB_MAX_W" in TFTD) and not ("SUB_MIN_DUR" in TFTD))
        check("story has no legacy DLG/CH_END", not ("DLG" in world.story) and not ("CH_END" in world.story))
        check("shop has no bubble", not ("bubble" in world.shop))
        check("arshan has no bark signal", not world.arshan.has_signal("bark_requested"))
        check("only new dialogues: 102 lines", DialogueData.LINES.size() == 102)

        print("V045-RESULT: checks=%d fails=%d" % [checks, fails])
        print("V045-TEST-PASSED" if fails == 0 else "V045-TEST-FAILED")
        get_tree().quit(0 if fails == 0 else 1)
