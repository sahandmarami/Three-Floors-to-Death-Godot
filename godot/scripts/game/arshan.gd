class_name Arshan
extends Node2D
## ارشان — همراهِ رادیویی و مدافعِ برج (بند ۵ v0.2.5).
## جایگاه: روی بام کنار پرچم — عیناً مرجع drawTowerArshan (پای روی خط بام).
## وظیفهٔ رادیویی حفظ شده (بخش ۸ v0.2.2): بارک‌های aw1..aw6 همان کلیپ‌های مرجع.
## ---------------------------------------------------------------------------
## v0.3.1 — بازسازی انیمیشن و شلیک ارشان (بخش ۷ دستور کاربر):
##   · ماشین وضعیت سه‌حالتهٔ تمیز: IDLE (۸ فریم ایستادن مسلح جدید کاربر، Loop)
##     → SHOOT (۴ فریم پوز شلیکِ جدید کاربر؛ گلوله دقیقاً در «فریم شعلهٔ دهانه»
##       از نوک لولهٔ واقعی داخل اسپرایت خارج می‌شود) → بازگشت به IDLE.
##   · **کلاً هیچ سلاح/دست جداگانه‌ای روی بدن رسم نمی‌شود** — اسلحه داخل خودِ
##     اسپرایت‌های جدید کاربر است؛ رسم برداری قدیمی کاملاً حذف شد.
##   · جهت: اسپرایت‌ها رو به راست‌اند؛ فلیپ با scale.x منفی حول لنگر «کف پا» —
##     شلیک به چپ و راست با همان انیمیشن و دهانهٔ قرینه.
##   · هدف‌گیری مستقل از آرش (نزدیک‌ترین زامبی در برد؛ چپ/راست)؛ بدون هدف فقط
##     IDLE اجرا می‌شود — انیمیشن شلیک بی‌دلیل اجرا نمی‌شود.
##   · قدرت: ۵۰٪ دمیج و ۴۰٪ نرخ آرش (نسبت مرجع کاربر) × ضریب بالانس متمرکز.

signal bark_requested(key: String, text: String, voice: String)

const DEF_RANGE := 300.0          # برد شلیک دفاعی از بام
const RATE_RATIO := 0.4           # نسبت مرجع کاربر: سرعت شلیک ارشان ≈ ۴۰٪ آرش
const DMG_RATIO := 0.5            # نسبت مرجع کاربر: دمیج ارشان ≈ ۵۰٪ آرش
const MIN_INTERVAL := 0.35        # کف ایمنی نرخ — ارشان هرگز رگبار تند نمی‌زند
const BULLET_SPD := 640.0

var world: Node = null
var idle_frames: Array[Texture2D] = []      # ۸ فریم ایستادن مسلح جدید کاربر
var shot_frames: Array[Texture2D] = []      # ۴ فریم پوز شلیک جدید کاربر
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
var aim_angle := 0.0               # زاویهٔ خط لوله به سمت هدف
var has_target := false
# ---- v0.3.1 — وضعیت انیمیشن شلیک ----
var shot_active := false
var shot_t := 0.0
var shot_fired := false            # گلوله در فریم شعلهٔ دهانه شلیک شده؟
var _glow_cache: ImageTexture = null

func _ready() -> void:
        # ---- Idle مسلح جدید کاربر (۸ فریم) ----
        var idle_set: Dictionary = TFTD.ARSHAN_IDLE_SET
        for i in range(int(idle_set.frames)):
                var p := "%s/sprite_00%d.png" % [str(idle_set.dir), i + 1]
                var tex: Texture2D = load(p)
                if tex == null:
                        push_error("[Arshan] فریم Idle جدید پیدا نشد: " + p)
                        continue
                idle_frames.append(tex)
        if idle_frames.size() != int(idle_set.frames):
                push_error("[Arshan] تعداد فریم‌های Idle %d — باید ۸ باشد" % idle_frames.size())
        # ---- پوز شلیک جدید کاربر (۴ فریم) ----
        var shot_set: Dictionary = TFTD.ARSHAN_SHOOT_SET
        for i in range(int(shot_set.frames)):
                var p2 := "%s/sprite_00%d.png" % [str(shot_set.dir), i + 1]
                var tex2: Texture2D = load(p2)
                if tex2 == null:
                        push_error("[Arshan] فریم شلیک جدید پیدا نشد: " + p2)
                        continue
                shot_frames.append(tex2)
        if shot_frames.size() != int(shot_set.frames):
                push_error("[Arshan] تعداد فریم‌های شلیک %d — باید ۴ باشد" % shot_frames.size())
        sprite = Sprite2D.new()
        if idle_frames.size() > 0:
                sprite.texture = idle_frames[0]
        # لنگر «کف پا» (اندازه‌گیری پیکسلی مجموعهٔ جدید) + مقیاس تناسب قد
        sprite.offset = idle_set.off
        sprite.scale = Vector2(float(idle_set.scale), float(idle_set.scale))
        add_child(sprite)
        visible = true

## فلیپ بدن با scale.x منفی — آینه دقیق حول مبدأ (کف پا)؛ پایه ثابت می‌ماند
func _set_face(side: int) -> void:
        var sc: float = float(TFTD.ARSHAN_IDLE_SET.scale)
        sprite.scale = Vector2(sc * (1.0 if side >= 0 else -1.0), sc)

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

## دهانهٔ واقعی لوله در مختصات جهانی — از اندازه‌گیری شعلهٔ فریم شلیک (بخش ۱۷.۴)
func muzzle_world() -> Vector2:
        var ss: Dictionary = TFTD.ARSHAN_SHOOT_SET
        var sc: float = float(ss.scale)
        var ml: Vector2 = ss.muzzle_local
        return position + Vector2(float(ml.x) * sc * float(look), float(ml.y) * sc)

## شروع توالی شلیک — گلوله هنگام رسیدن به فریم شعلهٔ دهانه از دهانه خارج می‌شود
func play_shot() -> void:
        if shot_frames.is_empty():
                _fire_now()          # fallback: بدون انیمیشن، همان لحظه شلیک واقعی
                return
        shot_active = true
        shot_t = 0.0
        shot_fired = false

## شلیک واقعی — گلوله + ذرات + صدا (در فریم شعلهٔ دهانهٔ انیمیشن فراخوانی می‌شود)
func _fire_now() -> void:
        if world == null:
                return
        var m := muzzle_world()
        # جهت گلوله: از دهانهٔ واقعی به سمت هدف (هم‌راستا با خط لولهٔ انیمیشن)
        var a := aim_angle
        world.bullets.append({
                "x": m.x, "y": m.y,
                "vx": cos(a) * BULLET_SPD, "vy": sin(a) * BULLET_SPD,
                "dmg": _def_dmg(), "r": 4.0, "life": 0.8,
                "knock": 1.0, "dead": false, "pellet": false,
                "gold": false, "src": "arshan",
        })
        world.spawn_particles(m.x, m.y, 3, Color("#ffe9a8"),
                {"speed": 90, "life": 0.16, "size": 2, "grav": 0, "dir": a, "spread": PI / 3.0})
        # v0.3.3 — صدای شلیک اختصاصی ارشان (اهرمی S&W 642) با گین ۰٫۷ —
        # قانون دائمی: صدای ارشان همیشه ضعیف‌تر/کم‌صداتر از آرش؛ گین در GUN_GAIN
        if world.audio != null:
                world.audio.shoot_arshan()

## نزدیک‌ترین زامبی زندهٔ داخل برد — هدف دفاعی (هر دو سمت)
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

## فاصلهٔ شلیک ارشان — v0.3.2: ~۲۲٪ سریع‌تر از قبل (دستور: کاهش ۲۰..۲۵٪ فاصله)؛
## آسیب هر گلوله بدون تغییر و همچنان ۵۰٪ آرش — فقط پشتیبانی مؤثرتر
func _def_interval() -> float:
        if world == null or world.economy == null:
                return 0.75
        return maxf(MIN_INTERVAL, world.economy.fire_rate(world.economy.current_weapon, false) / RATE_RATIO \
                        * float(TFTD.BALANCE.arshan_rate_mul))

## دمیج گلولهٔ ارشان — ≈ ۵۰٪ دمیجِ آرش (نسبت مرجع کاربر) × بالانس متمرکز + کف ۱
func _def_dmg() -> int:
        if world == null or world.economy == null:
                return 2
        return maxi(1, roundi(float(world.economy.weapon_dmg(world.economy.current_weapon, false)) * DMG_RATIO))

## حلقهٔ انیمیشن + رفتار — رصد + بارک + دفاع
func tick(dt: float, night: bool, playing: bool, day_mode: bool) -> void:
        anim_time += dt
        vis = move_toward(vis, 1.0 if (playing or day_mode) else 0.0, dt * 2.0)
        if world == null:
                return
        var w := world
        # ---------- دفاع واقعی (فقط در جریان موج) ----------
        if playing and not w.paused:
                var target := _find_target()
                has_target = target != null
                if has_target:
                        var mx := muzzle_world()
                        var tx: float = target.position.x - mx.x
                        # هدف‌گیری از خودِ دهانه به سمت بدن هدف — جهت شلیک و انیمیشن یکی
                        var ty: float = (target.position.y - 22.0) - mx.y
                        aim_angle = atan2(ty, tx)
                        look = 1 if target.position.x >= position.x else -1
                else:
                        look = _watch_side()
                _set_face(look)
                fire_cd -= dt
                if has_target and fire_cd <= 0.0 and not shot_active:
                        fire_cd = _def_interval()
                        play_shot()
        else:
                has_target = false
                if not night:
                        _set_face(1)
        # ---------- ماشین وضعیت انیمیشن (IDLE ⇄ SHOOT — بدون اجرای هم‌زمان) ----------
        if shot_active and shot_frames.size() > 0:
                shot_t += dt
                var ss: Dictionary = TFTD.ARSHAN_SHOOT_SET
                var fps := float(ss.fps)
                var idx := int(shot_t * fps)
                if idx >= int(ss.frames):
                        # پایان توالی → بازگشت به آماده‌باش
                        shot_active = false
                        if idle_frames.size() > 0:
                                sprite.texture = idle_frames[int(anim_time * float(TFTD.ARSHAN_IDLE_SET.fps)) % idle_frames.size()]
                                sprite.offset = TFTD.ARSHAN_IDLE_SET.off
                else:
                        # شلیک واقعی دقیقاً در فریم شعلهٔ دهانه (index fire)
                        if not shot_fired and idx >= int(ss.fire):
                                shot_fired = true
                                _fire_now()
                        sprite.texture = shot_frames[idx]
                        sprite.offset = TFTD.ARSHAN_SHOOT_SET.off
        else:
                if idle_frames.size() > 0:
                        sprite.texture = idle_frames[int(anim_time * float(TFTD.ARSHAN_IDLE_SET.fps)) % idle_frames.size()]
                        sprite.offset = TFTD.ARSHAN_IDLE_SET.off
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
        shot_active = false
        shot_fired = false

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
        # v0.3.1 — هیچ سلاح/شعلهٔ برداری این‌جا رسم نمی‌شود؛ اسلحه و شعلهٔ دهانه
        # داخل خود اسپرایت‌های جدید کاربر هستند (بخش ۷/۱۴ دستور — بدون لایهٔ تکراری)
