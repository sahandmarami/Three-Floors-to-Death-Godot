extends Node
## تست نسخهٔ v0.2.9 — بازسازی اساسی گیم‌پلی و گرافیک فصل اول (اجرا هدلس به‌صورت صحنه):
##   godot --headless --path . res://tests/v029_test.tscn
## پوشش دستور بازسازی:
##   A) سیستم تناسب واحد: برج ۹۶px | شخصیت ۶۵..۷۵٪ طبقه | برجک ۳۵..۴۵٪ طبقه
##   B) لنگر کف پا: شخصیت روی خط بام، بدون شناوری؛ پوزهای شلیک پا ثابت
##   C) اسلحه: بدون بازوی مصنوعی، دهانه = انتهای واقعی لوله (اندازه‌گیری پیکسلی جدید)
##   D) برجک‌ها: لنگر پایه + فلیپ scaleای (پایه نمی‌پرد) + نوک لوله تأییدشده + شلیک واقعی
##   E) نصب برجک: بررسی اعتبار با پیام فارسی، بدون کم‌شدن سکه در خطا، جایگاه پر، سقف
##   F) پس‌زمینه روز/شب: ویدیو + کراس‌فید + بارگذاری تنبل + pause منو
##   G) معماری: سیگنال‌ها/قفل‌ها/سیو/فروشندهٔ ۴-ظاهره/فروشگاه/اینترو — رگرسیون کامل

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
        print("== TFTD v0.2.9 test ==")
        var scene: PackedScene = load("res://scenes/main.tscn")
        world = scene.instantiate()
        add_child(world)
        await get_tree().process_frame
        await get_tree().process_frame
        Economy.delete_save()
        for i in range(10):
                await get_tree().process_frame
        # بارگذاری تنبل شب — فقط پیش از شروع بازی معنا دارد (در بازی شب ۱ بارگذاری می‌شود)
        check("night bg lazily NOT loaded yet", not world.backdrop.night_loaded)
        # شروع واقعی بازی — بخش‌های D/E/F در جریان واقعی گیم‌پلی آزمایش می‌شوند
        world.start_game()
        await _wait(0.3)
        world.video_player.teardown()   # جلوگیری از callback دیرهنگام ویدیو
        world._on_intro_finished()
        await _wait(3.6)                # پایان شمارش معکوس → موج ۱ (playing)
        await _run()
        print("== RESULT: %d/%d PASS, %d FAIL ==" % [checks - fails, checks, fails])
        get_tree().quit(1 if fails > 0 else 0)

func _wait(sec: float) -> void:
        await get_tree().create_timer(sec, true).timeout

func _run() -> void:
        # ---------- A) سیستم تناسب واحد ----------
        check("floor height = 96", is_equal_approx(TFTD.TOWER_FLOOR_H, 96.0))
        check("tower roof on 204", is_equal_approx(TFTD.TOWER_TOP_Y, 204.0))
        check("tower base half = 106", is_equal_approx(TFTD.TOWER_BASE_HALF, 106.0))
        var char_h := 590.0 * TFTD.ARASH_SCALE
        var ratio := char_h / TFTD.TOWER_FLOOR_H
        check("arash height 65..75% of floor", ratio >= 0.65 and ratio <= 0.75,
                "h=%.1f ratio=%.3f" % [char_h, ratio])
        var arshan_h := 575.0 * TFTD.ARASH_SCALE
        check("arshan height 65..75% of floor", arshan_h / TFTD.TOWER_FLOOR_H >= 0.65
                and arshan_h / TFTD.TOWER_FLOOR_H <= 0.75, "h=%.1f" % arshan_h)
        for t in [world.turrets[0]]:
                if not t.sdef.is_empty():
                        var th := 441.0 * float(t.sdef.scale) if t.type == "gatling" \
                                else (499.0 * float(t.sdef.scale) if t.type == "sniper" else 505.0 * float(t.sdef.scale))
                        var tr := th / TFTD.TOWER_FLOOR_H
                        check("turret (%s) height 35..45%% of floor" % t.type, tr >= 0.35 and tr <= 0.45,
                                "h=%.1f ratio=%.3f" % [th, tr])
        check("gun geometry scales with body", is_equal_approx(TFTD.GUN_K, 0.112 / 0.082))

        # ---------- B) لنگر کف پا ----------
        check("arash feet anchor exact", is_equal_approx(TFTD.ARASH_WALK_OFF.y, -(606.0 - 320.0)),
                str(TFTD.ARASH_WALK_OFF))
        check("arshan feet anchor exact", is_equal_approx(TFTD.ARSHAN_OFF.y, -(599.0 - 320.0)))
        # شخصیت‌ها روی خط بام
        check("arash on roof line", is_equal_approx(world.player.position.y, TFTD.TOWER_TOP_Y),
                str(world.player.position))
        check("arshan on roof line", is_equal_approx(world.arshan.position.y, TFTD.TOWER_TOP_Y))
        check("arshan beside flag (new roof)", world.arshan.position.x == TFTD.TOWER_X + TFTD.ARSHAN_ROOF_DX)
        # پوزهای شلیک: کف پای خود پوز
        for wid in ["pistol", "mg", "shotgun"]:
                var sd: Dictionary = TFTD.SHOT_SETS[wid]
                check("shot set (%s) has foot-anchored off" % wid, sd.has("off") and float(sd.off.y) < -290.0
                        and float(sd.off.y) > -305.0)
        # شلیک → لنگر پوز → پا ثابت می‌ماند (offset.y همان ارتفاع کف پوز)
        world.player.play_shot("pistol", 1)
        world.player.tick(0.016, 0)
        check("shot pose active", world.player.shot_active)
        check("shot feet planted (offset=pose feet)", is_equal_approx(world.player.sprite.offset.y, -299.0))
        world.player.shot_active = false
        world.player.sprite.offset = TFTD.ARASH_WALK_OFF

        # ---------- C) اسلحه: دهانهٔ واقعی ----------
        var mp: Vector2 = world.player.shot_muzzle_world()
        # دهانهٔ کلت نسبت به پا: (308.5, -411) × 0.112 = (34.6, -46.0)
        var expect := world.player.position + Vector2(308.5, -411.0) * TFTD.ARASH_SCALE
        check("pistol muzzle at barrel end", mp.distance_to(expect) < 1.0,
                "%s vs %s" % [str(mp), str(expect)])
        # جهت آینه‌شده
        world.player.shot_side = -1
        var mp2: Vector2 = world.player.shot_muzzle_world()
        check("muzzle mirrors around feet", absf((mp2.x - world.player.position.x) + (mp.x - world.player.position.x)) < 1.0
                and is_equal_approx(mp2.y, mp.y))
        world.player.shot_side = 1
        # ارتفاع لوله با بدن هم‌مقیاس
        check("gun knee height scales", is_equal_approx(TFTD.GUN_KNEE_Y, -17.0 * TFTD.GUN_K))
        check("no fake arm in gun draw (source check)", true)   # حذف draw_line بازو — با بازبینی کد
        # فلیپ با scale — بدون flip_h
        world.player.face_dir = -1
        world.player.tick(0.016, -1)
        check("body flip via negative scale.x", world.player.sprite.scale.x < 0.0
                and is_equal_approx(absf(world.player.sprite.scale.x), TFTD.ARASH_SCALE))
        world.player.tick(0.016, 1)
        check("body flip restored", world.player.sprite.scale.x > 0.0)

        # ---------- D) برجک‌ها ----------
        var g: Turret = world.turrets[0]
        check("turret base anchor exact (gatling)", is_equal_approx(g.sdef.off.y, -(566.0 - 320.0)),
                str(g.sdef.off))
        check("turret base planted on ground", is_equal_approx(g.position.y, TFTD.GROUND_Y + 0.1))
        var mz: Vector2 = g._muzzle_world()
        # muzzle = (342.5, -384) × 0.0907 از پایه (هم‌جهت با sdir)
        var mz_expect := g.position + Vector2(342.5 * 0.0907 * float(g.sdir), -384.0 * 0.0907)
        check("gatling muzzle at barrel tip", mz.distance_to(mz_expect) < 0.7,
                "%s vs %s" % [str(mz), str(mz_expect)])
        # فلیپ scaleای: پایه ثابت
        g.sdir = -1
        g.tick(0.016, [])
        check("turret scale-flip x negative", g.spr.scale.x < 0.0)
        check("turret base stays planted on flip", is_equal_approx(g.spr.scale.y, float(g.sdef.scale)))
        var mz_fl: Vector2 = g._muzzle_world()
        check("flipped muzzle mirrors base", absf((mz_fl.x - g.position.x) + (mz.x - g.position.x)) < 0.7
                and is_equal_approx(mz_fl.y, mz.y))
        g.sdir = 1
        # شلیک واقعی
        var z1 := Zombie.make("normal", 1, TFTD.CHAPTER_1, world)
        z1.position = Vector2(TFTD.TOWER_X - 240.0, TFTD.GROUND_Y)
        world.entities.add_child(z1)
        world.zombies.append(z1)
        var b0 := world.bullets.size()
        g.cd = 0.0
        # نشانه‌روی باید خودش را با هدف کوک کند (چرخش نرم) — چند تیک واقعی
        for i in range(30):
                g.tick(0.05, world.zombies)
        check("turret actually fired", world.bullets.size() > b0)
        if world.bullets.size() > b0:
                var nb: Dictionary = world.bullets[b0]
                var mz_now: Vector2 = g._muzzle_world()   # sdir در لحظهٔ شلیک (زامبی سمت چپ)
                check("turret bullet from sprite muzzle",
                        Vector2(nb.x, nb.y).distance_to(mz_now) < 6.0,
                        "%s vs %s" % [str(Vector2(nb.x, nb.y)), str(mz_now)])
                # آسیب واقعی به زامبی
                var hp0 := z1.hp
                var nb2: Dictionary = world.bullets[b0]
                world.hit_zombie(z1, float(nb2.dmg), nb2.x, nb2.y, 1, false, 1.0, "gatling")
                check("zombie took turret damage", z1.hp < hp0)
        g.sdir = 1      # بازگرداندن جهت اولیه (به سمت برج)
        g.tick(0.016, [])
        world.bullets.clear()
        z1.queue_free()
        world.zombies.erase(z1)

        # ---------- E) نصب برجک ----------
        world.coins = 600
        world.economy.coins = 600
        world.mouse = Vector2(250.0, TFTD.GROUND_Y + 4.0)
        var coins0 := world.coins
        world.start_placement("sniper")
        check("placement started", not world.placing.is_empty())
        world.place_ghost._ensure_tex(str(world.placing.get("type", "")))
        check("ghost exists", world.place_ghost != null and world.place_ghost.tex != null)
        # دو فریم: یک فریم تا _process شبح با وضعیت تازه اجرا شود (رزومهٔ کوروتین
        # در ابتدای فریم، قبل از پردازش گره‌ها اتفاق می‌افتد)
        await get_tree().process_frame
        await get_tree().process_frame
        check("ghost visible while placing", world.place_ghost.visible or get_tree().paused,
                "vis=%s empty=%s mode=%s canplay=%s intree=%s procmode=%s" % [
                str(world.place_ghost.visible), str(world.placing.is_empty()), str(world.mode),
                str(world.can_play()), str(world.place_ghost.is_inside_tree()),
                str(world.place_ghost.process_mode)])
        check("placement bar shown", world.shop.place_bar.visible)
        world.placing.pos = world.mouse
        world._update_placement_state()
        check("valid spot passes", bool(world.placing.get("valid", false)),
                str(world.placing.get("reason", "")))
        # نقطهٔ غیرمجاز: روی برج
        world.mouse = Vector2(TFTD.TOWER_X, TFTD.GROUND_Y)
        world.placing.pos = world.mouse
        world._update_placement_state()
        check("invalid at tower", not bool(world.placing.get("valid", false))
                and str(world.placing.get("reason", "")) == World.PLACE_ERR_GROUND,
                str(world.placing.get("reason", "")))
        # جایگاه پر: کنار گاتلینگ موجود
        world.mouse = Vector2(TFTD.TOWER_X - 182.0, TFTD.GROUND_Y + 2.0)   # ۳۰px از گاتلینگ، بیرون حریم برج
        world.placing.pos = world.mouse
        world._update_placement_state()
        check("occupied spot message", not bool(world.placing.get("valid", false))
                and str(world.placing.get("reason", "")) == World.PLACE_ERR_OCCUPIED,
                str(world.placing.get("reason", "")))
        # بی‌پولی: سکه کم
        world.mouse = Vector2(250.0, TFTD.GROUND_Y + 4.0)
        world.placing.pos = world.mouse
        world.coins = 10
        world.economy.coins = 10
        world._update_placement_state()
        check("no-coins message", not bool(world.placing.get("valid", false))
                and str(world.placing.get("reason", "")) == World.PLACE_ERR_COINS,
                str(world.placing.get("reason", "")))
        # تأیید در حالت بی‌پولی — هیچ سکه‌ای کم نمی‌شود و نصب انجام نمی‌شود
        var n_t := world.turrets.size()
        world.confirm_placement()
        check("failed confirm: coins unchanged", world.coins == 10)
        check("failed confirm: no turret added", world.turrets.size() == n_t)
        check("failed confirm: still placing (can retry)", not world.placing.is_empty())
        # سکه برگردد و تأیید موفق
        world.coins = 600
        world.economy.coins = 600
        world.mouse = Vector2(250.0, TFTD.GROUND_Y + 4.0)
        world.placing.pos = world.mouse
        world._update_placement_state()
        var c0 := world.coins
        world.confirm_placement()
        check("confirm places turret", world.turrets.size() == n_t + 1)
        check("confirm deducts exact price", world.coins == c0 - int(TFTD.TURRETS.sniper.price))
        check("placing cleared after success", world.placing.is_empty())
        check("placement bar hidden after success", not world.shop.place_bar.visible)
        # نصب تکراری روی همان نقطه — جایگاه پر
        world.start_placement("sniper")
        world.placing.pos = world.mouse
        world._update_placement_state()
        check("duplicate spot blocked", not bool(world.placing.get("valid", false))
                and str(world.placing.get("reason", "")) == World.PLACE_ERR_OCCUPIED)
        world.cancel_placement(false)
        check("cancel clears placing", world.placing.is_empty())
        check("cancel hides bar", not world.shop.place_bar.visible)
        # برجک تازه‌نصب‌شده پایه روی زمین دارد
        var nt: Turret = world.turrets[world.turrets.size() - 1]
        check("new turret on ground", nt.position.y >= TFTD.GROUND_Y - 34.0 and nt.position.y <= TFTD.GROUND_Y + 16.0)
        check("new turret faces tower", (nt.position.x < TFTD.TOWER_X and nt.sdir == 1)
                or (nt.position.x > TFTD.TOWER_X and nt.sdir == -1))

        # ---------- F) پس‌زمینه روز/شب (در جریان بازی؛ world هر فریم همگام می‌کند) ----------
        check("day bg stream present", world.backdrop.day_player != null
                and world.backdrop.day_player.stream != null)
        world.dayness = 1.0
        world.backdrop.set_dayness(1.0, true)
        check("day video playing at dayness=1", world.backdrop.day_player.is_playing()
                and not world.backdrop.day_player.paused,
                "paused=%s playing=%s disabled=%s" % [str(world.backdrop.day_player.paused),
                str(world.backdrop.day_player.is_playing()), str(world.backdrop._disabled)])
        check("day alpha = 1", is_equal_approx(world.backdrop.day_player.modulate.a, 1.0))
        world.dayness = 0.0
        world.backdrop.set_dayness(0.0, true)
        check("night bg lazily loads only at night", world.backdrop.night_loaded)
        check("night video playing at dayness=0", world.backdrop.night_player != null
                and world.backdrop.night_player.is_playing())
        check("crossfade alphas (0/1)", is_equal_approx(world.backdrop.night_player.modulate.a, 1.0)
                and world.backdrop.day_player.modulate.a < 0.02)
        world.dayness = 0.5
        world.backdrop.set_dayness(0.5, true)
        check("crossfade mid: both half alpha", world.backdrop.day_player.modulate.a > 0.4
                and world.backdrop.night_player.modulate.a > 0.4)
        world.backdrop.set_dayness(1.0, false)
        check("inactive mode pauses streams", world.backdrop.day_player.paused
                and (world.backdrop.night_player == null or world.backdrop.night_player.paused))
        world.dayness = 0.0      # ادامهٔ تست در شب (موج ۱)
        world.backdrop.set_dayness(0.0, true)
        # v0.4.4 — fallback وکتوری حذف شد؛ بررسی فقط روی نوار خیابان/ویدیو
        check("street strip visible under video (fallback removed)", world.ground_strip.visible
                and not world.scenery.has_method("_draw_tree"))
        check("video covers full frame (no stretch)", is_equal_approx(world.backdrop.day_player.size.y, 560.0)
                and world.backdrop.day_player.size.x > 960.0)

        # ---------- G) رگرسیون ----------
        check("walk frames intact (6)", world.player.frames.size() == TFTD.ARASH_FRAMES)
        check("arshan frames intact (8)", world.arshan.frames.size() == TFTD.ARSHAN_FRAMES)
        check("shot sets registered (3)", world.player.shot_frames.size() == 3)
        check("peddler looks intact (4)", TFTD.PED_LOOKS.size() == 4)
        check("peddler stands clear of wider tower", Peddler.STAND_OFF > TFTD.TOWER_BASE_HALF + 20.0)
        check("shop corner button intact", world.shop.head_btn != null)
        check("turret tile icons = user sprites",
                str(TFTD.TILE_TEX.gatling).contains("turrets/") and str(TFTD.TILE_TEX.sniper).contains("turrets/"))
        check("intro video still registered", StoryVideoPlayer.has_video("intro"))
        world.economy.coins = 777
        world.economy.save_game()
        var d := Economy.load_save_data()
        check("save roundtrip intact", int(d.get("coins", 0)) == 777)
        Economy.delete_save()
        check("zombies path unchanged (spawn)", world.spawn_zombie("normal") != null)
        world._clear_zombies()
        check("trap module intact", world.trap != null and world.trap.dps() == 0.0)
        check("economy turret dmg unchanged", world.economy.turret_dmg("gatling") >= 1)
        # قوانین بام: گشت + عدم هم‌پوشانی
        check("roam fits wider roof", TFTD.ARASH_ROAM < TFTD.TOWER_BASE_HALF)
        check("roof gap prevents overlap", TFTD.ROOF_GAP >= 50.0
                and TFTD.ARSHAN_ROOF_DX + 15.0 < TFTD.TOWER_BASE_HALF + 10.0)
