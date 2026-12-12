class_name PlayerArash
extends Node2D
## آرش — شخصیت اصلی قابل‌کنترل (v0.3.0 — بازسازی اساسی گیم‌پلی فصل ۱).
## ---------------------------------------------------------------------------
## جایگاه: سطح زمین (پای برج/خیابان) — در تمام طول دنیا (WORLD_W) حرکت می‌کند؛
## در روز با پله‌ها می‌تواند به بام برود (فقط از مسیر مشخص؛ بدون Teleport).
##
## ماشین وضعیت انیمیشن (بند ۹ دستور — منظم و بدون اجرای هم‌زمان):
##   SHOT  → پوز شلیکِ همان سلاح (دارایی کاربر — اسلحه داخل خود اسپرایت)،
##           از فریم شعلهٔ دهانه شروع، هم‌زمان با شلیک واقعی؛ پایان → بازگشت.
##   WALK  → ۶ فریم Walk موجود کاربر (حفظ عیناً؛ نرخ ∝ سرعت واقعی حرکت).
##   IDLE  → انیمیشن ایستادن مسلحِ همان سلاح (۳ مجموعهٔ جدید کاربر — ۸ فریم Loop).
## اسلحه هرگز جداگانه روی بدن رسم نمی‌شود (بند ۸ دستور): اسلحه/دست داخل خودِ
## اسپرایت‌های Idle و شلیک هستند؛ کلاس Gun قدیمی کاملاً حذف شد.
##
## لنگر = «کف پا» (ARASH_WALK_OFF / off هر مجموعه — اندازه‌گیری پیکسلی).
## فلیپ با scale.x منفی (آینه حول مبدأ=کف پا — بدون پرش پایه).
## جهت نگاه: در حرکت از جهت واقعی حرکت؛ در شلیک از سمت هدف؛ در ایستادن حفظ قبلی.

const IDLE_BLEND_EPS := 0.06            # آستانهٔ حرکت مؤثر جوی‌استیک

var frames: Array[Texture2D] = []       # Walk (۶ فریم کاربر)
var idle_frames := {}                   # wid -> Array[Texture2D] (۳ مجموعهٔ جدید)
var shot_frames := {}                   # wid -> Array[Texture2D] (پوزهای شلیک کاربر)
var sprite: Sprite2D

var aim_angle := -PI / 2
var recoil := 0.0
var fire_flash := 0.0
var rapid_left := 0.0
var weapon_id := "pistol"               # سلاح در دست (توسط World تنظیم می‌شود)
var gold_ammo := false                  # فشنگ‌های طلایی فعال؟
var moving := false
var walk_t := 0.0
var idle_t := 0.0
var dayness := 0.0
var anim_time := 0.0
# ---- v0.3.2 بخش ۳ — متغیر واحدِ جهت شخصیت (facing_direction) ----
# همهٔ سیستم‌ها فقط از همین می‌خوانند: فلیپ اسپرایت، جهت حرکت، موقعیت دهانه،
# جهت اولیهٔ گلوله، مسیر گلوله و افکت شلیک. رهاکردن جوی‌استیک = حفظ آخرین جهت.
var facing_direction := 1
var face_dir: int:                # سازگاری با کدها/تست‌های قبلی — همان متغیر واحد
        get:
                return facing_direction
        set(v):
                facing_direction = v
# ---- v0.3.1 بخش ۴ — آسیب‌پذیری آرش: فلش ضربه + نوار سلامتی بالای سر ----
var hit_flash := 0.0                    # فلش قرمز پس از گاز زامبی
var iframe := 0.0                       # محافظت فعلی (از World همگام می‌شود — چشمکشیدن)
var player_hp := 100.0
var player_max := 100.0
# ---- پوزهای شلیک (دارایی کاربر — عیناً ۸ فریم، ترتیب حفظ) ----
var shot_wid := ""
var shot_seq: Array = []
var shot_fps := 10.0
var shot_t := 0.0
var shot_active := false
var shot_side := 1                      # جهت بدن هنگام شلیک = سمت هدف
# ---- v0.3.0 — وضعیت مکانی (توسط World مدیریت می‌شود) ----
var on_roof := false                    # روی بام (پس از پله‌ها)
var control_lock := false               # حین پله‌ها: ورودی حرکت/شلیک قفل
# ---- v0.3.2 بخش ۷ — حالت ازپاافتادگی (سلامتی آرش مستقل از ساختمان) ----
var downed := false                     # آرش روی زمین — ورودی قفل، دفاع ادامه دارد

func _ready() -> void:
        # ---- Walk (۶ فریم کاربر) ----
        for i in range(TFTD.ARASH_FRAMES):
                var p := "%s/sprite_00%d.png" % [TFTD.ARASH_DIR, i + 1]
                var tex: Texture2D = load(p)
                if tex == null:
                        push_error("[PlayerArash] فریم Walk پیدا نشد: " + p)
                        continue
                frames.append(tex)
        if frames.size() != TFTD.ARASH_FRAMES:
                push_error("[PlayerArash] تعداد فریم‌های Walk %d است؛ باید دقیقاً ۶ باشد" % frames.size())
        # ---- سه مجموعهٔ Idle مسلح جدید کاربر (هرکدام دقیقاً ۸ فریم) ----
        for wid in TFTD.ARASH_IDLE_SETS:
                var sd: Dictionary = TFTD.ARASH_IDLE_SETS[wid]
                var arr: Array[Texture2D] = []
                var ok := true
                for i in range(int(sd.frames)):
                        var tp := "%s/sprite_00%d.png" % [str(sd.dir), i + 1]
                        var tx: Texture2D = load(tp)
                        if tx == null:
                                push_warning("[PlayerArash] فریم Idle نیست: " + tp)
                                ok = false
                                break
                        arr.append(tx)
                if ok:
                        idle_frames[wid] = arr
                else:
                        push_error("[PlayerArash] مجموعه Idle ناقص: " + wid)
        # ---- سه مجموعهٔ پوز شلیک کاربر (هرکدام دقیقاً ۸ فریم) ----
        for wid in TFTD.SHOT_SETS:
                var sd2: Dictionary = TFTD.SHOT_SETS[wid]
                var arr2: Array[Texture2D] = []
                var ok2 := true
                for i in range(int(sd2.frames)):
                        var tp2 := "%s/sprite_00%d.png" % [str(sd2.dir), i + 1]
                        var tx2: Texture2D = load(tp2)
                        if tx2 == null:
                                push_warning("[PlayerArash] فریم شلیک نیست: " + tp2)
                                ok2 = false
                                break
                        arr2.append(tx2)
                if ok2:
                        shot_frames[wid] = arr2
        sprite = Sprite2D.new()
        if frames.size() > 0:
                sprite.texture = frames[0]
        # لنگر کف پا (اندازه‌گیری دقیق) + مقیاس؛ فلیپ با scale.x (تغییر جهت بدون پرش)
        sprite.offset = TFTD.ARASH_WALK_OFF
        sprite.scale = Vector2(TFTD.ARASH_SCALE, TFTD.ARASH_SCALE)
        add_child(sprite)

## فلیپ بدن با scale.x منفی — آینه دقیق حول مبدأ (کف پا)؛ بدون جابه‌جایی پایه
func _set_body_flip(side: int) -> void:
        sprite.scale.x = TFTD.ARASH_SCALE * (1.0 if side >= 0 else -1.0)
        sprite.scale.y = TFTD.ARASH_SCALE

## شروع انیمیشن شلیک برای سلاح فعلی — از فریم شعلهٔ دهانه؛ side = سمت هدف
## v0.3.2 بخش ۳ — جهت بدنِ حین شلیک = جهت گلوله = همان facing_direction واحد
func play_shot(wid: String, side: int) -> void:
        if not shot_frames.has(wid):
                return
        var sd: Dictionary = TFTD.SHOT_SETS[wid]
        shot_wid = wid
        shot_seq = sd.seq
        shot_fps = float(sd.fps)
        shot_t = 0.0
        shot_side = 1 if side >= 0 else -1
        facing_direction = shot_side    # بعد از پایان شلیک هم به همان سمت نگاه می‌ماند
        shot_active = true

## دهانهٔ گلوله در مختصات جهانی — انتهای واقعی لوله در پوز شلیک (هم‌زمان با انیمیشن)
func shot_muzzle_world() -> Vector2:
        var sd: Dictionary = TFTD.SHOT_SETS.get(shot_wid, {})
        if sd.is_empty():
                return position + Vector2(0.0, TFTD.GUN_KNEE_Y)
        var ml: Vector2 = sd.muzzle_local
        return position + Vector2(float(ml.x) * float(shot_side), float(ml.y)) * TFTD.ARASH_SCALE

## v0.3.6 §1 — دهانهٔ واقعی سلاح حتی خارج از انیمیشن شلیک:
## مسیر قدیمیِ «gun_muzzle برداری» گلوله را از ارتفاع زانو و داخل بدن بیرون می‌داد؛
## حالا هر مسیر شلیکی بدون انیمیشن هم از نوک لولهٔ اندازه‌گیری‌شدهٔ همان سلاح خارج
## می‌شود (مختصات muzzle_local با فلیپ scale.x منفی — سمت = جهت نگاه فعلی)
func muzzle_world_any(side: int = 0) -> Vector2:
        var s := side if side != 0 else facing_direction
        var sd: Dictionary = TFTD.SHOT_SETS.get(weapon_id, {})
        if sd.is_empty():
                return position + Vector2(0.0, TFTD.GUN_KNEE_Y)
        var ml: Vector2 = sd.muzzle_local
        return position + Vector2(float(ml.x) * float(s), float(ml.y)) * TFTD.ARASH_SCALE

## حلقهٔ انیمیشن — move = مقدار آنالوگ حرکت (−۱..+۱؛ ۰ = ایستاده)
func tick(dt: float, move: float) -> void:
        anim_time += dt
        # v0.3.1 — محو فلش ضربه + بازگشت رنگ بدن (بدون گرفتن کنترل از بازیکن)
        hit_flash = maxf(0.0, hit_flash - dt * 3.4)
        # ---- v0.3.2 بخش ۷ — حالت ازپاافتادگی: بدن افتاده روی زمین، بدون کنترل ----
        if downed:
                hit_flash = 0.0
                moving = false
                shot_active = false
                walk_t = 0.0
                idle_t = 0.0
                if idle_frames.has(weapon_id):
                        sprite.texture = idle_frames[weapon_id][0]
                        sprite.offset = TFTD.ARASH_IDLE_SETS[weapon_id].off
                elif frames.size() > 0:
                        sprite.texture = frames[0]
                        sprite.offset = TFTD.ARASH_WALK_OFF
                # افتادن به پهلو در جهت آخرین نگاه — حول لنگر کف پا (بدون دارایی جدید)
                sprite.rotation_degrees = -90.0 * float(facing_direction)
                _set_body_flip(facing_direction)
                modulate = Color(1.0, 0.58, 0.56, modulate.a)
                return
        sprite.rotation_degrees = 0.0
        if hit_flash > 0.0:
                modulate = Color(1.0, 0.42, 0.4, modulate.a)
        else:
                modulate = Color(1, 1, 1, modulate.a)
        moving = absf(move) > IDLE_BLEND_EPS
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
                        # لنگر = کف پای خودِ پوز شلیک → پاها هنگام شلیک ثابت می‌مانند
                        sprite.offset = sd.off
                        _set_body_flip(shot_side)
                        return
        if moving:
                # ---- WALK: نرخ فریم ∝ سرعت واقعی حرکت (نرم و پاسخ‌گو) ----
                idle_t = 0.0
                walk_t += dt * (5.2 + 4.6 * absf(move))
                if frames.size() > 0:
                        sprite.texture = frames[int(walk_t) % frames.size()]
                sprite.offset = TFTD.ARASH_WALK_OFF
                if move > 0.0:
                        facing_direction = 1
                elif move < 0.0:
                        facing_direction = -1
                _set_body_flip(facing_direction)
        else:
                # ---- IDLE مسلحِ همان سلاح (اسلحه داخل خود اسپرایت — بدون لایهٔ اضافه) ----
                walk_t = 0.0
                if move > 0.0:
                        facing_direction = 1
                elif move < 0.0:
                        facing_direction = -1
                _set_body_flip(facing_direction)
                if idle_frames.has(weapon_id):
                        var iset: Dictionary = TFTD.ARASH_IDLE_SETS[weapon_id]
                        var iarr: Array = idle_frames[weapon_id]
                        idle_t += dt
                        sprite.texture = iarr[int(idle_t * float(iset.fps)) % iarr.size()]
                        sprite.offset = iset.off
                elif frames.size() > 0:
                        # مجموعهٔ Idle این سلاح در دسترس نیست → فریم اول Walk (fallback)
                        sprite.texture = frames[0]
                        sprite.offset = TFTD.ARASH_WALK_OFF

func _draw() -> void:
        # سایهٔ زیر پا — هم‌مقیاس با بدن (لنگر = کف پا روی سطح)
        var k := TFTD.GUN_K
        # ---- v0.3.2 بخش ۷ — حین ازپاافتادگی: سایهٔ پهنِ بدن افتاده + حلقهٔ احیا ----
        if downed:
                Gfx.ellipse_fill(self, 0, 2, 26 * k, 6 * k, Color(0, 0, 0, 0.35))
                var pulse := 0.45 + 0.3 * sin(anim_time * 6.0)
                Gfx.ellipse_stroke(self, 0, 2, 30 * k, 9 * k, Color(1.0, 0.5, 0.45, pulse), 2.2)
                # نوار سلامتی آرش بالای سر (صفر — فقط چشمک هشدار احیا)
                if player_hp <= 0.01:
                        var bw := 34.0
                        var by := -82.0
                        Gfx.rr_fill(self, -bw / 2 - 1.5, by - 1.5, bw + 3, 7, 3, Color(0, 0, 0, 0.55))
                        Gfx.rr_fill(self, -bw / 2, by, 2.0, 4.2, 2, Color(0.878, 0.294, 0.227))
                return
        # حلقهٔ شلیک سریع (خط ۴۲۴۴)
        if rapid_left > 0:
                var a := 0.4 + 0.3 * sin(anim_time * 10)
                var ring := Color(1, 0.847, 0.451, a)
                if gold_ammo:
                        ring = Color(1, 0.86, 0.4, a)
                Gfx.ellipse_stroke(self, 0, 1, 14 * k, 5 * k, ring, 2)
        # ---- v0.3.5 §2 — نوار سلامتی آرش بالای سر (تنها نمایش سلامتی — پس از حذف
        # قرص بالای صفحه؛ همیشه نمایان تا بازیکن همیشه وضعیت خودش را ببیند) ----
        if player_hp > 0.0:
                var bw := 34.0
                var by := -82.0
                var r2 := clampf(player_hp / maxf(1.0, player_max), 0.0, 1.0)
                Gfx.rr_fill(self, -bw / 2 - 1.5, by - 1.5, bw + 3, 7, 3, Color(0, 0, 0, 0.55))
                var fill := Color(0.435, 0.808, 0.384) if r2 > 0.5 else (Color(0.906, 0.71, 0.227) if r2 > 0.25 else Color(0.878, 0.294, 0.227))
                Gfx.rr_fill(self, -bw / 2, by, bw * r2, 4.2, 2, fill)
                # چشمک ملایم در حالت محافظت (بازخورد i-frame — بخش ۴)
                if iframe > 0.0 and int(anim_time * 14.0) % 2 == 0:
                        Gfx.ellipse_stroke(self, 0, -33, 16 * k, 6 * k, Color(1, 0.6, 0.55, 0.5), 1.6)
