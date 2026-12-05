class_name PlayerArash
extends Node2D
## آرش — شخصیت بازیکن با اسپرایت‌های کاربر: دقیقاً ۶ فریم Walk موجود (بدون فریم جدید).
## ایستادن = فریم ثابت sprite_001 (طبق قاعدهٔ کاربر: Idle تولید نمی‌شود).
## اسپرایت رو به راست است؛ با جهت هدف‌گیری آینه می‌شود.
## فاز ۲: اسلحه بر اساس سلاحِ در دست رسم می‌شود (کلت/شاتگان/مسلسل — هندسهٔ مرجع خط ۴۳۳۲).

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

class Gun extends Node2D:
        var owner_player: PlayerArash = null
        func _draw() -> void:
                var p := owner_player
                if p == null:
                        return
                var OUT := Color(0.031, 0.047, 0.078, 0.55)
                var wid := "pistol"
                var barrel := 18.0
                if p.get_parent() != null and "economy" in p.get_parent():
                        var w: Node = p.get_parent()
                        if w.economy != null:
                                wid = w.economy.current_weapon
                barrel = float(TFTD.WEAPONS[wid].barrel)
                # تبدیل: بام → زانوی اسلحه (0,-17) → چرخش به سمت هدف → لگد
                var M := Gfx.mtx(Vector2(0, -17), 0) * Gfx.mtx(Vector2.ZERO, p.aim_angle) * Gfx.mtx(Vector2(-p.recoil * 3, 0), 0)
                draw_set_transform_matrix(M)
                # بازوی جلو (شانه → گریپ) زیر اسلحه
                draw_line(Vector2(-1, -4.6), Vector2(4.5, 1.2), OUT, 5.2, true)
                draw_line(Vector2(-1, -4.6), Vector2(4.5, 1.2), Color(0.239, 0.427, 0.71), 3.8, true)
                draw_circle(Vector2(4.8, 1.4), 2, Color(0.941, 0.769, 0.604))
                if wid == "pistol":
                        # بدنهٔ کلت (خط ۴۳۳۲)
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
                # شعلهٔ دهانه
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
        sprite = Sprite2D.new()
        if frames.size() > 0:
                sprite.texture = frames[0]
        # برش محتوایی: مرکز بدن ~x=305، کف پا ~y=608 (در فضای ۶۴۰×۶۴۰)
        sprite.offset = Vector2(15, -288)
        sprite.scale = Vector2(TFTD.ARASH_SCALE, TFTD.ARASH_SCALE)
        add_child(sprite)
        gun = Gun.new()
        gun.owner_player = self
        add_child(gun)

func tick(dt: float, move: int) -> void:
        moving = move != 0
        if moving:
                walk_t += dt * 8.0
                if frames.size() > 0:
                        sprite.texture = frames[int(walk_t) % frames.size()]
        else:
                walk_t = 0.0
                if frames.size() > 0:
                        sprite.texture = frames[0]
        # v0.2.2 بخش ۱۰ — جهت نگاه فقط براساس جهت واقعی حرکت تعیین می‌شود:
        #  · نزدیک‌شدن به لبهٔ برج جهت را عوض نمی‌کند
        #  · توقف شخصیت (move=0) جهتِ قبلی را نگه می‌دارد
        #  · زاویهٔ اسلحه/هدف‌گیری دیگر روی بدن اثر نمی‌گذارد (اسلحه مستقل می‌چرخد)
        if move > 0:
                face_dir = 1
        elif move < 0:
                face_dir = -1
        sprite.flip_h = face_dir < 0
        gun.queue_redraw()

func _draw() -> void:
        # سایه روی بام
        Gfx.ellipse_fill(self, 0, 1, 11, 3, Color(0, 0, 0, 0.3))
        # حلقهٔ شلیک سریع (خط ۴۲۴۴)
        if rapid_left > 0:
                var a := 0.4 + 0.3 * sin(anim_time * 10)
                var ring := Color(1, 0.847, 0.451, a)
                if gold_ammo:
                        ring = Color(1, 0.86, 0.4, a)
                Gfx.ellipse_stroke(self, 0, 1, 14, 5, ring, 2)
