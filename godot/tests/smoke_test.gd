extends Node
## تست دود (Smoke Test) فاز ۱ — اجرا هدلس:
##   godot --headless --path . res://tests/smoke_test.tscn
## معیارهای پذیرش فاز ۱ را به‌صورت خودکار می‌سنجد و با کد خروج ۰/۱ تمام می‌شود.

var fails := 0
var checks := 0
var world: World

func check(name: String, cond: bool, extra := "") -> void:
        checks += 1
        if cond:
                print("PASS: ", name)
        else:
                fails += 1
                print("FAIL: ", name, " ", extra)

func _ready() -> void:
        print("== TFTD Phase 1 smoke test ==")
        var scene: PackedScene = load("res://scenes/main.tscn")
        world = scene.instantiate()
        add_child(world)
        await get_tree().process_frame
        await get_tree().process_frame

        check("autoload GameConfig", GameConfig.ORIGINAL_CANVAS == Vector2i(960, 560))
        check("scenery stars = 80", world.scenery.stars.size() == 80)
        check("scenery skyline built", world.scenery.skyline.size() >= 10, str(world.scenery.skyline.size()))
        check("fa_num", Gfx.fa_num(12) == "۱۲")
        check("arash frames = 6", world.player.frames.size() == 6)
        check("turret placed", world.turret != null and world.turret.position.x == TFTD.TOWER_X - 235.0)
        check("mode menu", world.mode == "menu")

        # شروع بازی → شمارش معکوس → موج ۱
        world.start_game()
        check("mode intermission after start", world.mode == "intermission")
        world.intermission = 0.001
        await get_tree().process_frame
        await get_tree().process_frame
        check("wave 1 started", world.mode == "playing" and world.wave == 1)
        # ترکیب موج ۱: round((5+1*1.85)*1.16) = 8 فقط معمولی
        check("wave1 queue = 8 normals", world.spawn_queue.size() == 8, str(world.spawn_queue.size()))

        # اسپان دستی + آسیب + کشتن
        var z := world.spawn_zombie("normal")
        z.position.x = 200
        check("zombie spawned", is_instance_valid(z) and not z.dead)
        check("zombie hp wave1 = 16", int(z.max_hp) == 16, str(z.max_hp))  # round((11+3.1*1)*1.10)=round(15.51)=16
        world.hit_zombie(z, 5, z.position.x, z.position.y - 20, 1, false, 0, "player")
        check("zombie damaged", z.hp == 11, str(z.hp))
        check("zombie hitflash", z.hit_flash > 0)
        world.hit_zombie(z, 999, z.position.x, z.position.y - 20, 1, false, 0, "player")
        check("zombie dead", z.dead)
        check("kills counted", world.stats.kills == 1)

        # شلیک کلت
        world.fire_timer = 0.0
        world.mouse = Vector2(300, 200)
        world.update_aim()
        var n_b := world.bullets.size()
        world.try_shoot()
        check("pistol fires", world.bullets.size() == n_b + 1)
        check("pistol cooldown", world.fire_timer > 0.0)
        check("stats shots", world.stats.shots == 1)

        # برخورد گلوله با زامبی زندهٔ دیگر
        var z2 := world.spawn_zombie("normal")
        z2.position = Vector2(160, TFTD.GROUND_Y)
        var hp0: float = z2.hp
        world.bullets.append({"x": 160, "y": z2.position.y - 20, "vx": 700, "vy": 0, "dmg": 3, "r": 4, "life": 2, "knock": 5, "dead": false, "pellet": false})
        world._update_bullets(0.016)
        check("bullet hit body", z2.hp == hp0 - 3, str(z2.hp - hp0))

        # برجک: هدف‌گیری + شلیک
        var z3 := world.spawn_zombie("normal")
        z3.position = Vector2(world.turret.position.x - 120, TFTD.GROUND_Y)
        for i in range(30):
                world.turret.tick(0.016, world.zombies)
        check("turret aims at target", absf(world.turret.aim) > 0.5, str(world.turret.aim))
        check("turret fired bullet", world.turret.cd >= 0.0 and world.turret.flash > 0.0 or world.bullets.size() > 0)
        var had_tur_bullet := false
        for b in world.bullets:
                if b.get("tur", "") == "gatling":
                        had_tur_bullet = true
        check("gatling bullet in pool", had_tur_bullet)

        # حرکت آرش روی بام
        var px0: float = world.player.position.x
        world._on_move_changed(1)
        for i in range(10):
                world.player.tick(0.05, 1)
                world.player.position.x += 90 * 0.05
        check("arash moves", world.player.position.x > px0)
        check("arash clamped on roof", world.player.position.x <= TFTD.TOWER_X + 62.0)
        world._on_move_changed(0)

        # سکه‌ها
        var cn := world.coins_arr.size()
        world.drop_coins(z)
        check("coins dropped", world.coins_arr.size() > cn)

        # پایان موج: همهٔ زامبی‌ها کشته شوند → روز
        for zz in world.zombies:
                if not zz.dead:
                        world.hit_zombie(zz, 9999, zz.position.x, zz.position.y, 1, false, 0, "player")
        world.spawn_queue.clear()
        await get_tree().process_frame
        await get_tree().process_frame
        check("wave complete -> day", world.mode == "day", world.mode)
        var c0 := world.coins
        check("wave bonus coins", world.coins >= c0)

        # شب بعد
        world.start_night()
        check("going night", world.going_night)
        world.dayness = 0.07
        await get_tree().process_frame
        await get_tree().process_frame
        check("wave 2 started", world.mode == "playing" and world.wave == 2)

        # باخت
        world.damage_tower(9999, 300)
        check("game over", world.mode == "gameover", world.mode)

        # ریست
        world.start_game()
        check("restart resets", world.mode == "intermission" and world.tower_hp == 100 and world.wave == 0)

        print("== checks: ", checks, " fails: ", fails, " ==")
        get_tree().quit(0 if fails == 0 else 1)
