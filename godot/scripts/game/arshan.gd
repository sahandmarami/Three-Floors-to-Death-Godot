class_name Arshan
extends Node2D
## ارشان — همراه و دیده‌بان اصلی آرش (بخش ۸ درخواست v0.2.۲).
## بازسازی وفادار رفتار نسخهٔ HTML (خطوط ۱۲۴۳۰..۱۲۵۶۰):
##  · روی بامِ برج، سمت راست پرچم (TOWER.x + 38) با تابِ ملایم
##  · شب‌ها هالهٔ فانوس (glow پیش‌ساختهٔ مرجع) + سایه
##  · «رصد» واقعی: هر فریم وضعیت بازی را می‌سنجد و بارک‌های همان شرایط مرجع
##    را می‌فرستد (aw1 شروع موج / aw2 گروه بزرگ / aw5 برج ترک‌خورده /
##    aw4 باتری چراغ‌قوه / aw6 صبح بعد از موج) — متن و صدای همان کلیپ‌ها
##  · ارتباط با رادیو: هنگام باز شدن معمای «کوک بی‌سیم» راهنمای همان متن مرجع
##  · فریم‌های آمادهٔ کاربر (۸ فریم Walk) — بدون فریم جدید؛ ایستادن = فریم ۱

signal bark_requested(key: String, text: String, voice: String)

var world: Node = null
var frames: Array[Texture2D] = []
var sprite: Sprite2D
var anim_time := 0.0
var dayness := 1.0
var vis := 0.0                     # fade حضور روی بام (مرجع ARSHAN.vis)
var last_bark := -99.0
var play_t := 0.0                  # زمان از شروع موج فعلی
var day_t := 0.0                   # زمان از شروع روز فعلی
var day_done := false
var flags := {"tower": false, "batt": false, "group": false, "start": false}
var look := 1                      # جهت نگاه دیده‌بان (سمت خطر) — ۱=راست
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
        # محتوا: x≈185..464، کف پا ≈603 — لنگر = کف پا (مثل آرش)
        sprite.offset = Vector2(320.0 - 324.0, 320.0 - 603.0)
        sprite.scale = Vector2(TFTD.ARASH_SCALE, TFTD.ARASH_SCALE)   # هم‌قدِ آرش — نسبت حفظ
        add_child(sprite)
        visible = true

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

func tick(dt: float, night: bool, playing: bool, day_mode: bool) -> void:
        anim_time += dt
        vis = move_toward(vis, 1.0 if (playing or day_mode) else 0.0, dt * 2.0)
        if world == null:
                return
        var w := world
        # تاب ایستادن + نگاه به سمتِ بیشترِ زامبی‌ها (رصد واقعی)
        if night and playing:
                var alive := 0
                var l := 0
                var r := 0
                for z in w.zombies:
                        if not z.dead:
                                alive += 1
                                if z.position.x < TFTD.TOWER_X:
                                        l += 1
                                else:
                                        r += 1
                if alive > 0:
                        look = 1 if r >= l else -1
                sprite.flip_h = look < 0
        elif not night:
                sprite.flip_h = false
        # بارک‌های مرجع — فقط در گیم‌پلی، فاصلهٔ حداقلی، بدون هم‌پوشانی زیرنویس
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

func _draw() -> void:
        if vis <= 0.01:
                return
        # سایهٔ ایستادن روی بام (خط مرجع drawTowerArshan)
        var night := dayness < 0.45
        if night:
                var fl := 0.5 + 0.16 * sin(anim_time * 3.0)
                draw_texture_rect(_glow(), Rect2(-48 * 1.06, -70.0, 96 * 1.06, 96 * 1.06),
                        false, Color(1, 1, 1, clampf(vis * fl, 0.0, 1.0)))
        Gfx.ellipse_fill(self, 0, 1, 10, 2.8, Color(0, 0, 0, 0.3 * vis))
