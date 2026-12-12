class_name PlacementGhost
extends Node2D
## v0.2.9 بند ۶ — پیش‌نمایش نصب برجک (فقط حین حالت نصب دیده می‌شود):
##   · شبحِ نیمه‌شفاف خودِ برجک با لنگر «کف پایه» در محل اشاره — سبز (مجاز) / قرمز (غیرمجاز)
##   · نوار سبزِ زمینِ مجاز + مناطق غیرمجاز (اطراف برج، چاله‌ها، دایرهٔ برجک‌های موجود)
##   · حلقهٔ بردِ همان برجک تا بازیکن بداند کجا مؤثر است
## هیچ منطقی این‌جا نیست — فقط نمایش وضعیتِ world.placing (مسئولیت مشخص، بند ۸)

var world: Node = null
var tex: Texture2D = null
var tdef: Dictionary = {}          # ورودی TURRET_SPRITES برای نوع انتخاب‌شده
var _last_kind := ""
var reject_flash := 0.0            # v0.3.1 — فلش شدید قرمز هنگام تأیید ناموفق (بخش ۱۷.۲)

func _ready() -> void:
        visible = false

func _process(delta: float) -> void:
        reject_flash = maxf(0.0, reject_flash - delta * 2.6)
        var on: bool = world != null and world.placing.is_empty() == false and world.can_play()
        if visible != on:
                visible = on
        if on:
                queue_redraw()

func _draw() -> void:
        if world == null or world.placing.is_empty():
                return
        var kind := str(world.placing.get("type", ""))
        var is_trap := kind == "mine" or kind == "blade"
        if kind == "" or (not is_trap and not TFTD.TURRETS.has(kind)):
                return
        var p: Vector2 = world.placing.get("pos", Vector2(TFTD.TOWER_X, TFTD.GROUND_Y))
        var valid := bool(world.placing.get("valid", false))
        if is_trap:
                _draw_trap(p, valid, kind)
                return
        # v0.3.1 بخش ۱۷.۲ — نوار مجاز = فقط جدول کنار خیابان (نه وسط جاده)
        var y0 := TFTD.GROUND_Y + float(TFTD.BALANCE.placement_y_min)
        var y1 := TFTD.GROUND_Y + float(TFTD.BALANCE.placement_y_max)

        # ---- زمین مجاز (نوار سبز ملایم) — v0.3.1 در کل عرض جهان، فقط روی جدول ----
        draw_rect(Rect2(26.0, y0, TFTD.WORLD_W - 52.0, y1 - y0), Color(0.42, 0.85, 0.5, 0.14))
        draw_line(Vector2(26.0, y0), Vector2(TFTD.WORLD_W - 26.0, y0), Color(0.42, 0.85, 0.5, 0.5), 1.8, true)
        draw_line(Vector2(26.0, y1), Vector2(TFTD.WORLD_W - 26.0, y1), Color(0.42, 0.85, 0.5, 0.35), 1.2, true)
        # ---- غیرمجاز: کل جاده (مسیر زامبی‌ها) — تیره‌کنندهٔ ملایم ----
        draw_rect(Rect2(26.0, TFTD.GROUND_Y - 60.0, TFTD.WORLD_W - 52.0, y0 - (TFTD.GROUND_Y - 60.0)),
                Color(0.9, 0.3, 0.25, 0.10))

        # ---- غیرمجاز: اطراف پایهٔ برج ----
        var bx := TFTD.TOWER_BASE_HALF + 34.0
        draw_rect(Rect2(TFTD.TOWER_X - bx, y0, bx * 2.0, y1 - y0), Color(0.9, 0.3, 0.25, 0.16))

        # ---- غیرمجاز: چاله‌ها ----
        if world.scenery != null:
                for pd in world.scenery.puddles:
                        var pw := float(pd.w) / 2.0 + 8.0
                        draw_rect(Rect2(float(pd.x) - pw, y0, pw * 2.0, y1 - y0), Color(0.9, 0.3, 0.25, 0.14))

        # ---- غیرمجاز: دایرهٔ برجک‌های موجود (جایگاه پر) ----
        for t in world.turrets:
                if is_instance_valid(t):
                        draw_circle(t.position, 44.0, Color(0.9, 0.3, 0.25, 0.12))
                        draw_arc(t.position, 44.0, 0, TAU, 40, Color(0.9, 0.3, 0.25, 0.4), 1.2, true)

        # ---- حلقهٔ برد برجک انتخابی ----
        var rng := float(TFTD.TURRETS[kind].range)
        draw_arc(p, rng, 0, TAU, 72, Color(0.55, 0.75, 1.0, 0.22), 1.6, true)
        draw_arc(p, rng, 0, TAU, 72, Color(0.55, 0.75, 1.0, 0.08), 5.0, true)

        # ---- دیسک انتخاب زیر برجک (خوانا در روز و شب) + پالس ملایم ----
        # v0.3.1 — فلش قرمز شدید هنگام تأیید ناموفق تا «نه» کاملاً دیده شود
        var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 1000.0 * 4.0)
        var dc := Color(0.45, 0.95, 0.55, 0.40 * pulse) if valid else Color(0.95, 0.35, 0.3, 0.40 * pulse)
        if reject_flash > 0.0:
                dc = Color(1.0, 0.22, 0.18, 0.75 * reject_flash)
        var dr := 30.0 + (10.0 * reject_flash if reject_flash > 0.0 else 0.0)
        Gfx.ellipse_fill(self, p.x, p.y, dr, dr * 0.34, dc)
        Gfx.ellipse_stroke(self, p.x, p.y, dr, dr * 0.34,
                Color(dc.r, dc.g, dc.b, 0.9), 2.4)

        # ---- شبح برجک با لنگر پایه (سبز/قرمز) ----
        _ensure_tex(kind)
        if tex != null:
                var sd: Dictionary = tdef
                var sc := float(sd.scale)
                var side := 1.0 if p.x < TFTD.TOWER_X else -1.0
                # رنگ روشن‌کننده (بیش از ۱) — شبح در شب هم کاملاً خوانا می‌شود
                var col := Color(1.5, 2.1, 1.55, 0.95) if valid else Color(2.1, 1.05, 0.95, 0.95)
                draw_set_transform_matrix(Gfx.mtx(p, 0, sc * side, sc))
                # offset = لنگر پایه (همان منطق Sprite2D) — کف پایه روی محل اشاره
                var off: Vector2 = sd.off
                draw_texture(tex, Vector2(float(off.x) - 320.0, float(off.y) - 320.0), col)
                draw_set_transform_matrix(Transform2D())
        # نشانگر تماس پایه — دایرهٔ کوچک روی زمین
        var mc := Color(0.55, 1.0, 0.62, 0.9) if valid else Color(1.0, 0.4, 0.35, 0.9)
        draw_arc(p, 7.0, 0, TAU, 24, mc, 2.0, true)
        draw_circle(p, 2.4, mc)

## v0.3.4 §5 — پیش‌نمایش مین/تیغ: نوار مجاز = جاده + جدول؛ شبح برداری هم‌سبک PlacedTrap
func _draw_trap(p: Vector2, valid: bool, kind: String) -> void:
        var y0 := TFTD.GROUND_Y - 34.0
        var y1 := TFTD.GROUND_Y + float(TFTD.BALANCE.placement_y_max)
        # نوار مجاز تله (روی مسیر زامبی‌ها)
        draw_rect(Rect2(26.0, y0, TFTD.WORLD_W - 52.0, y1 - y0),
                Color(0.42, 0.85, 0.5, 0.12) if kind == "blade" else Color(0.95, 0.62, 0.3, 0.12))
        draw_line(Vector2(26.0, y0), Vector2(TFTD.WORLD_W - 26.0, y0),
                Color(0.42, 0.85, 0.5, 0.45) if kind == "blade" else Color(0.95, 0.62, 0.3, 0.45), 1.8, true)
        draw_line(Vector2(26.0, y1), Vector2(TFTD.WORLD_W - 26.0, y1),
                Color(0.42, 0.85, 0.5, 0.3) if kind == "blade" else Color(0.95, 0.62, 0.3, 0.3), 1.2, true)
        # غیرمجاز: پایهٔ برج (پناهگاه) + نزدیکی تله‌ها/برجک‌ها
        draw_rect(Rect2(TFTD.TOWER_X - 96.0, y0, 192.0, y1 - y0), Color(0.9, 0.3, 0.25, 0.16))
        for tr in world.traps:
                if is_instance_valid(tr):
                        draw_line(Vector2(tr.position.x - 30.0, y0), Vector2(tr.position.x - 30.0, y1),
                                Color(0.9, 0.3, 0.25, 0.28), 2.0, true)
                        draw_line(Vector2(tr.position.x + 30.0, y0), Vector2(tr.position.x + 30.0, y1),
                                Color(0.9, 0.3, 0.25, 0.28), 2.0, true)
        for t in world.turrets:
                if is_instance_valid(t):
                        draw_line(Vector2(t.position.x - 34.0, y0), Vector2(t.position.x - 34.0, y1),
                                Color(0.9, 0.3, 0.25, 0.28), 2.0, true)
                        draw_line(Vector2(t.position.x + 34.0, y0), Vector2(t.position.x + 34.0, y1),
                                Color(0.9, 0.3, 0.25, 0.28), 2.0, true)
        # شبح — همان رسم برداری PlacedTrap (شفاف‌تر) در دو رنگ مجاز/غیرمجاز
        var col := Color(0.62, 1.0, 0.68, 0.85) if valid else Color(1.0, 0.45, 0.4, 0.85)
        if reject_flash > 0.0:
                col = Color(1.0, 0.22, 0.18, 0.9)
        draw_set_transform_matrix(Gfx.mtx(Vector2(p.x, p.y), 0, 1.0, 1.0))
        if kind == "mine":
                Gfx.ellipse_fill(self, 0, 0, 11.0, 4.6, Color(col.r, col.g, col.b, 0.35))
                draw_arc(Vector2(0, 0), 10.0, 0, TAU, 20, col, 1.6, true)
                draw_circle(Vector2(0, -5), 2.6, col)
                draw_circle(Vector2(0, -5), 5.4, Color(col.r, col.g, col.b, 0.18))
        else:
                var hw := float(TFTD.BALANCE.blade_half_w)
                draw_line(Vector2(-hw - 4, 1), Vector2(hw + 4, 1), col, 1.4, true)
                for k in range(6):
                        var xk := -hw + float(k) * (2.0 * hw / 5.0)
                        draw_line(Vector2(xk - 3.5, 0), Vector2(xk + 3.5, 0), Color(col.r, col.g, col.b, 0.7), 2.4, true)
                        draw_line(Vector2(xk - 1.5, -1), Vector2(xk + 2.0, -8.0 - 2.0 * float(k % 2)), col, 2.0, true)
        draw_set_transform_matrix(Transform2D())
        # حلقهٔ برد اثر (مین) / پهنای اثر (تیغ)
        if kind == "mine":
                draw_arc(Vector2(p.x, p.y), float(TFTD.BALANCE.mine_radius), 0, TAU, 60,
                        Color(0.95, 0.62, 0.3, 0.2), 1.6, true)
        else:
                draw_line(Vector2(p.x - float(TFTD.BALANCE.blade_half_w), p.y - 12), Vector2(p.x - float(TFTD.BALANCE.blade_half_w), p.y + 8),
                        Color(0.55, 0.75, 1.0, 0.3), 1.4, true)
                draw_line(Vector2(p.x + float(TFTD.BALANCE.blade_half_w), p.y - 12), Vector2(p.x + float(TFTD.BALANCE.blade_half_w), p.y + 8),
                        Color(0.55, 0.75, 1.0, 0.3), 1.4, true)
        # دیسک انتخاب + نشانگر پایه
        var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 1000.0 * 4.0)
        var dc := Color(0.45, 0.95, 0.55, 0.40 * pulse) if valid else Color(0.95, 0.35, 0.3, 0.40 * pulse)
        if reject_flash > 0.0:
                dc = Color(1.0, 0.22, 0.18, 0.75 * reject_flash)
        var dr := 26.0 + (10.0 * reject_flash if reject_flash > 0.0 else 0.0)
        Gfx.ellipse_fill(self, p.x, p.y, dr, dr * 0.34, dc)
        var mc := Color(0.55, 1.0, 0.62, 0.9) if valid else Color(1.0, 0.4, 0.35, 0.9)
        draw_arc(p, 7.0, 0, TAU, 24, mc, 2.0, true)
        draw_circle(p, 2.4, mc)

func _ensure_tex(kind: String) -> void:
        if kind == _last_kind and tex != null:
                return
        _last_kind = kind
        tex = null
        tdef = {}
        if not TFTD.TURRET_SPRITES.has(kind):
                return
        var sd: Dictionary = TFTD.TURRET_SPRITES[kind]
        var path := "%s/sprite_001.png" % str(sd.dir)
        if ResourceLoader.exists(path) or FileAccess.file_exists(path):
                tex = load(path)
                tdef = sd
