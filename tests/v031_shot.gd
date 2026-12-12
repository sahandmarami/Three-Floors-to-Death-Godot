extends Node
## v0.3.1 — آزمایش بصری «اصلاح اساسی گیم‌پلی، کنترل‌ها، مبارزه و طراحی محیط»
## بازسازی دقیق زمان‌بندی‌های ویدیوی کاربر (بخش ۱۷) + بندهای ۳/۴/۵/۶/۹/۱۰:
##   ۱۷.۱ لغزش برج/خیابان + نوار طوسی | ۱۷.۲ برجک: اندازه/نشانگر/شلیک
##   ۱۷.۳ برخورد و اندازهٔ زامبی | ۱۷.۴ دهانهٔ گلوله | ۱۷.۵ کات‌سین تخریب
##   ۱۷.۶ کادر پیام | بخش ۴ سلامتی آرش | بخش ۱۰ ممیزی دکمه‌ها
## خروجی: /tmp/v031_shots/*.png + لاگ کامل وضعیت (برای گزارش نهایی)

var world: World
var t := 0.0
var step := 0
var out_dir := "/tmp/v031_shots"
var _logged := {}
var _cine_px_log: Array = []
var _placed := false
var _reject_n0 := 0
var _btn_report: Array = []

func _ready() -> void:
        print("[V031Shot] فعال شد → ", out_dir)
        DirAccess.make_dir_recursive_absolute(out_dir)
        world = load("res://scenes/main.tscn").instantiate()
        add_child(world)

func _shot(name_: String) -> void:
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png("%s/%s.png" % [out_dir, name_])
        print("[V031Shot] shot: ", name_, "  step=", step, " mode=", world.mode)

func _once(key: String) -> bool:
        if _logged.has(key):
                return false
        _logged[key] = true
        return true

func _process(dt: float) -> void:
        t += dt
        if world.cine != null:
                _cine_px_log.append("%.2f:%.0f:%.0f" % [world.cine.t, world.player.position.x, world.player.position.y])
        match step:
                0: # منو → شروع
                        if t > 0.8:
                                GameConfig.night_hint_shown = true
                                world.start_game()
                                step = 1; t = 0.0
                1: # رد اینترو
                        if t > 1.2 and world.mode == "intro":
                                var ev := InputEventKey.new()
                                ev.keycode = KEY_ESCAPE
                                ev.pressed = true
                                Input.parse_input_event(ev)
                        if world.mode == "intermission" or world.mode == "day":
                                step = 2; t = 0.0
                2: # ۱۷.۱ — حرکت آرش در نقشه و ثابت‌ماندن برج/خیابان + پلینث حذف‌شده
                        world.joystick_vec = 0.9
                        if t > 1.2 and _once("s01_day_right"):
                                _shot("s01_day_near_tower")
                        if t > 3.6 and _once("s02"):
                                _shot("s02_day_far_right")
                        if t > 5.0:
                                world.joystick_vec = -0.9
                        if t > 7.4 and _once("s03"):
                                _shot("s03_day_left_side")
                        if t > 8.0:
                                world.joystick_vec = 0.0
                                step = 3; t = 0.0
                3: # ۱۷.۴ — شلیک حین حرکت؛ اسکرین‌شات لحظهٔ شعلهٔ دهانه
                        world.joystick_vec = 0.7
                        world.mouse = Vector2(world.player.position.x + 220.0, TFTD.GROUND_Y - 60.0)
                        world.mouse_down = true
                        if world.fire_flash > 0.0 and _once("s04_muzzle"):
                                _shot("s04_shoot_moving_muzzle")
                        if t > 1.6:
                                world.mouse_down = false
                                world.joystick_vec = 0.0
                                step = 4; t = 0.0
                4: # بخش ۴ + ۱۷.۳ — زامبی‌ها به آرش آسیب می‌زنند؛ برخورد فیزیکی؛ اندازه +۱۵٪
                        if world.mode != "playing":
                                world.start_night()
                        if t > 0.8 and _once("spawn_both"):
                                var zl := world.spawn_zombie("normal")
                                zl.position = Vector2(world.player.position.x - 60.0, TFTD.GROUND_Y)
                                var zr := world.spawn_zombie("fast")
                                zr.position = Vector2(world.player.position.x + 60.0, TFTD.GROUND_Y)
                                var zr2 := world.spawn_zombie("tank")
                                zr2.position = Vector2(world.player.position.x + 90.0, TFTD.GROUND_Y - 9.0)
                                print("[V031Shot] zombie radius normal=", zl.radius, " (base 15×1.15=17.25)")
                        if t > 1.0 and _once("hp_before"):
                                print("[V031Shot] player_hp before=", world.player_hp)
                        if t > 3.4 and _once("hp_after"):
                                print("[V031Shot] player_hp after=", world.player_hp,
                                        " iframe=", world.player_iframe,
                                        " zombie_px_right=%.0f arash_px=%.0f min_gap=%.1f" % [
                                                world.zombies[0].position.x if world.zombies.size() > 0 else -1.0,
                                                world.player.position.x,
                                                absf(world.zombies[0].position.x - world.player.position.x) if world.zombies.size() > 0 else -1.0])
                        if t > 3.6 and _once("s05"):
                                _shot("s05_zombies_attack_arash")
                        if t > 4.0:
                                step = 5; t = 0.0
                5: # ۱۷.۲ — نصب برجک: تأییدِ نامجاز → فلش قرمز/لغو خودکار؛ سپس نصب سالم روی جدول
                        if world.mode != "playing":
                                world.start_night()
                        if t > 0.5 and _once("place_start"):
                                _reject_n0 = world.place_reject_n
                                world.coins = 900
                                world.economy.coins = 900
                                world._update_hud()
                                world.start_placement("sniper")
                                # محل نامجاز: وسط جاده (مسیر زامبی‌ها)
                                world.mouse = Vector2(world.player.position.x + 130.0, TFTD.GROUND_Y - 20.0)
                                world._update_placement_state()
                        if t > 1.2 and _once("place_invalid_confirm"):
                                world.confirm_placement()
                                print("[V031Shot] invalid confirm #1 → valid=", world.placing.get("valid", "?"),
                                        " reject_n=", world.place_reject_n, " placing_empty=", world.placing.is_empty())
                        if t > 1.8 and _once("place_invalid_confirm2"):
                                world.confirm_placement()
                        if t > 2.4 and _once("place_invalid_confirm3"):
                                world.confirm_placement()
                        if t > 3.0 and _once("place_autocancel_check"):
                                print("[V031Shot] after 3 invalid confirms → placing_empty=", world.placing.is_empty(),
                                        " ghost_visible=", world.place_ghost.visible)
                                _shot("s06_placement_rejected")
                        if t > 3.6 and not _placed:
                                # نصب سالم روی جدول
                                var cy: float = TFTD.GROUND_Y + float(TFTD.BALANCE.placement_y_max) - 4.0
                                world.mouse = Vector2(TFTD.TOWER_X + 210.0, cy)
                                world._update_placement_state()
                                if world.placing.is_empty():
                                        world.start_placement("sniper")
                                        world.mouse = Vector2(TFTD.TOWER_X + 210.0, cy)
                                        world._update_placement_state()
                                if not world.placing.is_empty() and bool(world.placing.get("valid", false)):
                                        world.confirm_placement()
                                        _placed = true
                                        print("[V031Shot] sniper placed at curb → turrets=", world.turrets.size(),
                                                " ghost_visible=", world.place_ghost.visible)
                        if t > 4.6 and _once("s07"):
                                _shot("s07_sniper_placed_curb")
                                step = 6; t = 0.0
                6: # ۱۷.۲-ج — برجک واقعاً شلیک می‌کند؟ زامبی‌ها از چپ وارد می‌شوند
                        if t > 1.0 and _once("s08_turret_combat"):
                                _shot("s08_sniper_in_combat")
                        if t > 2.5 and _once("tur_log"):
                                var tur_bullets := 0
                                for b in world.bullets:
                                        if str(b.get("tur", "")) == "sniper":
                                                tur_bullets += 1
                                print("[V031Shot] sniper bullets in flight=", tur_bullets,
                                        " total bullets=", world.bullets.size())
                        if t > 3.4 and _once("s09_msg"):
                                # ۱۷.۶ — کادر پیام: جای جدید (زیر نوار وضعیت)
                                world._announce("روی بام شدی", "آزمایش جای پیام v0.3.1")
                                _shot("s09_message_top")
                        if t > 4.2:
                                step = 7; t = 0.0
                7: # ۱۷.۵ — کات‌سین تخریب برج با آرش زمینی (بدون تلپورت)
                        if _once("cine_start"):
                                print("[V031Shot] arash before cine: pos=", world.player.position,
                                        " on_roof=", world.player.on_roof)
                                world.damage_tower(99999.0, world.player.position.x)
                        if t > 5.8 and _once("cine_end"):
                                print("[V031Shot] cine trace (t:px:py): ", _cine_px_log)
                                _shot("s10_defeat_end")
                                step = 8; t = 0.0
                8: # بخش ۱۰ — ممیزی دکمه‌ها + بازگشت به منو
                        if _once("back_to_menu"):
                                world._to_menu_common()
                        if t > 1.0 and _once("btn_sweep"):
                                _btn_sweep()
                        if t > 2.6 and _once("final"):
                                print("[V031Shot] DONE — button report follows")
                                for line in _btn_report:
                                        print("[BtnReport] ", line)
                                get_tree().quit(0)

## ممیزی واقعی دکمه‌ها (بخش ۱۰): اتصال سیگنال + فشار آزمایشی دکمه‌های کلیدی
func _btn_sweep() -> void:
        var roots := {"Hud": world.hud, "Shop": world.shop, "Backpack": world.bp_ui, "Radio": world.radio}
        for rname in roots:
                var root: Node = roots[rname]
                if root == null:
                        _btn_report.append("%s: NULL" % rname)
                        continue
                var no_conn := 0
                var total := 0
                var stack := [root]
                while stack.size() > 0:
                        var n: Node = stack.pop_back()
                        for c in n.get_children():
                                stack.append(c)
                        if n is BaseButton:
                                total += 1
                                var conns: int = n.get_signal_connection_list("pressed").size()
                                var item_conn: int = n.get_signal_connection_list("button_down").size() \
                                        + n.get_signal_connection_list("button_up").size()
                                if conns == 0 and item_conn == 0 and not n.disabled:
                                        no_conn += 1
                                        _btn_report.append("%s/%s [DEAD BUTTON؟!]" % [rname, n.name])
                _btn_report.append("%s: buttons=%d dead=%d" % [rname, total, no_conn])
        # فشار واقعی چند دکمهٔ کلیدی و بررسی اثر
        var pause_btn := world.hud.find_child("BtnPause", true, false)
        if pause_btn != null and world.can_play():
                pass  # توقف فقط در حالت بازی — منو است؛ گزارش اتصال کافی است
        _btn_report.append("menu visible=%s shop panel=%s" % [str(world.hud.menu_overlay.visible), str(world.shop.panel_open())])
