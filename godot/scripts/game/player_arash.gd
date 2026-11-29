class_name PlayerArash
extends Node2D
## آرش — شخصیت بازیکن با اسپرایت‌های کاربر: دقیقاً ۶ فریم Walk موجود (بدون فریم جدید).
## ایستادن = فریم ثابت sprite_001 (طبق قاعدهٔ کاربر: Idle تولید نمی‌شود).
## اسپرایت رو به راست است؛ با جهت هدف‌گیری آینه می‌شود.
## اسلحهٔ کلت با همان هندسهٔ مرجع (خط ۴۳۳۲) می‌چرخد و شلیک/لگد/شعلهٔ دهانه دارد.

var frames: Array[Texture2D] = []
var sprite: Sprite2D
var gun: Gun
var aim_angle := -PI / 2
var recoil := 0.0
var fire_flash := 0.0
var rapid_left := 0.0
var moving := false
var walk_t := 0.0
var dayness := 0.0
var anim_time := 0.0

class Gun extends Node2D:
        var owner_player: PlayerArash = null
        func _draw() -> void:
                var p := owner_player
                if p == null:
                        return
                var OUT := Color(0.031, 0.047, 0.078, 0.55)
                # تبدیل: بام → زانوی اسلحه (0,-17) → چرخش به سمت هدف → لگد
                var M := Gfx.mtx(Vector2(0, -17), 0) * Gfx.mtx(Vector2.ZERO, p.aim_angle) * Gfx.mtx(Vector2(-p.recoil * 3, 0), 0)
                draw_set_transform_matrix(M)
                # بازوی جلو (شانه → گریپ) زیر اسلحه
                draw_line(Vector2(-1, -4.6), Vector2(4.5, 1.2), OUT, 5.2, true)
                draw_line(Vector2(-1, -4.6), Vector2(4.5, 1.2), Color(0.239, 0.427, 0.71), 3.8, true)
                draw_circle(Vector2(4.8, 1.4), 2, Color(0.941, 0.769, 0.604))
                # بدنهٔ کلت (خط ۴۳۳۲)
                draw_rect(Rect2(-4, -2.5, 9, 5), Color("#2b2f38"))
                draw_rect(Rect2(5, -2, 13, 4), Color("#454b57"))
                draw_rect(Rect2(-4.6, -0.8, 2.2, 2), Color("#c9a24e"))
                # شعلهٔ دهانه
                if p.fire_flash > 0:
                        var a := p.fire_flash / 0.07
                        draw_circle(Vector2(18 + 12, 0), 5.0 * (0.6 + 0.4 * a), Color(1, 0.941, 0.667, a))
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
        # نگاه به سمت هدف (اسپرایت پایه رو به راست است)
        sprite.flip_h = cos(aim_angle) < 0.0
        gun.queue_redraw()

func _draw() -> void:
        # سایه روی بام
        Gfx.ellipse_fill(self, 0, 1, 11, 3, Color(0, 0, 0, 0.3))
        # حلقهٔ شلیک سریع (خط ۴۲۴۴)
        if rapid_left > 0:
                var a := 0.4 + 0.3 * sin(anim_time * 10)
                Gfx.ellipse_stroke(self, 0, 1, 14, 5, Color(1, 0.847, 0.451, a), 2)
