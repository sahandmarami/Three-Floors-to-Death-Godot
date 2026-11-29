class_name World
extends Node2D
## دنیای بازی فاز ۱ — هم‌ارز ساختاری «state + update + render» نسخهٔ مرجع (خطوط ۵۰۳..۲۰۰۲ و ۴۷۵۴..۴۸۸۶)
## جریان: منو → شمارش معکوس → موج → صبح («شب شود») → موج بعد → ... (۶ شب فصل ۱) → پیروزی فاز ۱
## قواعد فاز ۱: کلت، یک برجک مسلسلِ نصب‌شده، بدون باس، بدون فروشگاه/ارتقا (فازهای بعد).

const WAVES_IN_CH1 := 6

var mode := "menu"
var wave := 0
var coins := 0
var tower_hp := 100.0
var tower_max := 100.0
var dayness := 0.0
var day_target := 0.0
var going_night := false

var spawn_queue: Array = []
var spawn_timer := 0.0
var spawn_interval := 2.0

var zombies: Array = []
var bullets: Array = []
var coins_arr: Array = []
var particles: Array = []
var texts: Array = []
var decals: Array = []
var powerups: Array = []

var combo := 0
var combo_t := 0.0
var combo_pop := 0.0
var kills_since_drop := 0
var stats := {"kills": 0, "earned": 0, "shots": 0, "maxCombo": 0, "turKills": 0}
var hit_counter := 0

var aim_angle := -PI / 2
var mouse := Vector2(TFTD.TOWER_X, 120)
var mouse_down := false
var shake := 0.0
var flash := 0.0
var fire_flash := 0.0
var recoil := 0.0
var hit_mark := 0.0
var hit_mark_crit := false
var muzzle_glow := 0.0
var fire_timer := 0.0
var anim_time := 0.0
var intermission := TFTD.INTERMISSION_FIRST
var slowmo := 0.0
var power_rapid := 0.0
var power_freeze := 0.0
var paused := false
var move_dir := 0
var announce_t := 0.0
var lightning_test := 0.0

var shake_root: Node2D
var scenery: Scenery
var tower_view: TowerView
var entities: Node2D
var turret: TurretGatling
var player: PlayerArash
var fx_layer: FxLayer
var hud: Hud
var font_bold: FontFile

func _ready() -> void:
        font_bold = load("res://assets/fonts/ttf/Vazirmatn-Bold.ttf")
        Gfx.FONT_BOLD = font_bold
        Gfx.FONT_BLACK = load("res://assets/fonts/ttf/Vazirmatn-Black.ttf")

        shake_root = Node2D.new()
        shake_root.name = "ShakeRoot"
        add_child(shake_root)

        scenery = Scenery.new()
        scenery.name = "Scenery"
        shake_root.add_child(scenery)

        tower_view = TowerView.new()
        tower_view.name = "TowerView"
        shake_root.add_child(tower_view)

        entities = Node2D.new()
        entities.name = "Entities"
        entities.y_sort_enabled = true
        shake_root.add_child(entities)

        turret = TurretGatling.new(TFTD.TOWER_X - 235.0)
        turret.world = self
        entities.add_child(turret)

        player = PlayerArash.new()
        player.name = "Arash"
        player.position = Vector2(TFTD.TOWER_X, TFTD.TOWER_TOP_Y)
        shake_root.add_child(player)

        fx_layer = FxLayer.new()
        fx_layer.name = "Fx"
        fx_layer.world = self
        fx_layer.font_bold = font_bold
        fx_layer.font_black = Gfx.FONT_BLACK
        shake_root.add_child(fx_layer)

        hud = Hud.new()
        add_child(hud)
        hud.start_pressed.connect(_on_start_pressed)
        hud.night_pressed.connect(_on_night_pressed)
        hud.restart_pressed.connect(_on_restart_pressed)
        hud.move_changed.connect(_on_move_changed)
        hud.pause_pressed.connect(_on_pause_pressed)

        scenery.dayness = 0.0
        _update_hud()
        hud.show_menu()

        # درایور ضبط تصویر (فقط وقتی متغیر محیطی TFTD_SHOT_DIR تنظیم شده باشد)
        var shot_dir := OS.get_environment("TFTD_SHOT_DIR")
        if shot_dir != "":
                var drv_script: Script = load("res://tests/shot_driver.gd")
                if drv_script != null:
                        var drv: Node = drv_script.new()
                        drv.set("world", self)
                        drv.set("out_dir", shot_dir)
                        add_child(drv)

# ---------------- جریان بازی ----------------
func _on_start_pressed() -> void:
        start_game()

func _on_restart_pressed() -> void:
        start_game()

func _on_night_pressed() -> void:
        start_night()

func _on_move_changed(dir: int) -> void:
        move_dir = dir

func _on_pause_pressed() -> void:
        if mode == "menu" or mode == "gameover" or mode == "victory":
                return
        paused = not paused
        hud.show_pause(paused)

func start_game() -> void:
        mode = "intermission"
        wave = 0
        coins = 30
        dayness = 0.0
        day_target = 0.0
        going_night = false
        tower_hp = 100.0
        tower_max = 100.0
        spawn_queue = []
        spawn_timer = 0.0
        spawn_interval = 2.0
        zombies = []
        bullets = []
        coins_arr = []
        particles = []
        texts = []
        decals = []
        powerups = []
        for c in entities.get_children():
                if c is Zombie:
                        c.queue_free()
        combo = 0
        combo_t = 0.0
        combo_pop = 0.0
        kills_since_drop = 0
        stats = {"kills": 0, "earned": 0, "shots": 0, "maxCombo": 0, "turKills": 0}
        shake = 0.0
        flash = 0.0
        fire_flash = 0.0
        recoil = 0.0
        hit_mark = 0.0
        muzzle_glow = 0.0
        slowmo = 0.0
        power_rapid = 0.0
        power_freeze = 0.0
        fire_timer = 0.0
        mouse_down = false
        paused = false
        intermission = TFTD.INTERMISSION_FIRST
        player.position.x = TFTD.TOWER_X
        player.rapid_left = 0.0
        hud.hide_overlays()
        hud.hide_day_panel()
        hud.hide_announce()
        _update_hud()

func can_play() -> bool:
        return mode == "playing" or mode == "intermission" or mode == "day"

func wave_label_text() -> String:
        return "مرحله " + Gfx.fa_num(maxi(1, wave))

# ---------------- جریان موج‌ها (خط ۶۴۸۳..۶۶۷۶) ----------------
func build_wave_queue(w: int) -> Array:
        if w >= TFTD.FINAL_WAVE:
                return ["boss"]
        var e := Zombie.world_wv_eff(w, TFTD.CHAPTER_1)
        var n := roundi((5.0 + e * 1.85) * TFTD.CHAPTER_1.mulCount)
        var f := roundi(n * 0.32) if e >= float(TFTD.CHAPTER_1.unlockFast) else 0
        var t := maxi(1, roundi(n * 0.16)) if e >= float(TFTD.CHAPTER_1.unlockTank) else 0
        n = maxi(3, n - roundi((f + t) * 0.55))
        var q: Array = []
        for i in range(n):
                q.append("normal")
        for i in range(f):
                q.append("fast")
        for i in range(t):
                q.append("tank")
        for i in range(q.size() - 1, 0, -1):
                var j := randi_range(0, i)
                var tmp = q[i]
                q[i] = q[j]
                q[j] = tmp
        return q

func spawn_interval_for(w: int) -> float:
        var e := Zombie.world_wv_eff(w, TFTD.CHAPTER_1)
        var ch := Zombie.wave_chapter(w)
        return clampf(2.15 - e * 0.12 - (ch - 1) * 0.16, 0.6, 2.15)

func start_wave(n: int) -> void:
        wave = n
        mode = "playing"
        spawn_queue = build_wave_queue(n)
        spawn_timer = 1.2
        spawn_interval = spawn_interval_for(n)
        going_night = false
        _announce(wave_label_text(), "دفاع کن!")
        _update_hud()

func wave_complete() -> void:
        if wave >= WAVES_IN_CH1:
                _victory_phase1()
                return
        var bonus := 14 + wave * 4
        coins += bonus
        stats.earned += bonus
        add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 56, "جایزهٔ موج: +" + Gfx.fa_num(bonus), Color("#ffd873"), 16)
        _clear_zombies()
        bullets = []
        mode = "day"
        day_target = 1.0
        going_night = false
        slowmo = maxf(slowmo, 0.45)
        _announce("روز شد!", "موج " + Gfx.fa_num(wave) + " پاک شد — شب را شروع کن")
        hud.show_day_panel()
        _update_hud()

func _victory_phase1() -> void:
        mode = "victory"
        mouse_down = false
        combo = 0
        day_target = 1.0
        spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 30, 30, Color("#ffd873"), {"speed": 240, "life": 1.1, "size": 3, "grav": 350})
        spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 30, 20, Color("#7bd389"), {"speed": 200, "life": 1.0, "size": 2.6, "grav": 350})
        hud.hide_announce()
        hud.show_victory(stats.kills, stats.earned, stats.maxCombo, stats.turKills, int(ceil(tower_hp)))
        _update_hud()

func start_night() -> void:
        if mode != "day" or going_night:
                return
        going_night = true
        hud.hide_day_panel()
        day_target = 0.0
        _announce("شب می‌شود...", "موج " + Gfx.fa_num(wave + 1) + " در راه است — آماده باش!")

func spawn_zombie(ztype: String) -> Zombie:
        var z := Zombie.make(ztype, wave, TFTD.CHAPTER_1, self)
        entities.add_child(z)
        zombies.append(z)
        spawn_particles(8.0 if z.dir > 0 else TFTD.W - 8.0, TFTD.GROUND_Y - 4, 5, Color(0.353, 0.29, 0.2),
                {"speed": 55, "life": 0.4, "size": 2.2, "grav": 180, "up": true})
        _update_hud()
        return z

# ---------------- شلیک (خط ۸۹۴..۹۴۳) ----------------
func weapon_dmg() -> float:
        var w: Dictionary = TFTD.WEAPONS["pistol"]
        return float(w.dmg)

func gun_anchor() -> Vector2:
        return player.position + Vector2(0, -17)

func gun_muzzle() -> Vector2:
        var w: Dictionary = TFTD.WEAPONS["pistol"]
        var a := gun_anchor()
        return a + Vector2(cos(aim_angle), sin(aim_angle)) * (w.barrel + 6)

func update_aim() -> void:
        var a := gun_anchor()
        aim_angle = atan2(mouse.y - a.y, mouse.x - a.x)

func try_shoot() -> void:
        if fire_timer > 0:
                return
        var w: Dictionary = TFTD.WEAPONS["pistol"]
        fire_timer = w.rate * (0.55 if power_rapid > 0 else 1.0)
        update_aim()
        var m := gun_muzzle()
        for i: int in range(int(w.pellets)):
                var a: float = aim_angle + (randf() - 0.5) * 2.0 * w.spread
                var sp: float = w.spd * randf_range(0.92, 1.08)
                bullets.append({
                        "x": m.x, "y": m.y,
                        "vx": cos(a) * sp, "vy": sin(a) * sp,
                        "dmg": weapon_dmg(), "r": 4.0, "life": w.ttl,
                        "knock": w.knock, "dead": false, "pellet": false,
                })
        stats.shots += 1
        fire_flash = 0.07
        muzzle_glow = 0.07
        recoil = 1.0
        spawn_particles(m.x, m.y, 3, Color("#ffe9a8"), {"speed": 90, "life": 0.18, "size": 2, "grav": 0, "dir": aim_angle, "spread": PI / 3})
        # پوکهٔ پرتاب‌شده (خط ۹۳۴)
        var gx := gun_anchor() + Vector2(cos(aim_angle), sin(aim_angle)) * 8
        var sa := aim_angle + randf_range(1.6, 2.2)
        particles.append({
                "x": gx.x, "y": gx.y,
                "vx": cos(sa) * randf_range(60, 130), "vy": sin(sa) * randf_range(60, 130) - 70,
                "age": 0.0, "life": randf_range(0.5, 0.8), "size": 2.6, "color": Color("#d9a441"), "grav": 900,
                "shell": true, "rot": randf_range(0, 6.28), "vr": randf_range(-9, 9),
        })

# ---------------- آسیب‌ها (خط ۱۱۲۶..۱۲۲۲) ----------------
func hit_zombie(z: Zombie, dmg: float, bx: float, by: float, dir: int, crit: bool, knock: float, src: String) -> void:
        if z.dead:
                return
        z.killed_by = src
        var total := dmg * 2.0 if crit else dmg
        z.hp -= total
        z.hit_flash = 0.15
        z.stagger = 0.15
        z.position.x += dir * knock * (1.7 if crit else 1.0)
        hit_counter += 1
        var s := (z.radius / 15.0) * z.depth
        var ty := z.position.y - (52.0) * s
        if crit:
                add_text(z.position.x, ty, Gfx.fa_num(int(round(total))), Color("#ffb347"), 16)
                spawn_particles(bx, by, 4, Color("#ffd873"), {"speed": 150, "life": 0.35, "size": 2.2, "grav": 300})
        elif z.type == "boss" or hit_counter % 4 == 0:
                add_text(z.position.x, ty, Gfx.fa_num(int(round(total))), Color(1, 1, 1, 0.85), 11)
        spawn_particles(bx, by, 2, Color("#8fd06a"), {"speed": 110, "life": 0.3, "size": 2, "grav": 400})
        spawn_particles(bx, by, 2, Color("#7a2f2f"), {"speed": 90, "life": 0.35, "size": 2, "grav": 500})
        if randf() < 0.3:
                add_decal(z.position.x, false)
        hit_mark = 0.14
        hit_mark_crit = crit
        if z.hp <= 0:
                kill_zombie(z)

func kill_zombie(z: Zombie) -> void:
        if z.dead:
                return
        z.dead = true
        z.death_t = 0.0
        stats.kills += 1
        if z.killed_by != "" and z.killed_by != "player":
                stats.turKills += 1
        spawn_particles(z.position.x, z.position.y - 18, 12, Color("#5f8f3e"), {"speed": 170, "life": 0.55, "size": 3, "grav": 500})
        spawn_particles(z.position.x, z.position.y - 18, 8, Color("#7a2f2f"), {"speed": 130, "life": 0.5, "size": 2.6, "grav": 500})
        add_decal(z.position.x, true)
        # روح سبز
        particles.append({
                "x": z.position.x, "y": z.position.y - 26, "vx": randf_range(-6, 6), "vy": -38,
                "age": 0.0, "life": 1.3, "size": 3, "color": Color(0.745, 1.0, 0.784, 0.5), "grav": -26, "glow": true,
        })
        drop_coins(z)
        maybe_drop_powerup(z)
        _bump_combo()
        _update_hud()

func drop_coins(z: Zombie) -> void:
        var range_: Array = TFTD.ZTYPES[z.type].coins
        var n := randi_range(int(range_[0]), int(range_[1]))
        for i in range(n):
                coins_arr.append({
                        "x": z.position.x, "y": z.position.y - 18,
                        "vx": randf_range(-100, 100), "vy": randf_range(-280, -140),
                        "phase": "drop", "t": 0.0, "bounces": 0, "flySpeed": 420.0, "dead": false,
                })

func maybe_drop_powerup(z: Zombie) -> void:
        if z.type == "boss":
                spawn_powerup(_pick_power_type(), z.position.x - 24, z.position.y - 40)
                spawn_powerup(_pick_power_type(), z.position.x + 24, z.position.y - 40)
                kills_since_drop = 0
                return
        kills_since_drop += 1
        if kills_since_drop > 24 or randf() < 0.085:
                kills_since_drop = 0
                spawn_powerup(_pick_power_type(), z.position.x, z.position.y - 20)

func _pick_power_type() -> String:
        var r := randf()
        if r < 0.30:
                return "medkit"
        elif r < 0.57:
                return "rapid"
        elif r < 0.80:
                return "freeze"
        return "coin"

func spawn_powerup(type: String, x: float, y: float) -> void:
        powerups.append({
                "type": type, "x": x, "y": y,
                "vx": randf_range(-70, 70), "vy": randf_range(-260, -150),
                "phase": "drop", "t": 0.0, "fs": 260.0, "dead": false, "bob": randf_range(0, 6.28),
        })

func apply_powerup(p: Dictionary) -> void:
        var def: Dictionary = TFTD.PTYPES[p.type]
        match p.type:
                "medkit":
                        var heal: float = minf(def.heal, tower_max - tower_hp)
                        tower_hp = minf(tower_max, tower_hp + def.heal)
                        add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 44, "+" + Gfx.fa_num(int(round(heal))), Color("#7be389"), 15)
                        spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 30, 14, Color("#7be389"), {"speed": 150, "life": 0.55, "size": 2.5, "grav": 250, "up": true})
                "rapid":
                        power_rapid = def.dur
                        add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 44, "شلیک سریع", Color("#ffd873"), 15)
                        spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 30, 14, Color("#ffd873"), {"speed": 160, "life": 0.5, "size": 2.4, "grav": 250, "up": true})
                "freeze":
                        power_freeze = def.dur
                        add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 44, "انجماد", Color("#8fd6ff"), 15)
                        spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 30, 18, Color("#bfe6ff"), {"speed": 180, "life": 0.7, "size": 2.4, "grav": 120})
                "coin":
                        coins += def.bonus
                        stats.earned += def.bonus
                        for c in coins_arr:
                                c.phase = "fly"
                        add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 44, "+" + Gfx.fa_num(def.bonus), Color("#f5c542"), 15)

func damage_tower(amount: float, src_x: float) -> void:
        if mode != "playing":
                return
        tower_hp = maxf(0.0, tower_hp - amount)
        flash = 1.0
        shake = minf(10.0, shake + 3)
        var side := -1 if src_x < TFTD.TOWER_X else 1
        add_text(TFTD.TOWER_X + side * (TFTD.TOWER_BASE_HALF + 6), TFTD.GROUND_Y - 60, Gfx.fa_num(int(round(amount))), Color("#ff6b5e"), 16)
        spawn_particles(TFTD.TOWER_X + side * TFTD.TOWER_BASE_HALF, TFTD.GROUND_Y - randf_range(10, 55), 7, Color("#8a6f52"), {"speed": 130, "life": 0.45, "size": 2.6, "grav": 500})
        spawn_particles(TFTD.TOWER_X + side * TFTD.TOWER_BASE_HALF, TFTD.GROUND_Y - randf_range(8, 40), 3, Color("#c9b38a"), {"speed": 100, "life": 0.35, "size": 2, "grav": 500})
        _update_hud()
        if tower_hp <= 0:
                _game_over()

func _game_over() -> void:
        if mode == "gameover":
                return
        mode = "gameover"
        mouse_down = false
        combo = 0
        day_target = 0.0
        shake = 14.0
        flash = 1.0
        spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y + 40, 36, Color("#8a6f52"), {"speed": 260, "life": 0.9, "size": 3.5, "grav": 600})
        spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y + 40, 16, Color("#e04b3a"), {"speed": 200, "life": 0.7, "size": 3, "grav": 600})
        hud.hide_announce()
        hud.show_gameover(stats.kills, stats.maxCombo, wave)

func _bump_combo() -> void:
        combo += 1
        combo_t = TFTD.COMBO_WINDOW
        combo_pop = 0.25
        stats.maxCombo = maxi(stats.maxCombo, combo)
        if TFTD.COMBO_MILESTONES.has(combo):
                var m: Dictionary = TFTD.COMBO_MILESTONES[combo]
                coins += m.bonus
                stats.earned += m.bonus
                add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 46, "+" + Gfx.fa_num(m.bonus), Color("#ffd873"), 15)
                _announce(m.msg, "جایزهٔ کمبو: +" + Gfx.fa_num(m.bonus) + " سکه")

# ---------------- اعلان ----------------
func _announce(big: String, sub: String) -> void:
        hud.announce(big, sub)
        announce_t = 1.6

# ---------------- ذرات/متن/لکه ----------------
func spawn_particles(x: float, y: float, n: int, color: Color, o: Dictionary = {}) -> void:
        if particles.size() >= TFTD.PARTS_MAX:
                return
        var speed: float = o.get("speed", 120.0)
        var life: float = o.get("life", 0.4)
        var size: float = o.get("size", 2.5)
        var grav: float = o.get("grav", 400.0)
        n = mini(n, TFTD.PARTS_MAX - particles.size())
        for i in range(n):
                var a: float
                if o.has("dir"):
                        a = o.dir + randf_range(-(o.get("spread", 1.0)) / 2.0, (o.get("spread", 1.0)) / 2.0)
                elif o.get("up", false):
                        a = randf_range(-PI, -0.2)
                else:
                        a = randf_range(0, TAU)
                var sp := speed * randf_range(0.5, 1.15)
                particles.append({
                        "x": x, "y": y, "vx": cos(a) * sp, "vy": sin(a) * sp,
                        "age": 0.0, "life": life * randf_range(0.7, 1.2), "size": size * randf_range(0.7, 1.3),
                        "color": color, "grav": grav,
                })

func add_text(x: float, y: float, str_: String, color: Color, size: float) -> void:
        texts.append({"x": x, "y": y, "str": str_, "color": color, "size": size, "age": 0.0, "life": 0.8})

func add_decal(x: float, big: bool) -> void:
        decals.append({
                "x": x + randf_range(-6, 6), "y": TFTD.GROUND_Y + randf_range(3, 10),
                "r": randf_range(7, 12) if big else randf_range(3.5, 7), "a": 1.0,
        })
        if decals.size() > 45:
                decals.pop_front()

func _clear_zombies() -> void:
        for z in zombies:
                if is_instance_valid(z):
                        z.queue_free()
        zombies = []

func _update_hud() -> void:
        var ratio := tower_hp / tower_max
        var txt := wave_label_text()
        if mode == "playing":
                var rem := spawn_queue.size()
                for z in zombies:
                        if not z.dead:
                                rem += 1
                txt += " • " + Gfx.fa_num(rem) + " باقی"
        elif mode == "day":
                txt = "روز — " + txt
        hud.update_hud(ratio, int(ceil(tower_hp)), int(tower_max), coins, txt)

# ---------------- حلقهٔ اصلی ----------------
func _process(delta: float) -> void:
        anim_time += delta
        scenery.anim_time = anim_time
        tower_view.anim_time = anim_time
        player.anim_time = anim_time
        turret.anim_time = anim_time
        fx_layer.queue_redraw()

        if paused:
                return

        var dt := delta
        if slowmo > 0:
                dt = delta * 0.3
                slowmo = maxf(0.0, slowmo - delta)

        # گذار روز/شب
        if absf(dayness - day_target) > 0.0008:
                dayness += (day_target - dayness) * minf(1.0, dt * 1.15)
        if mode == "day" and going_night and dayness <= 0.08:
                going_night = false
                dayness = 0.0
                start_wave(wave + 1)

        fire_timer = maxf(0.0, fire_timer - dt)
        shake = maxf(0.0, shake - dt * 22)
        flash = maxf(0.0, flash - dt * 2.2)
        fire_flash = maxf(0.0, fire_flash - dt)
        recoil = maxf(0.0, recoil - dt * 6)
        hit_mark = maxf(0.0, hit_mark - dt)
        muzzle_glow = maxf(0.0, muzzle_glow - dt)
        combo_pop = maxf(0.0, combo_pop - dt)
        power_rapid = maxf(0.0, power_rapid - dt)
        power_freeze = maxf(0.0, power_freeze - dt)
        player.rapid_left = power_rapid
        if announce_t > 0:
                announce_t -= dt
                if announce_t <= 0:
                        hud.hide_announce()
        if combo > 0:
                combo_t -= dt
                if combo_t <= 0:
                        combo = 0

        # حرکت آرش روی بام
        if can_play():
                var kd := 0
                if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
                        kd -= 1
                if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
                        kd += 1
                var mv := move_dir if move_dir != 0 else kd
                player.position.x = clampf(player.position.x + mv * 90.0 * dt, TFTD.TOWER_X - 62.0, TFTD.TOWER_X + 62.0)
                player.tick(dt, mv)
        else:
                player.tick(dt, 0)

        update_aim()
        if mouse_down and can_play():
                try_shoot()

        # شمارش معکوس موج اول
        if mode == "intermission":
                intermission -= dt
                if intermission <= 0:
                        start_wave(wave + 1)

        if mode == "playing":
                # تولد زامبی‌ها از صف (خط ۱۹۴۱)
                if spawn_queue.size() > 0:
                        spawn_timer -= dt
                        if spawn_timer <= 0:
                                spawn_zombie(spawn_queue.pop_front())
                                var burst := 0.18 if randf() < 0.12 else 1.0
                                spawn_timer = spawn_interval * randf_range(0.7, 1.3) * burst
                elif zombies.all(func(z: Zombie) -> bool: return z.dead):
                        wave_complete()
                # آتش و دود وقتی برج زخمی شده (خط ۱۹۶۹)
                var ratio := tower_hp / tower_max
                if ratio < 0.4 and randf() < dt * (15.0 if ratio < 0.2 else 7.0):
                        var spots := [
                                [TFTD.TOWER_X - 36, TFTD.GROUND_Y - 108], [TFTD.TOWER_X + 36, TFTD.GROUND_Y - 108],
                                [TFTD.TOWER_X - 28, TFTD.GROUND_Y - 176], [TFTD.TOWER_X + 28, TFTD.GROUND_Y - 176],
                        ]
                        var sp: Array = spots[randi_range(0, 3)]
                        if randf() < 0.7:
                                spawn_particles(sp[0], sp[1], 1, Color("#ff9a3d") if randf() < 0.5 else Color("#ffd24d"),
                                        {"dir": -PI / 2, "spread": 0.7, "speed": 26, "life": 0.7, "size": 2.6, "grav": -40})
                        else:
                                spawn_particles(sp[0], sp[1], 1, Color("#454a52"),
                                        {"dir": -PI / 2, "spread": 0.5, "speed": 14, "life": 1.5, "size": 3.4, "grav": -30})

        if can_play():
                _update_zombies(dt)
                _update_bullets(dt)
                turret.tick(dt, zombies)
                _update_coins(dt)
                _update_powerups(dt)
                for dd in decals:
                        dd.a -= dt / 18.0
                decals = decals.filter(func(dd2) -> bool: return dd2.a > 0)
        _update_particles(dt)
        _update_texts(dt)

        # همگام‌سازی وضعیت رندر
        scenery.dayness = dayness
        tower_view.dayness = dayness
        tower_view.hp = tower_hp
        tower_view.max_hp = tower_max
        player.dayness = dayness
        player.aim_angle = aim_angle
        player.recoil = recoil
        player.fire_flash = fire_flash
        for z in zombies:
                z.dayness = dayness
                z.freeze_active = power_freeze > 0
                z.queue_redraw()
        turret.queue_redraw()
        player.queue_redraw()
        # لرزش دوربین
        if shake > 0.2:
                shake_root.position = Vector2(randf_range(-0.5, 0.5) * shake, randf_range(-0.5, 0.5) * shake)
        else:
                shake_root.position = Vector2.ZERO

func _update_zombies(dt: float) -> void:
        # رتبه‌بندی مهاجم‌ها (خط ۱۰۴۹)
        var rank := {"-1": 0, "1": 0}
        var attackers: Array = []
        for z in zombies:
                if not z.dead and z.attacking:
                        attackers.append(z)
        attackers.sort_custom(func(a: Zombie, b: Zombie) -> bool:
                return absf(TFTD.TOWER_X - a.position.x) < absf(TFTD.TOWER_X - b.position.x))
        for z in attackers:
                z.attack_side = -1 if z.position.x < TFTD.TOWER_X else 1
                z.lane = mini(rank[str(z.attack_side)], 4)
                rank[str(z.attack_side)] += 1
        for z in zombies:
                z.tick(dt, TFTD.TOWER_X, TFTD.TOWER_BASE_HALF, rank[str(-1 if z.position.x < TFTD.TOWER_X else 1)])
        zombies = zombies.filter(func(z: Zombie) -> bool: return not z.dead or z.death_t < 0.55)

func _update_bullets(dt: float) -> void:
        for b in bullets:
                if b.dead:
                        continue
                b.x += b.vx * dt
                b.y += b.vy * dt
                b.life -= dt
                if b.y > TFTD.GROUND_Y + 4:
                        b.dead = true
                        spawn_particles(b.x, TFTD.GROUND_Y, 4, Color("#6a5a43"), {"speed": 70, "life": 0.3, "size": 2, "grav": 300, "up": true})
                        continue
                if b.x < -40 or b.x > TFTD.W + 40 or b.y < -40 or b.life <= 0:
                        b.dead = true
                        continue
                var dir := 1 if b.vx >= 0 else -1
                var src: String = b.get("tur", "player")
                for z: Zombie in zombies:
                        if z.dead:
                                continue
                        var s := (z.radius / 15.0) * z.depth
                        # سر = ضربهٔ بحرانی (خط ۹۹۱)
                        var hx: float = z.position.x + z.dir * 3.0 * s
                        var hy: float = z.position.y - 36.0 * s
                        var hr: float = 7.0 * s + b.r
                        if Vector2(b.x - hx, b.y - hy).length_squared() < hr * hr:
                                b.dead = true
                                hit_zombie(z, b.dmg, b.x, b.y, dir, true, b.knock, src)
                                break
                        var dx: float = z.position.x - b.x
                        var dy: float = (z.position.y - 20.0 * s) - b.y
                        var rr2: float = z.radius * z.depth + b.r + 3
                        if dx * dx + dy * dy < rr2 * rr2:
                                b.dead = true
                                hit_zombie(z, b.dmg, b.x, b.y, dir, false, b.knock, src)
                                break
        bullets = bullets.filter(func(b2) -> bool: return not b2.dead)

func _update_coins(dt: float) -> void:
        var target := hud.coin_target()
        for c in coins_arr:
                if c.dead:
                        continue
                c.t += dt
                if c.phase == "drop":
                        c.vy += 900 * dt
                        c.x += c.vx * dt
                        c.y += c.vy * dt
                        if c.y > TFTD.GROUND_Y - 6:
                                c.y = TFTD.GROUND_Y - 6
                                c.vy *= -0.45
                                c.vx *= 0.7
                                c.bounces += 1
                                if absf(c.vy) < 40 or c.bounces >= 2 or c.t > 0.9:
                                        c.phase = "fly"
                else:
                        var dv := target - Vector2(c.x, c.y)
                        var d := dv.length()
                        if d < 0.001:
                                d = 0.001
                        c.flySpeed += 1400 * dt
                        var step := minf(d, c.flySpeed * dt)
                        c.x += dv.x / d * step
                        c.y += dv.y / d * step
                        if d < 18:
                                c.dead = true
                                coins += 1
                                stats.earned += 1
                                _update_hud()
                                continue
                if c.t > 4:
                        c.dead = true
                        coins += 1
                        stats.earned += 1
        coins_arr = coins_arr.filter(func(c2) -> bool: return not c2.dead)

func _update_powerups(dt: float) -> void:
        var tx := TFTD.TOWER_X
        var ty := TFTD.TOWER_TOP_Y - 24
        for p in powerups:
                if p.dead:
                        continue
                p.t += dt
                if p.phase == "drop":
                        p.vy += 800 * dt
                        p.x += p.vx * dt
                        p.y += p.vy * dt
                        if p.y > TFTD.GROUND_Y - 10:
                                p.y = TFTD.GROUND_Y - 10
                                p.vy *= -0.42
                                p.vx *= 0.65
                                if absf(p.vy) < 30 or p.t > 0.8:
                                        p.phase = "wait"
                elif p.phase == "wait":
                        if p.t > 1.15:
                                p.phase = "fly"
                else:
                        var dv := Vector2(tx - p.x, ty - p.y)
                        var d := maxf(dv.length(), 0.001)
                        p.fs += 900 * dt
                        var step := minf(d, p.fs * dt)
                        p.x += dv.x / d * step
                        p.y += dv.y / d * step
                        if d < 18:
                                apply_powerup(p)
                                p.dead = true
                                _update_hud()
                                continue
                if p.t > TFTD.POWER_LIFE:
                        p.dead = true
        powerups = powerups.filter(func(p2) -> bool: return not p2.dead)

func _update_particles(dt: float) -> void:
        for p in particles:
                p.age += dt
                p.vy += p.grav * dt
                p.x += p.vx * dt
                p.y += p.vy * dt
                if p.get("shell", false):
                        p.rot += p.vr * dt
                if p.y > TFTD.GROUND_Y + 2 and p.vy > 0 and p.grav >= 0:
                        p.y = TFTD.GROUND_Y + 2
                        p.vy *= -0.3
                        p.vx *= 0.6
        particles = particles.filter(func(p2) -> bool: return p2.age < p2.life)

func _update_texts(dt: float) -> void:
        for t in texts:
                t.age += dt
                t.y -= 45 * dt
        texts = texts.filter(func(t2) -> bool: return t2.age < t2.life)

# ---------------- ورودی ----------------
func _unhandled_input(event: InputEvent) -> void:
        if mode == "menu":
                if (event is InputEventMouseButton and event.pressed) or \
                        (event is InputEventScreenTouch and event.pressed):
                        start_game()
                elif event is InputEventKey and event.pressed and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
                        start_game()
                return
        if event is InputEventMouseMotion:
                mouse = get_global_mouse_position()
                update_aim()
        elif event is InputEventMouseButton:
                if event.button_index == MOUSE_BUTTON_LEFT:
                        mouse = get_global_mouse_position()
                        update_aim()
                        if event.pressed:
                                mouse_down = true
                                if can_play():
                                        try_shoot()
                        else:
                                mouse_down = false
        elif event is InputEventScreenTouch:
                mouse = get_global_mouse_position()
                update_aim()
                mouse_down = event.pressed
                if event.pressed and can_play():
                        try_shoot()
        elif event is InputEventKey and event.pressed and not event.echo:
                if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
                        _on_pause_pressed()
