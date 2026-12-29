extends Node
## راستی‌آزمایی تصویری v0.4.3 — نوار وضعیت نئون، دو آیکون فروشگاه، کاشی‌های
## تازه و سه برجک انیمیشنی جدید با لنگر پایه/مuzzle
## اجرا: DISPLAY=:77 godot --path . --rendering-method gl_compatibility res://tests/v043_probe.tscn

var fails := 0

func check(cond: bool, label: String, extra := "") -> void:
        if cond:
                print("PASS: " + label)
        else:
                fails += 1
                print("FAIL: " + label + (("  [" + extra + "]") if extra != "" else ""))

func _shot(path: String) -> void:
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png(path)

func _ready() -> void:
        var out := OS.get_environment("TFTD_PROBE_DIR")
        if out == "":
                out = "/tmp/probe43"
        DirAccess.make_dir_recursive_absolute(out)

        # ---------- ۰) چک داده‌ای بدون دنیا: TILE_TEX و فریم‌های برجک ----------
        var tex_ok := true
        for k in TFTD.TILE_TEX:
                var p := str(TFTD.TILE_TEX[k])
                if load(p) == null:
                        tex_ok = false
                        print("FAIL-tex: ", k, " → ", p)
        check(tex_ok, "v043 همهٔ %d مسیر TILE_TEX لود می‌شود" % TFTD.TILE_TEX.size())
        var frames_ok := true
        for tk in TFTD.TURRET_SPRITES:
                var sd: Dictionary = TFTD.TURRET_SPRITES[tk]
                for i in range(int(sd.frames)):
                        if load("%s/sprite_%03d.png" % [str(sd.dir), i + 1]) == null:
                                frames_ok = false
                                print("FAIL-frame: ", tk, " #", i + 1)
        check(frames_ok, "v043 فریم‌های هر ۶ برجک (شامل ۱۳/۱۵ فریمی) کامل لود می‌شود")

        # ---------- ۱) دنیا ----------
        var scene: PackedScene = load("res://scenes/main.tscn")
        var world = scene.instantiate()
        add_child(world)
        await get_tree().process_frame
        GameConfig.night_hint_shown = true
        world.start_game()
        var guard := 0
        while world.mode != "intro" and guard < 90:
                await get_tree().process_frame
                guard += 1
        await get_tree().create_timer(0.4).timeout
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
        world.mode = "playing"
        world.paused = false
        await get_tree().process_frame
        await get_tree().process_frame
        var hud = world.hud

        # ---------- ۲) نوار وضعیت + دکمه‌ها ----------
        var bar: Control = hud.get_node("Root/TopBar/HudRight")
        var row: Control = hud.get_node("Root/TopBar/HudRight/StatusRow")
        check(bar is PanelContainer, "v043 نوار وضعیت = PanelContainer نئون (HudRight)")
        # v0.4.4 — تنها یک دکمهٔ ساخت‌وساز: آیکون از داخل نوار خارج شد و زیرِ لبهٔ نوار
        # می‌نشیند → نوار حالا ۳ عضو دارد (مرحله/جون/سکه)
        check(row.get_child_count() == 3, "v044 نوار = ۳ عضو (مرحله/جون/سکه — دکمهٔ فروشگاه بیرون نوار)",
                str(row.get_child_count()))
        var shop_btn: Control = hud.shop_top_btn
        var sb_r: Rect2 = shop_btn.get_global_rect()
        check(sb_r.size.x == 52.0 and sb_r.size.y == 52.0, "v043 دکمهٔ فروشگاه ۵۲×۵۲",
                str(sb_r.size))
        var bar_r: Rect2 = bar.get_global_rect()
        # زیرِ لبهٔ نوار بالا (offset_top=۷۸ پس از لبهٔ ۷۴) و سمت راست
        check(sb_r.position.y >= bar_r.position.y + bar_r.size.y,
                "v044 دکمهٔ فروشگاه پایینِ نوار بالا",
                "bar=%s shop=%s" % [bar_r, sb_r])
        check(sb_r.position.x + sb_r.size.x >= bar_r.position.x + bar_r.size.x - 6.0,
                "v044 دکمهٔ فروشگاه سمت راست هم‌تراز نوار",
                "bar=%s shop=%s" % [bar_r, sb_r])
        check(bar_r.size.y >= 38.0 and bar_r.size.y <= 66.0, "v044 ارتفاع نوار منطقی (بدون دکمهٔ ۵۲px)",
                str(bar_r.size.y))
        for b in [hud.backpack_btn, hud.mute_btn, hud.pause_tex_btn, hud.night_btn]:
                var r: Rect2 = b.get_global_rect()
                check(r.size.x == 52.0 and r.size.y == 52.0, "v043 دکمهٔ بالا-چپ %s = ۵۲×۵۲" % b.name,
                        str(r.size))
        # آیکون تازهٔ فروشگاه واقعاً روی دکمه نشسته باشد
        var shop_tex: Texture2D = shop_btn.texture_normal
        check(shop_tex != null and shop_tex.get_width() == 432,
                "v043 آیکون دکمهٔ فروشگاه = icon_shop_build.png (۴۳۲px)", "w=%s" % (shop_tex.get_width() if shop_tex != null else -1))
        await get_tree().create_timer(0.2).timeout
        await _shot(out + "/v043_topbar_day.png")

        # ---------- ۳) سه برجک انیمیشنی + شلیک/آذرخش ----------
        var zf = world._add_turret("flame", TFTD.TOWER_X - 170.0)
        var zm = world._add_turret("missile", TFTD.TOWER_X - 320.0)
        var zt = world._add_turret("tesla", TFTD.TOWER_X + 240.0)
        await get_tree().process_frame
        await get_tree().process_frame
        check(zf.sdef != null and not zf.sdef.is_empty(), "v043 شعله‌افکن اسپرایتی شد (برداری نه)")
        check(zf.sframes.size() == 15, "v043 شعله‌افکن ۱۵ فریم", str(zf.sframes.size()))
        check(zm.sframes.size() == 13, "v043 موشک‌انداز ۱۳ فریم", str(zm.sframes.size()))
        check(zt.sframes.size() == 8, "v043 تسلا ۸ فریم", str(zt.sframes.size()))
        # انکر پایه: کف محتوای سالید هنر باید دقیقاً روی لنگر بنشیند
        var base_ok := true
        for t in [zf, zm, zt]:
                var sd: Dictionary = t.sdef
                var img: Image = (load("%s/sprite_%03d.png" % [str(sd.dir), 1]) as Texture2D).get_image()
                img.convert(Image.FORMAT_RGBA8)
                var bw: int = img.get_width()
                var bh: int = img.get_height()
                var solid_bottom := -1.0
                for yy in range(bh - 1, -1, -1):
                        var any := false
                        for xx in range(0, bw):
                                if img.get_pixel(xx, yy).a >= 0.5:
                                        any = true
                                        break
                        if any:
                                solid_bottom = float(yy)
                                break
                var base_tex := Vector2(bw * 0.5 - float(sd.off.x), bh * 0.5 - float(sd.off.y))
                if absf(base_tex.y - (solid_bottom + 1.0)) > 1.5:
                        base_ok = false
                        print("FAIL-base: ", t.type, " base_tex.y=", base_tex.y, " solid_bottom=", solid_bottom)
        check(base_ok, "v043 لنگر پایهٔ هر سه برجک = کف هنر (چسبیده به زمین)")
        # زامبی برای درگیری
        var z1 = world.spawn_zombie("normal")
        z1.position = Vector2(TFTD.TOWER_X - 220.0, TFTD.GROUND_Y)
        var z2 = world.spawn_zombie("normal")
        z2.position = Vector2(TFTD.TOWER_X + 300.0, TFTD.GROUND_Y)
        var z3 = world.spawn_zombie("tank")
        z3.position = Vector2(TFTD.TOWER_X + 330.0, TFTD.GROUND_Y)
        await get_tree().create_timer(1.1).timeout
        check(zt.world.zaps.size() > 0 or zt.flash > 0.0 or zt.cd > 0.0,
                "v043 تسلا تخلیه زد (زاپ/کول‌داون)")
        # شعله/موشک: زامبی تازهٔ نزدیک هر دو (قبلی‌ها ممکن است کشته شده باشند)
        var z4 = world.spawn_zombie("tank")
        z4.position = Vector2(TFTD.TOWER_X - 130.0, TFTD.GROUND_Y)
        var z5 = world.spawn_zombie("tank")
        z5.position = Vector2(TFTD.TOWER_X - 190.0, TFTD.GROUND_Y)
        await get_tree().create_timer(0.6).timeout
        check(world.bullets.size() > 0 or zf.flash > 0.0,
                "v043 شعله/موشک گلوله از muzzle گرفت", "bullets=%d" % world.bullets.size())
        # گلولهٔ شعله باید نزدیک دهانهٔ لولهٔ اسپرایت باشد نه مرکز برداری
        var fzm: Vector2 = zf._muzzle_world()
        check(absf(fzm.y - (TFTD.GROUND_Y - 39.3)) < 2.0, "v043 muzzle شعله‌افکن ≈ ۳۹px بالای زمین",
                str(fzm))
        await _shot(out + "/v043_turrets_combat.png")
        # فریم در حال تغییر (انیمیشن لوپ) — دو نمونهٔ متوالی متفاوت باشند
        var fr0: Texture2D = zf.spr.texture
        await get_tree().create_timer(0.35).timeout
        var fr1: Texture2D = zf.spr.texture
        check(fr0 != fr1, "v043 انیمیشن شعله‌افکن لوپ می‌زند (فریم عوض شد)")

        # ---------- ۴) فروشگاه: کاشی‌های تازه ----------
        world.coins = 900
        world.economy.coins = 900
        world.shop.open_panel("tur")
        await get_tree().create_timer(0.4).timeout
        await _shot(out + "/v043_shop_turrets.png")
        var got_tesla: Control = world.shop.tiles.get("tesla")
        check(got_tesla != null, "v043 کاشی برجک تسلا در تب برجک‌ها هست")
        world.shop.open_panel("up")
        await get_tree().create_timer(0.35).timeout
        await _shot(out + "/v043_shop_upgrades.png")
        world.shop.open_panel("sur")
        await get_tree().create_timer(0.35).timeout
        await _shot(out + "/v043_shop_survival.png")
        world.shop.open_panel("wpn")
        await get_tree().create_timer(0.35).timeout
        await _shot(out + "/v043_shop_weapons.png")
        world.shop.toggle_from_key()
        await get_tree().create_timer(0.3).timeout

        # ---------- ۵) دستفروش: دیالوگ + دکمهٔ بازگشایی سبز ----------
        if world.peddler_stock.is_empty():
                world.peddler_stock = [
                        {"id": "tesla", "bp": true},
                        {"id": "missile", "bp": true},
                        {"id": "airstrike"},
                        {"id": "vest"},
                ]
        world.shop.open_ped_dialog()
        await get_tree().create_timer(0.4).timeout
        await _shot(out + "/v043_peddler_dialog.png")
        world.shop.ped_dialog.visible = false
        if world.gate != null:
                world.gate.exit("ped")
        world.shop.ped_reopen.visible = true
        await get_tree().create_timer(0.2).timeout
        await _shot(out + "/v043_ped_reopen.png")

        print("== v043 probe done: fails=", fails, " ==")
        get_tree().quit(0 if fails == 0 else 1)
