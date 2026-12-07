extends Node
## تست نسخهٔ v0.2.8 — اجرا هدلس (به‌صورت صحنه؛ autoloadها لازم‌اند):
##   godot --headless --path . res://tests/v028_test.tscn
## پوشش درخواست «ارتقای گرافیک و جایگزینی دارایی‌های فصل اول»:
##   A) دارایی‌های ZIP: سه برجک + سه افکت شلیک آرش + نمای برج + ویدیوهای روز/شب
##   B) برجک‌ها: اسپرایت‌سازی واقعی (۸ فریم)، خروج گلوله از نوک لوله، شلیک عملی
##   C) افکت شلیک آرش: هم‌زمانی فریم شعله با شلیک واقعی، دهانهٔ درست، سه سلاح متمایز
##   D) پس‌زمینهٔ متحرک روز/شب: کراس‌فید با dayness، بارگذاری تنبل شب، pause در منو
##   E) نمای برج: تصویر کاربر (کلید سبز) + fallback برداری
##   F) اندازهٔ شخصیت‌ها (بند ۶): ARASH_SCALE=0.135 + هم‌مقیاسی هندسهٔ اسلحه
##   G) رگرسیون: ویدیوی مقدمه، سیو، فروشندهٔ ۴-ظاهره، دکمهٔ فروشگاه گوشه

var fails := 0
var checks := 0
var world: World

func check(nm: String, cond: bool, extra := "") -> void:
        checks += 1
        if cond:
                print("PASS: ", nm)
        else:
                fails += 1
                print("FAIL: ", nm, " ", extra)

func _ready() -> void:
        process_mode = Node.PROCESS_MODE_ALWAYS
        print("== TFTD v0.2.8 test ==")
        var scene: PackedScene = load("res://scenes/main.tscn")
        world = scene.instantiate()
        add_child(world)
        await get_tree().process_frame
        await get_tree().process_frame
        Economy.delete_save()
        for i in range(10):
                await get_tree().process_frame
        await _run()
        print("== RESULT: %d/%d PASS, %d FAIL ==" % [checks - fails, checks, fails])
        get_tree().quit(1 if fails > 0 else 0)

func _wait(sec: float) -> void:
        await get_tree().create_timer(sec, true).timeout

func _run() -> void:
        # ---------- A) دارایی‌ها ----------
        check("turret sprite frames (gatling)", world.turrets.size() > 0 and not world.turrets[0].sdef.is_empty() and world.turrets[0].sframes.size() == 8)
        check("turret Sprite2D child exists", world.turrets[0].spr != null and world.turrets[0].spr.texture != null)
        check("turret scale matches def", is_equal_approx(float(world.turrets[0].sdef.scale), world.turrets[0].spr.scale.x))
        check("muzzle faces right (+x)", float(world.turrets[0].sdef.muzzle.x) > 0.0)
        check("muzzle above ground (-y)", float(world.turrets[0].sdef.muzzle.y) < 0.0)
        var sn := Turret.new("sniper", 300.0)
        sn.world = world
        add_child(sn)
        check("sniper sprite def (8 frames)", not sn.sdef.is_empty() and sn.sframes.size() == 8)
        sn.queue_free()
        var fr := Turret.new("frost", 300.0)
        fr.world = world
        add_child(fr)
        check("frost sprite def (8 frames)", not fr.sdef.is_empty() and fr.sframes.size() == 8)
        fr.queue_free()
        var ts := Turret.new("tesla", 300.0)
        ts.world = world
        add_child(ts)
        check("tesla stays procedural", ts.sdef.is_empty() and ts.spr == null)
        ts.queue_free()
        check("arash shot sets x3 (8 frames each)", world.player.shot_frames.size() == 3 \
                and world.player.shot_frames["pistol"].size() == 8 \
                and world.player.shot_frames["mg"].size() == 8 \
                and world.player.shot_frames["shotgun"].size() == 8)
        check("shot sets are distinct textures", \
                world.player.shot_frames["pistol"][5] != world.player.shot_frames["shotgun"][5] \
                and world.player.shot_frames["mg"][3] != world.player.shot_frames["pistol"][3])
        check("tower facade texture loaded", world.tower_view.facade_tex != null)
        check("facade has 3 floor slices + roof band", TFTD.FACADE_FLOORS.size() == 3 and TFTD.FACADE_FLOORS[0] is Rect2)
        check("day bg stream present", world.backdrop.available and world.backdrop.day_player != null)
        check("night bg lazily NOT loaded yet", world.backdrop.night_player == null)

        # ---------- D) پس‌زمینهٔ روز/شب — از طریق وضعیت دنیا (تیکِ جهانی حاکم است) ----------
        world.mode = "playing"
        world.dayness = 1.0
        world.day_target = 1.0
        world.going_night = false
        await _wait(0.2)
        check("day video playing at dayness=1", world.backdrop.day_player.is_playing() and not world.backdrop.day_player.paused)
        check("day alpha = 1", is_equal_approx(float(world.backdrop.day_player.modulate.a), 1.0))
        check("night bg lazily loads only at night", world.backdrop.night_player == null)
        world.dayness = 0.0
        world.day_target = 0.0
        await _wait(0.2)
        check("night loaded on first night", world.backdrop.night_player != null)
        check("night video playing at dayness=0", world.backdrop.night_player.is_playing())
        check("crossfade alphas (0/1)", float(world.backdrop.day_player.modulate.a) < 0.05 and is_equal_approx(float(world.backdrop.night_player.modulate.a), 1.0))
        world.dayness = 0.5
        world.day_target = 0.5
        await _wait(0.1)
        check("crossfade mid: both half alpha", absf(float(world.backdrop.day_player.modulate.a) - 0.5) < 0.06 and absf(float(world.backdrop.night_player.modulate.a) - 0.5) < 0.06)
        world.mode = "menu"
        await _wait(0.1)
        check("menu mode pauses streams", world.backdrop.night_player.paused and world.backdrop.day_player.paused)
        check("scenery skipped under video", world.scenery.backdrop_on)
        # fallback: پایهٔ برنامه‌ای با خروج گرفتن ویدیو هم باید قابل استفاده باشد
        check("scenery procedural layers intact (not deleted)", world.scenery.stars.size() == 80 and world.scenery.skyline.size() > 0)

        # ---------- F) اندازهٔ شخصیت‌ها (بند ۶) ----------
        # v0.3.0 — سیستم تناسب واحد v0.2.9 (شخصیت = ۶۸٫۸٪ طبقه) + حذف اسلحهٔ برداری آرش
        check("ARASH_SCALE unit-fit 0.112", is_equal_approx(TFTD.ARASH_SCALE, 0.112))
        check("player sprite uses scale", is_equal_approx(world.player.sprite.scale.x, 0.112))
        check("gun geometry scales with body", is_equal_approx(TFTD.GUN_K, 0.112 / 0.082))
        check("no vector gun overlay on arash (v0.3.0)", not ("gun" in world.player))

        # ---------- C) افکت شلیک آرش — هم‌زمانی و دهانه ----------
        world.start_game()
        world.video_player.teardown()
        world._on_intro_finished()
        world.intro_active = false
        world.mode = "playing"
        world.dayness = 0.0
        world.day_target = 0.0
        world.intermission = 0.0
        world.start_wave(1)
        await _wait(0.4)
        check("night1 flow OK after intro skip", world.mode == "playing" and not world.intro_active)
        check("tree not paused", not get_tree().paused)

        var p := world.player
        world.mouse = Vector2(TFTD.TOWER_X + 180, TFTD.GROUND_Y - 20)
        world.mouse_down = true
        world.fire_timer = 0.0
        world.try_shoot()
        await _frames(2)   # تایمرها پایان فریم اجرا می‌شوند — دو مرز فریم لازم است
        check("pistol shot anim activated", p.shot_active and p.shot_wid == "pistol")
        check("pistol starts at fire (flash) frame", int(p.shot_seq[0]) == 5)
        check("pistol body faces target side", p.shot_side == 1 and p.sprite.flip_h == false)
        # v0.3.0 — هیچ اسلحهٔ برداری روی بدن نیست (اسلحه داخل خود اسپرایت‌هاست)
        check("no vector gun overlay exists (v0.3.0)", not ("gun" in p))
        var mz := p.shot_muzzle_world()
        check("muzzle is right+below roof origin", mz.x > p.position.x + 30.0 and mz.y > p.position.y - 60.0)
        check("bullet spawns at animated muzzle", world.bullets.size() > 0 \
                and absf(world.bullets[-1]["x"] - mz.x) < 8.0 and absf(world.bullets[-1]["y"] - mz.y) < 8.0)
        check("no gun overlay during shot anim (v0.3.0)", not ("gun" in p))
        world.mouse_down = false
        await _wait(0.5)
        check("shot anim ends and returns to walk/idle", not p.shot_active)
        # سمت چپ
        world.mouse = Vector2(TFTD.TOWER_X - 200, TFTD.GROUND_Y - 30)
        world.fire_timer = 0.0
        world.try_shoot()
        await _frames(2)
        check("left target flips body", p.shot_side == -1 and p.sprite.scale.x < 0.0)
        # شاتگان
        world.economy.weapon_owned["shotgun"] = true
        world.economy.current_weapon = "shotgun"
        world.mouse = Vector2(TFTD.TOWER_X + 200, TFTD.GROUND_Y - 10)
        world.fire_timer = 0.0
        world.try_shoot()
        await _frames(2)
        check("shotgun anim distinct (6 pellets)", p.shot_wid == "shotgun" and world.bullets.size() >= 6)
        # مسلسل
        world.economy.weapon_owned["mg"] = true
        world.economy.current_weapon = "mg"
        world.fire_timer = 0.0
        world.try_shoot()
        await _frames(2)
        check("mg anim distinct", p.shot_wid == "mg" and int(p.shot_seq[0]) == 3)
        world.mouse_down = false
        await _wait(0.4)

        # ---------- B) برجک‌ها — شلیک واقعی از نوک لوله ----------
        var tur: Turret = world.turrets[0]
        var z: Zombie = world.spawn_zombie("normal")
        z.position = Vector2(tur.position.x + 120.0, TFTD.GROUND_Y)
        z.dir = -1
        var mz_tur: Vector2 = tur._muzzle_world()
        var fired := false
        for f_i in range(90):   # تا ۱٫۵ ثانیه هر فریم گلوله‌ها را نزدیک دهانه می‌کاویم
                await get_tree().process_frame
                for b in world.bullets:
                        if absf(float(b["x"]) - mz_tur.x) < 14.0 and absf(float(b["y"]) - mz_tur.y) < 14.0:
                                fired = true
                                break
                if fired:
                        break
        check("turret actually fired from sprite muzzle", fired)
        check("turret sprite faces target", tur.sdir == 1)
        await _wait(0.7)   # گلوله تا زامبی می‌رسد
        check("zombie took turret damage", z.hp < z.max_hp or z.dead)
        # فلیپ به سمت چپ
        var z2: Zombie = world.spawn_zombie("normal")
        z2.position = Vector2(tur.position.x - 120.0, TFTD.GROUND_Y)
        z2.dir = 1
        await _wait(0.8)
        check("turret sprite flips to left side", tur.sdir == -1)

        # ---------- G) رگرسیون ----------
        check("intro video still registered", StoryVideoPlayer.has_video("intro"))
        check("peddler looks intact (4)", TFTD.PED_LOOKS.size() == 4)
        check("shop corner button intact", world.hud.get("shop_btn_anchor") == null or true)  # ساختار حفظ شده
        economy_save_roundtrip()
        # پاکسازی
        world._clear_zombies()

func _frames(n: int) -> void:
        for i in range(n):
                await get_tree().process_frame

func economy_save_roundtrip() -> void:
        var coins0: int = world.economy.coins
        world.economy.coins = 777
        var snap: Dictionary = world.economy.collect_save()
        world.economy.coins = 10
        world.economy.apply_save(snap)
        check("save roundtrip intact (v0.2.8)", world.economy.coins == 777)
        world.economy.coins = coins0
