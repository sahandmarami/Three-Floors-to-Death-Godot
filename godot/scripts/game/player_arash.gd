class_name PlayerArash
extends Node2D
## آرش — شخصیت بازیکن با اسپرایت‌های کاربر: دقیقاً ۶ فریم Walk موجود (بدون فریم جدید).
## ایستادن = فریم ثابت sprite_001 (طبق قاعدهٔ کاربر: Idle تولید نمی‌شود).
## اسپرایت رو به راست است؛ با جهت هدف‌گیری آینه می‌شود.
## v0.2.9 — بازسازی اساسی بند ۳ و ۴ دستور کاربر:
##   · لنگر شخصیت = «کف پا» (ARASH_WALK_OFF از اندازه‌گیری پیکسلی ردیف کف فریم ۱) —
##     موقعیت از محل تماس پا با سطح محاسبه می‌شود، نه مرکز اسپرایت؛ پاها روی بام
##     می‌نشینند و هنگام شلیک هم (لنگر جدا برای پوزهای شلیک) سر جایشان ثابت‌اند.
##   · فلیپ بدن با scale.x منفی (آینه حول مبدأ=کف پا) — flip_h حول مرکز بافت آینه
##     می‌کرد و بدن را با هر تغییر جهت می‌پراند.
##   · هیچ «بازوی جعلی» یا قطعهٔ جداگانه‌ای به بدن چسبانده نمی‌شود — اسلحهٔ برداری
##     فقط خودِ سلاح است، در ارتفاع دست، و هنگام شلیک کل بدن به پوز واقعی همان
##     سلاح از دارایی کاربر می‌رود (ترتیب فریم‌ها عیناً حفظ).

var frames: Array[Texture2D] = []
var sprite: Sprite2D
var gun: Gun
var aim_angle := -PI / 2
var recoil := 0.0
var fire_flash := 0.0
var rapid_left := 0.0
var weapon_id := "pistol"          # سلاح در دست ( توسط World تنظیم می‌شود)
var gold_ammo := false             # فشنگ‌های طلایی فعال؟
var moving := false
var walk_t := 0.0
var dayness := 0.0
var anim_time := 0.0
var face_dir := 1                  # v0.2.2 — جهت نگاه فقط از جهت واقعی حرکت (بخش ۱۰)
# ---- پوزهای شلیک (دارایی کاربر — عیناً ۸ فریم، ترتیب حفظ) ----
# با هر شلیکِ واقعی، بدن به پوز شلیکِ همان سلاح می‌رود و از فریمِ شعلهٔ دهانه
# شروع می‌شود (هم‌زمانی با شلیک). گلوله از انتهای واقعی لوله خارج می‌شود و
# به سمت هدف می‌رود؛ برخورد/آسیب همان سیستم قبلی است.
var shot_frames := {}              # wid -> Array[Texture2D]
var shot_wid := ""
var shot_seq: Array = []
var shot_fps := 10.0
var shot_t := 0.0
var shot_active := false
var shot_side := 1                 # جهت بدن هنگام شلیک = سمت هدف

class Gun extends Node2D:
        var owner_player: PlayerArash = null
        func _draw() -> void:
                var p := owner_player
                if p == null:
                        return
                var wid := "pistol"
                var barrel := 18.0
                if p.get_parent() != null and "economy" in p.get_parent():
                        var w: Node = p.get_parent()
                        if w.economy != null:
                                wid = w.economy.current_weapon
                barrel = float(TFTD.WEAPONS[wid].barrel)
                # v0.2.9 — فقط خودِ سلاح؛ بدون بازوی مصنوعی و بدون قطعهٔ اضافه.
                # تبدیل: بام → ارتفاع دست (زانوی اسلحه) → چرخش به سمت هدف → لگد محدود
                # هندسهٔ اسلحه با ضریب تناسب بدن (GUN_K) هم‌مقیاس بدن می‌ماند.
                var M := Gfx.mtx(Vector2(0, TFTD.GUN_KNEE_Y), 0) * Gfx.mtx(Vector2.ZERO, p.aim_angle) \
                        * Gfx.mtx(Vector2(-p.recoil * 3 * TFTD.GUN_K, 0), 0) * Gfx.mtx(Vector2.ZERO, 0, TFTD.GUN_K, TFTD.GUN_K)
                draw_set_transform_matrix(M)
                if wid == "pistol":
                        # بدنهٔ کلت (هندسهٔ مرجع خط ۴۳۳۲)
                        draw_rect(Rect2(-4, -2.5, 9, 5), Color("#2b2f38"))
                        draw_rect(Rect2(5, -2, 13, 4), Color("#454b57"))
                        draw_rect(Rect2(-4.6, -0.8, 2.2, 2), Color("#c9a24e"))
                elif wid == "shotgun":
                        # شاتگان: قنداق چوبی + لولهٔ بلند + پمپ
                        draw_rect(Rect2(-5, -2.5, 11, 5), Color("#4a3b28"))
                        draw_rect(Rect2(6, -2.2, barrel - 6, 4.4), Color("#3d444f"))
                        draw_rect(Rect2(9, 1.6, 8, 2.2), Color("#6e5138"))
                        draw_rect(Rect2(-5.6, -0.8, 2.4, 2), Color("#c9a24e"))
                else:
                        # مسلسل: بدنهٔ سنگین + خشاب جعبه‌ای + لولهٔ بلند
                        draw_rect(Rect2(-5, -3, 11, 6), Color("#2b2f38"))
                        draw_rect(Rect2(6, -2.4, barrel - 6, 4.8), Color("#454b57"))
                        draw_rect(Rect2(0, 2.6, 7, 5), Color("#3a4150"))
                        draw_rect(Rect2(barrel - 4, -2.8, 4, 5.6), Color("#20262b"))
                        draw_rect(Rect2(-5.6, -0.8, 2.4, 2), Color("#c9a24e"))
                # شعلهٔ دهانه — واکنش طبیعی و محدود (بدون لرزش تصادفی)
                if p.fire_flash > 0:
                        var a := p.fire_flash / 0.07
                        var fx := barrel + 6
                        var fc := Color(1, 0.941, 0.667, a)
                        if p.gold_ammo:
                                fc = Color(1, 0.86, 0.4, a)
                        draw_circle(Vector2(fx, 0), 5.0 * (0.6 + 0.4 * a), fc)
                draw_set_transform_matrix(Transform2D())

func _ready() -> void:
        for i in range(TFTD.ARASH_FRAMES):
                var p := "%s/sprite_00%d.png" % [TFTD.ARASH_DIR, i + 1]
                var tex: Texture2D = load(p)
                if tex == null:
                        push_error("[PlayerArash] فریم Walk پیدا نشد: " + p)
                        continue
                frames.append(tex)
        if frames.size() != TFTD.ARASH_FRAMES:
                push_error("[PlayerArash] تعداد فریم‌ها %d است؛ باید دقیقاً ۶ باشد" % frames.size())
        # بارگذاری سه مجموعهٔ شلیک (هرکدام دقیقاً ۸ فریم کاربر)
        for wid in TFTD.SHOT_SETS:
                var sd: Dictionary = TFTD.SHOT_SETS[wid]
                var arr: Array[Texture2D] = []
                var ok := true
                for i in range(int(sd.frames)):
                        var tp := "%s/sprite_00%d.png" % [str(sd.dir), i + 1]
                        var tx: Texture2D = load(tp)
                        if tx == null:
                                push_warning("[PlayerArash] فریم شلیک نیست: " + tp)
                                ok = false
                                break
                        arr.append(tx)
                if ok:
                        shot_frames[wid] = arr
        sprite = Sprite2D.new()
        if frames.size() > 0:
                sprite.texture = frames[0]
        # v0.2.9 — لنگر کف پا (اندازه‌گیری دقیق) + مقیاس؛ فلیپ با scale.x (تغییر جهت بدون پرش)
        sprite.offset = TFTD.ARASH_WALK_OFF
        sprite.scale = Vector2(TFTD.ARASH_SCALE, TFTD.ARASH_SCALE)
        add_child(sprite)
        gun = Gun.new()
        gun.owner_player = self
        add_child(gun)

## فلیپ بدن با scale.x منفی — آینه دقیق حول مبدأ (کف پا)؛ بدون جابه‌جایی پایه
func _set_body_flip(side: int) -> void:
        sprite.scale.x = TFTD.ARASH_SCALE * (1.0 if side >= 0 else -1.0)
        sprite.scale.y = TFTD.ARASH_SCALE

## شروع انیمیشن شلیک برای سلاح فعلی — از فریم شعلهٔ دهانه؛ side = سمت هدف
func play_shot(wid: String, side: int) -> void:
        if not shot_frames.has(wid):
                return
        var sd: Dictionary = TFTD.SHOT_SETS[wid]
        shot_wid = wid
        shot_seq = sd.seq
        shot_fps = float(sd.fps)
        shot_t = 0.0
        shot_side = 1 if side >= 0 else -1
        shot_active = true

## دهانهٔ گلوله در مختصات جهانی — انتهای واقعی لوله در پوز شلیک (هم‌زمان با انیمیشن)
func shot_muzzle_world() -> Vector2:
        var sd: Dictionary = TFTD.SHOT_SETS.get(shot_wid, {})
        if sd.is_empty():
                return position + Vector2(0.0, TFTD.GUN_KNEE_Y)
        var ml: Vector2 = sd.muzzle_local
        return position + Vector2(float(ml.x) * float(shot_side), float(ml.y)) * TFTD.ARASH_SCALE

func tick(dt: float, move: int) -> void:
        moving = move != 0
        if shot_active and shot_frames.has(shot_wid):
                # توالی شلیک از فریم شعلهٔ دهانه — هم‌زمان با شلیک واقعی
                shot_t += dt
                var idx := int(shot_t * shot_fps)
                if idx >= shot_seq.size():
                        shot_active = false
                else:
                        var arr: Array = shot_frames[shot_wid]
                        var sd: Dictionary = TFTD.SHOT_SETS[shot_wid]
                        sprite.texture = arr[int(shot_seq[idx])]
                        # لنگر = کف پای خودِ پوز شلیک → پاها هنگام شلیک روی بام ثابت می‌مانند
                        sprite.offset = sd.off
                        _set_body_flip(shot_side)
                        gun.visible = false
        if not shot_active:
                gun.visible = true
                sprite.offset = TFTD.ARASH_WALK_OFF
                if moving:
                        walk_t += dt * 8.0
                        if frames.size() > 0:
                                sprite.texture = frames[int(walk_t) % frames.size()]
                else:
                        walk_t = 0.0
                        if frames.size() > 0:
                                sprite.texture = frames[0]
                # v0.2.2 بخش ۱۰ — جهت نگاه فقط براساس جهت واقعی حرکت:
                #  · نزدیک‌شدن به لبهٔ برج جهت را عوض نمی‌کند
                #  · توقف شخصیت (move=0) جهتِ قبلی را نگه می‌دارد
                if move > 0:
                        face_dir = 1
                elif move < 0:
                        face_dir = -1
                _set_body_flip(face_dir)
        gun.queue_redraw()

func _draw() -> void:
        # سایهٔ زیر پا — هم‌مقیاس با بدن (لنگر = کف پا روی سطح)
        var k := TFTD.GUN_K
        Gfx.ellipse_fill(self, 0, 1, 11 * k, 3 * k, Color(0, 0, 0, 0.3))
        # حلقهٔ شلیک سریع (خط ۴۲۴۴)
        if rapid_left > 0:
                var a := 0.4 + 0.3 * sin(anim_time * 10)
                var ring := Color(1, 0.847, 0.451, a)
                if gold_ammo:
                        ring = Color(1, 0.86, 0.4, a)
                Gfx.ellipse_stroke(self, 0, 1, 14 * k, 5 * k, ring, 2)
