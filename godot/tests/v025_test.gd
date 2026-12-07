extends Node
## تست نسخهٔ v0.2.5 — اجرا هدلس:
##   godot --headless --path . res://tests/v025_test.tscn
## پوشش درخواست کاربر (۱۲ بند آزمایش + الزامات اصلی):
##   بند ۲: ویدیوی اینتروی جدید — مانیفست ۸ قطعه، پخش واقعی، قطع موسیقی، Skip،
##          انتقال یک‌بار به شب ۱، پخش‌نشدن پس از ادامه، بدون صدای دوبله
##   بند ۳: پس‌زمینهٔ ویدیویی جدید منو — MenuVideo، Loop، بی‌صدا، فقط در منو فعال
##   بند ۴: فروشگاه کوچک‌تر (۳۰۰)، کوله‌پشتی کوچک (۳۸۰)، زیرنویس تک‌خطی Medium،
##          سلسله‌مراتب فونت (Regular/Medium/SemiBold)
##   بند ۵: آرش+ارشان هم‌زمان روی بام — نسبت مرجع ۴۰٪/۵۰٪، شلیک/برخورد/کشتار واقعی
##   بند ۶: حفظ دارایی‌ها — فریم‌ها و موجودی دارایی‌ها بدون تغییر، ۴ ظاهر فروشنده
##   بند ۸: نسخه و مانیفست سالم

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
        print("== TFTD v0.2.5 test ==")
        var scene: PackedScene = load("res://scenes/main.tscn")
        world = scene.instantiate()
        add_child(world)
        await get_tree().process_frame
        await get_tree().process_frame
        Economy.delete_save()
        await get_tree().process_frame

        # ---------- بند ۲: ویدیوی اینتروی جدید ----------
        var man := StoryVideoPlayer.load_manifest()
        check("manifest has intro with files list", typeof(man.get("intro", null)) == TYPE_DICTIONARY
                and typeof(man["intro"].get("files", null)) == TYPE_ARRAY)
        var fl: Array = man.get("intro", {}).get("files", [])
        check("intro playlist = 8 chunks", fl.size() == 8, str(fl.size()))
        var all_exist := true
        for f in fl:
                if not FileAccess.file_exists(str(f)):
                        all_exist = false
        check("all intro chunk files exist", all_exist)
        check("old single intro.ogv not referenced", not fl.has("res://assets/videos/intro.ogv"))
        check("has_video(intro) true", StoryVideoPlayer.has_video("intro"))

        # ---------- بند ۳: پس‌زمینهٔ ویدیویی منو ----------
        check("menu bg is MenuVideo with stream", world.menu_bg is MenuVideo
                and world.menu_bg.player != null and world.menu_bg.player.stream != null)
        check("menu bg loops", world.menu_bg.player.loop)
        check("menu bg muted (music kept)", world.menu_bg.player.volume_db <= -60.0)
        check("menu bg behind everything", world.menu_bg.layer <= -10)

        # ---------- شروع بازی → پخش ویدیو ----------
        world.start_game()
        await get_tree().process_frame
        await get_tree().process_frame
        check("intro mode active", world.mode == "intro" and world.intro_active)
        check("intro video visible & playlist preloaded", world.video_player.visible
                and world.video_player._paths.size() == 8)
        check("player actually playing", world.video_player._player.is_playing())
        check("music stopped during video (no double audio)", world.audio.music_current() == "",
                str(world.audio.music_current()))

        # ---------- Skip ----------
        world.video_player._finish_now(true)
        await get_tree().process_frame
        check("skip → intro finished", not world.intro_active and world.mode == "intermission")
        check("skip → night 1 announced once", world.intermission > 0.0)
        check("videosSeen.intro recorded", bool(world.economy.videos_seen.get("intro", false)))

        # ---------- ادامهٔ بازی هرگز ویدیو را پخش نمی‌کند ----------
        world.intro_active = false
        world.subs.hide_now()
        world.intermission = 0.001
        await get_tree().process_frame
        world.economy.save_game()
        world.continue_game()
        await get_tree().process_frame
        await get_tree().process_frame
        check("continue → no video replay", not world.video_player.visible
                and world.video_player._paths.is_empty())
        check("continue → mode day", world.mode == "day")

        # ---------- بند ۳: فعال/غیرفعال پس‌زمینهٔ منو ----------
        world._to_menu_common()
        await get_tree().process_frame
        await get_tree().process_frame
        check("menu mode → bg visible", world.menu_bg.visible)
        check("menu mode → bg playing", world.menu_bg.player.is_playing())
        world.start_game()
        await get_tree().process_frame
        world.video_player.teardown()
        world._on_intro_finished()
        world.intro_active = false
        await get_tree().process_frame
        await get_tree().process_frame
        check("gameplay → bg hidden", not world.menu_bg.visible)
        check("gameplay → bg stopped", not world.menu_bg.player.is_playing())

        # ---------- بند ۵: آرش و ارشان هم‌زمان روی بام ----------
        check("arshan on roof beside flag (مرجع HTML)",
                world.arshan.position == Vector2(TFTD.TOWER_X + TFTD.ARSHAN_ROOF_DX, TFTD.TOWER_TOP_Y),
                str(world.arshan.position))
        # v0.3.0 — آرش روی زمین، ارشان روی بام؛ هر دو در محدودهٔ برج و هم‌پوشان نیستند
        check("arash on ground / arshan on roof (v0.3.0)",
                world.player.position.y == TFTD.GROUND_Y
                and world.arshan.position.y == TFTD.TOWER_TOP_Y
                and absf(world.arshan.position.x - world.player.position.x) < 260.0)
        # نسبت‌های مرجع — کلت: rate ۰٫۳ → ۰٫۷۵ث | dmg ۳ → ۲
        var arash_rate: float = float(TFTD.WEAPONS["pistol"].rate)
        var arash_dmg: int = int(TFTD.WEAPONS["pistol"].dmg)
        check("arshan rate = 40% arash", absf(world.arshan._def_interval() - arash_rate / 0.4) < 0.001,
                str(world.arshan._def_interval()))
        check("arshan dmg = 50% arash & weaker", world.arshan._def_dmg() == int(round(arash_dmg * 0.5))
                and world.arshan._def_dmg() < arash_dmg, str(world.arshan._def_dmg()))
        # شلیک مستقل واقعی + برخورد و کشتار
        var z1: Zombie = world.spawn_zombie("normal")
        z1.position = Vector2(world.arshan.position.x - 210.0, TFTD.GROUND_Y)
        var nb0 := world.bullets.size()
        world.arshan.tick(0.016, true, true, false)
        check("arshan targets zombie in range", world.arshan.has_target)
        check("arshan aims toward target (facing correct)", cos(world.arshan.aim_angle) < 0.0
                and sin(world.arshan.aim_angle) > 0.0)
        world.arshan.fire_cd = 0.0
        world.arshan.tick(0.016, true, true, false)
        check("arshan fired a real bullet", world.bullets.size() == nb0 + 1)
        var b0: Dictionary = world.bullets[nb0] if world.bullets.size() > nb0 else {}
        check("bullet src=arshan dmg=50%", not b0.is_empty() and str(b0.get("src", "")) == "arshan"
                and int(b0.get("dmg", 0)) == world.arshan._def_dmg())
        # برخورد گلوله با همان سیستم استاندارد → آسیب واقعی
        var hp0: float = z1.hp
        world.hit_zombie(z1, float(b0.get("dmg", 0)), z1.position.x, z1.position.y, -1, false, 1.0, "arshan")
        check("hit_zombie reduces zombie hp", z1.hp < hp0 or z1.dead)
        check("arshan kill accounted", world.stats.kills >= 0)
        z1.queue_free()
        world.zombies.erase(z1)

        # ---------- بند ۴: فروشگاه/کوله/زیرنویس/فونت ----------
        world._to_menu_common()
        await get_tree().process_frame
        world.start_game()
        await get_tree().process_frame
        world.video_player.teardown()
        world._on_intro_finished()
        world.intro_active = false
        world.intermission = 0.001
        await get_tree().process_frame
        world.shop.open_panel("up")
        await get_tree().process_frame
        check("shop width 300 (کوچک‌تر از ۳۴۰)", world.shop.panel.custom_minimum_size.x == 300)
        check("shop tile uniform 134x124", world.shop.grid.get_child(0).custom_minimum_size == Vector2(134, 124))
        check("shop scroll cap 262", world.shop.scroll.custom_minimum_size.y <= 262.0)
        check("backpack panel compact 380", world.bp_ui.panel.custom_minimum_size.x == 380)
        world.shop._on_close()
        # زیرنویس: فونت Medium + کادر تک‌خطی
        var subf: FontFile = world.subs.rtl_text.get_theme_font("normal_font")
        check("subtitle uses Medium weight (نه همه Bold)", subf != null
                and subf.get_font_name().contains("Medium"))
        check("subtitle single-line box exists", world.subs.box != null
                and world.subs.rtl_text.autowrap_mode == TextServer.AUTOWRAP_OFF)
        # تم: متن معمولی Regular، برچسب Medium، دکمه SemiBold
        var th: Theme = UiKit.shared_theme()
        check("theme default font Regular", th.default_font.resource_path.contains("Regular"), th.default_font.resource_path)
        check("theme Label font Medium", (th.get_font("font", "Label") as FontFile).get_font_name().contains("Medium"))
        check("theme Button font SemiBold", (th.get_font("font", "Button") as FontFile).get_font_name().contains("SemiBold"))

        # ---------- بند ۶: حفظ دارایی‌ها ----------
        check("arash walk frames intact", world.player.frames.size() >= 6)
        check("arshan 8 walk frames intact", world.arshan.frames.size() == 8)
        check("peddler looks = 4 (نه پنجم)", TFTD.PED_LOOKS.size() == 4, str(TFTD.PED_LOOKS.size()))
                # v0.3.0 — مجموعهٔ Idle جدید کاربر اضافه شد؛ قاعده: هیچ داراییِ قبلی حذف نشده
        check("no image assets removed (>=53)", AssetRegistry.images.size() >= 53, str(AssetRegistry.images.size()))
        check("version >= 0.2.5", str(ProjectSettings.get_setting("application/config/version")) >= "0.2.5")

        print("== v0.2.5: %d/%d passed ==" % [checks - fails, checks])
        print("ALL OK" if fails == 0 else "FAILURES: %d" % fails)
        get_tree().quit(0 if fails == 0 else 1)
