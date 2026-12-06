class_name Arshan
extends Node2D
## ارشان — همراهِ رادیویی و مدافعِ برج (بند ۵ v0.2.5).
## جایگاه: روی بام کنار پرچم — عیناً مرجع drawTowerArshan (x=TOWER.x+38، پای روی
##   خط بام)؛ هم‌زمان با آرش در قسمت بالای برج و همیشه پشت او ترسیم می‌شود.
## وظیفهٔ رادیویی حفظ شده (بخش ۸ v0.2.2): بارک‌های aw1..aw6 همان کلیپ‌های مرجع،
##   رصدِ واقعی وضعیت بازی، راهنمای رادیو — متن و صدای عیناً همان کلیپ‌ها.
## وظیفهٔ دفاعی — مستقل از آرش (بند ۵ v0.2.5):
##   · نزدیک‌ترین زامبی در برد را تشخیص می‌دهد و به سمتش می‌چرخد
##   · شلیک خودکار با نسبت مرجع کاربر: سرعت ≈ ۴۰٪ سرعتِ آرش، دمیج ≈ ۵۰٪ دمیجِ آرش
##     (مشتق از سلاح فعلی بازیکن — ارشان همیشه ضعیف‌تر از آرش می‌ماند)
##   · گلولهٔ قابل‌مشاهده (رگبارِ world.bullets)؛ برخورد = hit_zombie استاندارد
##     → سلامتی زامبی کم می‌شود و کشتار با src=arshan ثبت می‌شود
## فریم‌های آمادهٔ کاربر (۸ فریم Walk) — بدون فریم جدید؛ ایستادن = فریم ۱

signal bark_requested(key: String, text: String, voice: String)

const DEF_RANGE := 300.0          # برد شلیک دفاعی از بام
const RATE_RATIO := 0.4           # نسبت مرجع کاربر: سرعت شلیک ارشان ≈ ۴۰٪ آرش
const DMG_RATIO := 0.5            # نسبت مرجع کاربر: دمیج ارشان ≈ ۵۰٪ آرش
const MIN_INTERVAL := 0.35        # کف ایمنی نرخ — ارشان هرگز رگبار تند نمی‌زند
const BULLET_SPD := 640.0         # (ارتفاع لوله/شعاع دهانه: TFTD.GUN_KNEE_Y / GUN_MUZZLE_R — v0.2.7 بند ۱۳)

var world: Node = null
var frames: Array[Texture2D] = []
var sprite: Sprite2D
var anim_time := 0.0
var dayness := 1.0
var vis := 0.0                     # fade حضور (مرجع ARSHAN.vis)
var last_bark := -99.0
var play_t := 0.0                  # زمان از شروع موج فعلی
var day_t := 0.0                   # زمان از شروع روز فعلی
var day_done := false
var flags := {"tower": false, "batt": false, "group": false, "start": false}
var look := 1                      # جهت نگاه — از نزدیک‌ترین تهدید
var fire_cd := 0.0                 # شمارش معکوس شلیک دفاعی
var fire_flash := 0.0              # شعلهٔ دهانه
var aim_angle := 0.0               # زاویهٔ سلاح به سمت هدف
var has_target := false
var _glow_cache: ImageTexture = null

func _ready() -> void:
        for i in range(TFTD.ARSHAN_FRAMES):
                var p := "%s/sprite_00%d.png" % [TFTD.ARSHAN_DIR, i + 1]
                var tex: Texture2D = load(p)
                if tex == null:
                        push_error("[Arshan] فریم پیدا نشد: " + p)
                        continue
                frames.append(tex)
        if frames.size() != TFTD.ARSHAN_FRAMES:
                push_error("[Arshan] تعداد فریم‌ها %d — باید ۸ باشد" % frames.size())
        sprite = Sprite2D.new()
        if frames.size() > 0:
                sprite.texture = frames[0]
        # v0.2.9 — لنگر «کف پا» (ARSHAN_OFF از اندازه‌گیری دقیق) + فلیپ با scale.x
        sprite.offset = TFTD.ARSHAN_OFF
        sprite.scale = Vector2(TFTD.ARASH_SCALE, TFTD.ARASH_SCALE)   # هم‌قدِ آرش — نسبت حفظ
        add_child(sprite)
        visible = true

## فلیپ بدن با scale.x منفی — آینه حول مبدأ (کف پا)؛ پایه ثابت می‌ماند
func _set_face(side: int) -> void:
        sprite.scale.x = TFTD.ARASH_SCALE * (1.0 if side >= 0 else -1.0)
        sprite.scale.y = TFTD.ARASH_SCALE

## هالهٔ فانوس شب — همان ساخت مرجع arshanGlow (radial 96×96)
func _glow() -> ImageTexture:
        if _glow_cache != null:
                return _glow_cache
        var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
        var c := Vector2(48, 48)
        for y in range(96):
                for x in range(96):
                        var d := Vector2(x - c.x, y - c.y).length()
                        var a := 0.0
                        if d <= 46.0:
                                var t := d / 46.0
                                if t < 0.08:
                                        a = lerpf(0.85, 0.62, t / 0.08)
                                elif t < 0.35:
                                        a = lerpf(0.62, 0.32, (t - 0.08) / 0.27)
                                else:
                                        a = lerpf(0.32, 0.0, (t - 0.35) / 0.65)
                        img.set_pixel(x, y, Color(1.0, 0.784, 0.43, a))
        _glow_cache = ImageTexture.create_from_image(img)
        return _glow_cache

## نزدیک‌ترین زامبی زندهٔ داخل برد — هدف دفاعی
func _find_target() -> Node2D:
        if world == null:
                return null
        var best: Node2D = null
        var best_d := DEF_RANGE
        for z in world.zombies:
                if z.dead:
                        continue
                var d: float = absf(z.position.x - position.x)
                if d < best_d:
                        best_d = d
                        best = z
        return best

## فاصلهٔ شلیک ارشان — ≈ ۴۰٪ سرعتِ آرش (نرخ مرجع کاربر) + کف ایمنی
func _def_interval() -> float:
        if world == null or world.economy == null:
                return 0.75
        return maxf(MIN_INTERVAL, world.economy.fire_rate(world.economy.current_weapon, false) / RATE_RATIO)

## دمیج گلولهٔ ارشان — ≈ ۵۰٪ دمیجِ آرش (نسبت مرجع کاربر) + کف ۱
func _def_dmg() -> int:
        if world == null or world.economy == null:
                return 2
        return maxi(1, roundi(float(world.economy.weapon_dmg(world.economy.current_weapon, false)) * DMG_RATIO))

## حلقهٔ شب/روز — رصد + بارک + دفاع
func tick(dt: float, night: bool, playing: bool, day_mode: bool) -> void:
        anim_time += dt
        vis = move_toward(vis, 1.0 if (playing or day_mode) else 0.0, dt * 2.0)
        fire_flash = maxf(0.0, fire_flash - dt)
        if world == null:
                return
        var w := world
        # ---------- دفاع واقعی (فقط در جریان موج) ----------
        if playing and not w.paused:
                var target := _find_target()
                has_target = target != null
                if has_target:
                        var tx: float = target.position.x - position.x
                        # v0.2.7 بند ۱۳ — ارتفاع لوله با مقیاس بدن (GUN_KNEE_Y)
                        var ty: float = (target.position.y - 22.0) - (position.y + TFTD.GUN_KNEE_Y)
                        aim_angle = atan2(ty, tx)
                        look = 1 if tx >= 0.0 else -1
                else:
                        look = _watch_side()
                _set_face(look)
                fire_cd -= dt
                if has_target and fire_cd <= 0.0:
                        fire_cd = _def_interval()
                        _fire()
        else:
                has_target = false
                if not night:
                        _set_face(1)
        # ---------- بارک‌های مرجع — فقط در گیم‌پلی، فاصلهٔ حداقلی ----------
        var subs: SubtitleLayer = w.subs
        if subs == null or subs.visible_line():
                return
        if playing:
                play_t += dt
                var can_bark: bool = play_t > 3.0 and (w.anim_time - last_bark) > TFTD.ARSHAN_BARK_GAP
                if can_bark:
                        var alive := []
                        for z in w.zombies:
                                if not z.dead:
                                        alive.append(z)
                        var ratio: float = float(w.tower_hp) / maxf(1.0, float(w.tower_max))
                        var key := ""
                        if ratio < 0.32 and not flags.tower:
                                key = "aw5"
                        elif bool(w.economy.torch.get("owned", false)) and not flags.batt \
                                        and float(w.economy.torch.get("battery", 100.0)) <= 22.0:
                                key = "aw4"
                        elif not flags.group:
                                var l2 := 0
                                for z in alive:
                                        if z.position.x < TFTD.TOWER_X:
                                                l2 += 1
                                var r2 := alive.size() - l2
                                if (maxi(l2, r2) >= 8 and alive.size() >= 12):
                                        key = "aw2"
                        if key == "" and not flags.start and alive.size() > 0:
                                key = "aw1"
                        if key != "":
                                match key:
                                        "aw5": flags.tower = true
                                        "aw4": flags.batt = true
                                        "aw2": flags.group = true
                                        _: flags.start = true
                                last_bark = w.anim_time
                                _emit_bark(key)
        elif day_mode:
                day_t += dt
                if not day_done and day_t > TFTD.ARSHAN_MORNING_T \
                                and (w.anim_time - last_bark) > 10.0:
                        day_done = true
                        last_bark = w.anim_time
                        _emit_bark("aw6")

## سمت بیشترِ زامبی‌ها (رصد — وقتی هدف مستقیم در برد نیست)
func _watch_side() -> int:
        if world == null:
                return 1
        var l := 0
        var r := 0
        for z in world.zombies:
                if not z.dead:
                        if z.position.x < position.x:
                                l += 1
                        else:
                                r += 1
        return 1 if r >= l else -1

## شلیک دفاعی — گلولهٔ واقعی در سیستمِ bullets (قابل‌مشاهده + برخورد استاندارد)
func _fire() -> void:
        fire_flash = 0.07
        # v0.2.7 بند ۱۳ — دهانه با ضریب تناسب بدن مقیاس می‌شود (با رندر یکی است)
        var m := position + Vector2(cos(aim_angle), sin(aim_angle)) * TFTD.GUN_MUZZLE_R + Vector2(0, TFTD.GUN_KNEE_Y)
        world.bullets.append({
                "x": m.x, "y": m.y,
                "vx": cos(aim_angle) * BULLET_SPD, "vy": sin(aim_angle) * BULLET_SPD,
                "dmg": _def_dmg(), "r": 4.0, "life": 0.8,
                "knock": 1.0, "dead": false, "pellet": false,
                "gold": false, "src": "arshan",
        })
        world.spawn_particles(m.x, m.y, 3, Color("#ffe9a8"),
                {"speed": 90, "life": 0.16, "size": 2, "grav": 0, "dir": aim_angle, "spread": PI / 3.0})
        if world.audio != null:
                world.audio.shoot_pistol()

func _emit_bark(key: String) -> void:
        var b: Dictionary = TFTD.ARSHAN_BARKS[key]
        bark_requested.emit(key, str(b.text), str(b.voice))
        if subs_ref() != null:
                subs_ref().say(str(b.text), "a", str(b.voice), false)

func subs_ref() -> SubtitleLayer:
        if world != null and "subs" in world and world.subs != null:
                return world.subs
        return null

## گفتگوی راهنمای رادیو — همان متن مرجع (openRadio hint)
func radio_hint_voice() -> void:
        if subs_ref() != null:
                subs_ref().say("پیام ایستگاه شمال قطع شد. آرشان می‌گفت فرکانس نزدیکِ «صد و چهار» بود...", "a")

func reset_run() -> void:
        play_t = 0.0
        day_t = 0.0
        day_done = false
        flags = {"tower": false, "batt": false, "group": false, "start": false}
        last_bark = -99.0
        fire_cd = 0.6
        has_target = false

func _draw() -> void:
        if vis <= 0.01:
                return
        # فانوس شب (مرجع drawTowerArshan) — حالا پای برج
        var night := dayness < 0.45
        if night:
                var fl := 0.5 + 0.16 * sin(anim_time * 3.0)
                draw_texture_rect(_glow(), Rect2(-48 * 1.06, -70.0, 96 * 1.06, 96 * 1.06),
                        false, Color(1, 1, 1, clampf(vis * fl, 0.0, 1.0)))
        Gfx.ellipse_fill(self, 0, 1, 10 * TFTD.GUN_K, 2.8 * TFTD.GUN_K, Color(0, 0, 0, 0.3 * vis))
        # سلاحِ دفاعی — بر اساس جهت/زاویهٔ هدف واقعی (فقط وقتی هدف هست)
        # v0.2.9 — فقط خودِ سلاح در ارتفاع دست؛ بدون بازوی مصنوعی (بند ۴ دستور کاربر)
        if has_target:
                var M := Gfx.mtx(Vector2(0, TFTD.GUN_KNEE_Y), 0) * Gfx.mtx(Vector2.ZERO, aim_angle) \
                        * Gfx.mtx(Vector2.ZERO, 0, TFTD.GUN_K, TFTD.GUN_K)
                draw_set_transform_matrix(M)
                draw_rect(Rect2(-4, -2.5, 9, 5), Color("#2b2f38"))
                draw_rect(Rect2(5, -2, 13, 4), Color("#454b57"))
                if fire_flash > 0:
                        var a := fire_flash / 0.07
                        draw_circle(Vector2(19, 0), 5.0 * (0.6 + 0.4 * a), Color(1, 0.941, 0.667, a))
                draw_set_transform_matrix(Transform2D())
