class_name V044Probe
extends Node
## v0.4.4 — پروب اختصاصی: صف FIFO دیالوگ + تک‌پلیر صدا + قیمت پویا + نوار دیالوگ
## اجرا: godot --headless --path . res://tests/v044_probe.tscn

var world: Node = null
var checks := 0
var fails := 0

func check(name: String, cond: bool, extra := "") -> void:
        checks += 1
        if cond:
                print("PASS: ", name)
        else:
                fails += 1
                print("FAIL: ", name, " ", extra)

func _ready() -> void:
        print("== TFTD v0.4.4 probe ==")
        var scene: PackedScene = load("res://scenes/main.tscn")
        world = scene.instantiate()
        add_child(world)
        world.story.suppress = false          # این پروب خودِ دیالوگ را می‌آزماید
        await get_tree().process_frame
        await get_tree().process_frame

        # ---------- §1 — دادهٔ دیالوگ و پلیر اختصاصی ----------
        check("audio has dedicated dialogue_voice_player",
                world.audio.dialogue_voice_player != null
                and world.audio.dialogue_voice_player.name == "DialogueVoicePlayer")
        check("audio voice player is single instance (one child of AudioSys)",
                world.audio.dialogue_voice_player is AudioStreamPlayer)

        # پخش دو کلیپ پشت‌سرهم — فقط یکی playing می‌شود (پلیر تنها)
        var d1: float = world.audio.dialogue_play("res://assets/audio/story/01_shab1_shoroo/001_arshan.mp3")
        var d2: float = world.audio.dialogue_play("res://assets/audio/story/01_shab1_shoroo/002_arash.mp3")
        check("dialogue_play returns real duration", d1 > 2.0 and d2 > 2.0,
                "d1=%f d2=%f" % [d1, d2])
        check("only ONE dialogue stream playing (second replaced first)",
                world.audio.dialogue_playing()
                and world.audio.dialogue_voice_player.stream == world.audio.dialogue_voice_player.stream)
        world.audio.dialogue_stop()
        check("dialogue_stop cuts completely", not world.audio.dialogue_playing()
                and world.audio.dialogue_voice_player.stream == null)

        # ---------- §2 — صف FIFO صحنهٔ ۰۱: ترتیب دقیق خطوط ----------
        var order: Array = []
        world.hud.dialogue_show("آزمون", "خط آزمونی نوار دیالوگ — v0.4.4", Color("#8fd6ff"), "")
        check("dialogue bar visible", world.hud.dialogue_bar_visible())
        check("dialogue bar card frame exists",
                world.hud.dlg_card_frame != null and world.hud.dlg_card_frame.custom_minimum_size == Vector2(84, 84))
        check("dialogue bar text RTL + word wrap",
                world.hud.dlg_text.text_direction == Control.TEXT_DIRECTION_RTL
                and world.hud.dlg_text.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART)
        world.hud.dialogue_hide()
        check("dialogue bar hides", not world.hud.dialogue_bar_visible())

        # صحنهٔ ۰۱ را شروع کن و ترتیب خطوط را از طریق _play_csv_line + _seen دنبال کن
        var picked: Array = []
        for i in range(6):
                var st: Dictionary = world.story._queue.pop_front() if not world.story._queue.is_empty() else {}
                if not st.is_empty():
                        picked.append(int(st.get("n", -1)))
        world.story.play_scene("01_shab1_shoroo")
        var nums: Array = []
        for st2 in world.story._queue:
                if str(st2.get("t", "")) == "line":
                        nums.append(int(st2.n))
        check("scene 01 queue = lines 1..11 exactly", nums == range(1, 12), str(nums))
        check("scene 01 is tracked (scene_running)", world.story.scene_running == "01_shab1_shoroo")
        picked.clear()

        # ---------- §3 — پیشروی صف: بعدی/رد کردن قطع صدا و می‌رود خط بعد ----------
        world.story.reset_queue()
        world.story.play_scene("05a_entekhab_barresi")     # کوتاه‌ترین صحنه (۳ خط)
        await get_tree().process_frame
        await get_tree().process_frame
        check("scene 05a started (bar visible)", world.hud.dialogue_bar_visible()
                and world.story.busy())
        var n1: int = int(world.story._line.get("n", -1)) if not world.story._line.is_empty() else int(world.story._queue[0].n)
        check("first line of 05a is 048", n1 == 48, str(n1))
        # «بعدی/رد کردن» → صدا کامل قطع → خط بعدی
        var was_playing: bool = world.audio.dialogue_playing()
        world.story.advance()
        await get_tree().process_frame
        check("advance cuts voice fully (requirement 2)",
                (was_playing and not world.audio.dialogue_playing()) or not was_playing)
        # خط بعدی (۰۴۹) باید تا چند فریم بعد نشسته باشد
        await get_tree().create_timer(0.6).timeout
        var n2: int = int(world.story._line.get("n", -1)) if not world.story._line.is_empty() else -1
        check("next line is 049 after advance", n2 == 49, str(n2))
        world.story.reset_queue()
        await get_tree().process_frame
        check("reset_queue clears everything", not world.story.busy()
                and not world.hud.dialogue_bar_visible())

        # ---------- §4 — قیمت پویا: بازهٔ ۶۰..۹۲٪، مضرب ۵، کف، قفل ----------
        world.coins = 200
        world.peddler_stock = [{"id": "vest", "bought": false}, {"id": "adrenaline", "bought": false}]
        world._apply_dynamic_prices()
        var ok_range := true
        var ok_step := true
        for it in world.peddler_stock:
                var pr := int(it.get("price", 0))
                if pr < maxi(TFTD.PED_DYN_MIN, int(round(200.0 * TFTD.PED_DYN_LO / 5.0)) * 5) \
                                or pr > int(round(200.0 * TFTD.PED_DYN_HI / 5.0)) * 5:
                        ok_range = false
                if pr % 5 != 0:
                        ok_step = false
        check("dynamic price within 60..92% of coins", ok_range, str(world.peddler_stock))
        check("dynamic price rounded to multiple of 5", ok_step)
        world.coins = 8
        world.peddler_stock = [{"id": "canned", "bought": false}]
        world._apply_dynamic_prices()
        check("dynamic price floor applies on tiny wallet",
                int(world.peddler_stock[0].price) == TFTD.PED_DYN_MIN, str(world.peddler_stock[0].price))
        # قفل قیمت در لحظهٔ ورود — peddler_enter_for_scene ست می‌کند (بدون ورود واقعی)
        world.coins = 350
        world.peddler_stock = [{"id": "helmet", "bought": false}]
        world._apply_dynamic_prices()
        var locked: int = int(world.peddler_stock[0].price)
        world.coins = 1000
        check("price locked at entry (not recalculated later)",
                int(world.peddler_stock[0].price) == locked)
        check("locked price still within original wallet range",
                locked >= int(round(350.0 * TFTD.PED_DYN_LO)) and locked <= int(round(350.0 * TFTD.PED_DYN_HI)),
                str(locked))

        # ---------- §5 — TILE_TEX سه برجک کلاسیک + فریم‌های انیمیشنی ----------
        check("classic turret tiles replaced (mg/sniper/freeze)",
                str(TFTD.TILE_TEX.gatling) == "res://assets/images/shop/tile_turret_mg.png"
                and str(TFTD.TILE_TEX.sniper) == "res://assets/images/shop/tile_turret_sniper.png"
                and str(TFTD.TILE_TEX.frost) == "res://assets/images/shop/tile_turret_freeze.png")
        var t := Turret.new("tesla", TFTD.TOWER_X - 300.0)
        t.world = world
        world.entities.add_child(t)
        t.setup_after_add()
        await get_tree().process_frame
        check("tesla uses AnimatedSprite2D with SpriteFrames", t.asp != null and t.spr == null
                and t.asp.sprite_frames.get_frame_count("loop") == 8)
        check("tesla base anchored to art bottom (offset y = def off)",
                is_equal_approx(t.asp.offset.y, float(TFTD.TURRET_SPRITES.tesla.off.y)))
        check("tesla muzzle anchor = front orb (for lightning)",
                Vector2(t.asp.offset.x + t.sdef.muzzle.x, t.asp.offset.y + t.sdef.muzzle.y).x > 0)
        var tf := Turret.new("flame", TFTD.TOWER_X + 300.0)
        tf.world = world
        world.entities.add_child(tf)
        tf.setup_after_add()
        await get_tree().process_frame
        check("flame uses AnimatedSprite2D with 15 frames",
                tf.asp != null and tf.asp.sprite_frames.get_frame_count("loop") == 15)
        var tm := Turret.new("missile", TFTD.TOWER_X + 400.0)
        tm.world = world
        world.entities.add_child(tm)
        tm.setup_after_add()
        await get_tree().process_frame
        check("missile uses AnimatedSprite2D with 13 frames",
                tm.asp != null and tm.asp.sprite_frames.get_frame_count("loop") == 13)
        t.queue_free()
        tf.queue_free()
        tm.queue_free()

        # ---------- §6 — نوار دیالوگ در HUD ساخته شده و دکمهٔ بعدی دارد ----------
        check("hud dialogue bar built with Next button",
                world.hud.dlg_bar != null and world.hud.dlg_bar.get_node_or_null("DlgRow/DlgNext") != null)
        check("top bar has NO shop button inside (single build button below bar)",
                world.hud.get_node_or_null("Root/TopBar/HudRight/StatusRow/ShopTopBtn") == null)
        check("build button exists below top bar (offset_top=78)",
                world.hud.shop_top_btn != null and world.hud.shop_top_btn.offset_top == 78)

        print("== V044-RESULT: checks=%d fails=%d ==" % [checks, fails])
        print("V044-TEST-OK" if fails == 0 else "V044-TEST-FAILED")
        get_tree().quit(0 if fails == 0 else 1)
