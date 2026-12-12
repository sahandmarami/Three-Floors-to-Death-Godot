class_name GroundStrip
extends Node2D
## v0.3.0 — نوار خیابان جهان (دستور بند ۱۵/۱۱):
## پس‌زمینهٔ ویدیویی روز/شب «لایهٔ اصلی محیط» است ولی قاب ویدیو با دوربین جابه‌جا
## نمی‌شود (پس‌زمینهٔ دور). منطقهٔ خیابانِ ویدیو (نوار پایین قاب) باید در فضای جهان
## اسکرول کند تا پاهای آرش/زامبی‌ها/برجک‌ها نسبت به زمین درست بنشیند — این لایه همان
## نوار خیابان واقعی است: از افق ویدیو تا پایین قاب، در کل عرض WORLD_W.
## رنگ‌ها از خود ویدیوهای کاربر نمونه‌برداری شده (روز/شب) و با dayness هم‌گذر می‌کنند
## تا مرز افق یک‌دست دیده شود. اگر ویدیو در دسترس نیست، این لایه خاموش می‌شود و
## محیط برنامه‌ای (Scenery) خودکار برمی‌گردد.
## هیچ بافت جدیدی ساخته نمی‌شود — همه‌چیز برداری و تطبیق‌پذیر با رنگ ویدیو.

var world: Node = null
var dayness := 0.0

# رنگ‌های نمونه‌برداری‌شده از فریم‌های ویدیوی کاربر (۹۶۰×۵۴۰ → قاب ۵۶۰)
# روز: خاکستری-قهوه‌ای آسفالت فرسوده | شب: آبی-خاکستری سرد
const DAY_FAR := Color(0.356, 0.310, 0.239)      # لبهٔ دور خیابان (نزدیک افق)
const DAY_MID := Color(0.305, 0.264, 0.205)      # بدنهٔ خیابان
const DAY_NEAR := Color(0.275, 0.247, 0.193)     # نزدیک لبهٔ پایین
const NIGHT_FAR := Color(0.186, 0.235, 0.265)
const NIGHT_MID := Color(0.134, 0.177, 0.212)
const NIGHT_NEAR := Color(0.134, 0.175, 0.192)

# v0.3.6 §2 — STRIP_TOP از اندازه‌گیری واقعی فریم‌های ویدیو (۴۸۰p→۵۶۰):
# لبهٔ دور خیابان در ویدیو ≈ ردیف ۴۴۸ → در قاب ۵۶۰ ≈ ۴۶۶ (۴۴۸×۵۶۰/۵۴۰=۴۶۴٫۹).
# مقدار قبلی ۴۴۲ = ردیف ۴۲۶ ویدیو — پایِ ساختمان‌های ویدیو را می‌پوشاند (گزارش
# کاربر: «نوار زمین آسمان/ساختمان‌های پس‌زمینهٔ ویدیویی را نپوشاند»). حالا نوار فقط
# از لبهٔ دور خیابانِ خود ویدیو به پایین را می‌گیرد؛ جدول (curb) با SEAM_H روی
# سطح پای شخصیت‌ها (GROUND_Y) می‌نشیند.
const STRIP_TOP := 466.0                # افق خیابان — هم‌تراز لبهٔ دور خیابان ویدیو
const SEAM_H := 26.0                    # گذار نرم تا افق ویدیو

var _rng_seed := 90210
var _cracks: Array = []                 # {x, w, dy, a}
var _pebbles: Array = []                # {x, dy, r}
var _patches: Array = []                # {x, w, dy, a}

func _ready() -> void:
        # عناصر ثابت زمین با بذر ثابت = همان خیابان همیشگی (هم‌روال Scenery مرجع)
        var rs := RandomNumberGenerator.new()
        rs.seed = _rng_seed
        for i in range(46):
                _cracks.append({"x": rs.randf_range(30.0, TFTD.WORLD_W - 30.0),
                        "w": rs.randf_range(18.0, 74.0), "dy": rs.randf_range(18.0, 108.0),
                        "a": rs.randf_range(0.05, 0.13)})
        for i in range(60):
                _pebbles.append({"x": rs.randf_range(20.0, TFTD.WORLD_W - 20.0),
                        "dy": rs.randf_range(14.0, 110.0), "r": rs.randf_range(0.7, 1.9)})
        for i in range(14):
                _patches.append({"x": rs.randf_range(40.0, TFTD.WORLD_W - 40.0),
                        "w": rs.randf_range(46.0, 130.0), "dy": rs.randf_range(30.0, 100.0),
                        "a": rs.randf_range(0.04, 0.09)})

func _draw() -> void:
        if world == null or not visible:
                return
        var d := dayness
        var far := Color(NIGHT_FAR.r + (DAY_FAR.r - NIGHT_FAR.r) * d,
                NIGHT_FAR.g + (DAY_FAR.g - NIGHT_FAR.g) * d,
                NIGHT_FAR.b + (DAY_FAR.b - NIGHT_FAR.b) * d)
        var near := Color(NIGHT_NEAR.r + (DAY_NEAR.r - NIGHT_NEAR.r) * d,
                NIGHT_NEAR.g + (DAY_NEAR.g - NIGHT_NEAR.g) * d,
                NIGHT_NEAR.b + (DAY_NEAR.b - NIGHT_NEAR.b) * d)
        # بدنهٔ خیابان — گرادیان نرم از افق تا پایین قاب (امضای Gfx: x, y0, y1, width)
        # v0.3.1 بخش ۱۷.۱: خیابان جهانِ اسکرول‌شونده از مرز دورِ افق **کاملاً مات** است؛
        # گذار شفافِ قبلی که خیابانِ ثابتِ ویدیو را نشان می‌داد حذف شد — همان لغزشِ
        # «برج/خیابان نسبت به پس‌زمینه» از همان‌جا می‌آمد. حالا فقط آسمان و ساختمان‌های
        # دورِ ویدیو (بالای افق، پارالاکس دور) ثابت می‌مانند و خیابان+برج هر دو با
        # سرعت واقعی جهان اسکرول می‌کنند (motion_scale=۱).
        var far_fog := Color(
                minf(1.0, far.r + 0.045), minf(1.0, far.g + 0.045), minf(1.0, far.b + 0.04))
        Gfx.vgradient(self, -40.0, STRIP_TOP, TFTD.H,
                TFTD.WORLD_W + 80.0, far_fog, near)
        # ترک‌ها + وصله‌ها + سنگ‌ریزه — پارچهٔ آسفالت فرسودهٔ محل
        for p in _patches:
                Gfx.ellipse_fill(self, float(p.x), TFTD.GROUND_Y + float(p.dy) - 34.0,
                        float(p.w) / 2.0, 9.0, Color(0, 0, 0, float(p.a)))
        for c in _cracks:
                var y0 := TFTD.GROUND_Y + float(c.dy) - 34.0
                draw_line(Vector2(float(c.x), y0), Vector2(float(c.x) + float(c.w), y0 + 3.0),
                        Color(0, 0, 0, float(c.a)), 1.3, true)
                draw_line(Vector2(float(c.x) + float(c.w) * 0.4, y0),
                        Vector2(float(c.x) + float(c.w) * 0.55, y0 + 5.0),
                        Color(0, 0, 0, float(c.a) * 0.8), 1.0, true)
        for p2 in _pebbles:
                draw_circle(Vector2(float(p2.x), TFTD.GROUND_Y + float(p2.dy) - 34.0),
                        float(p2.r), Color(0, 0, 0, 0.14))
                draw_circle(Vector2(float(p2.x), TFTD.GROUND_Y + float(p2.dy) - 34.0),
                        float(p2.r) * 0.6, Color(1, 1, 1, 0.05))
        # لبهٔ جدار (curb) زیر افق — جدا کردن خیابان از پیاده‌راه ویدیو
        var curb := Color(0, 0, 0, 0.16 + 0.1 * d)
        draw_rect(Rect2(-40, STRIP_TOP + SEAM_H - 2.0, TFTD.WORLD_W + 80, 3.0), curb)
        # مسیر فرسودهٔ زامبی‌ها پای برج — انتقال بصری از محیط قبلی
        var path_a := 0.26 if d > 0.5 else 0.2
        Gfx.ellipse_fill(self, TFTD.TOWER_X - 185, TFTD.GROUND_Y + 7, 172, 8.5,
                Color(0.28, 0.24, 0.18, path_a))
        Gfx.ellipse_fill(self, TFTD.TOWER_X + 185, TFTD.GROUND_Y + 7, 172, 8.5,
                Color(0.28, 0.24, 0.18, path_a))
        # برکه‌های مخصوص نصب برجک (از دادهٔ Scenery) — روی خیابان می‌درخشند
        if world.get("scenery") != null:
                for p3 in world.scenery.puddles:
                        var sh := 0.5 + 0.5 * sin(world.anim_time * 1.3 + float(p3.x))
                        if d > 0.5:
                                Gfx.ellipse_fill(self, float(p3.x), TFTD.GROUND_Y + 8,
                                        float(p3.w) / 2.0, 5.0, Color(0.549, 0.745, 0.922, 0.16))
                        else:
                                Gfx.ellipse_fill(self, float(p3.x), TFTD.GROUND_Y + 8,
                                        float(p3.w) / 2.0, 5.0, Color(0.471, 0.588, 0.804, 0.10))
                        var ref_a := (1.0 - d) * (0.05 + sh * 0.05) + d * 0.07
                        draw_rect(Rect2(float(p3.x) - 1.2, TFTD.GROUND_Y + 3, 2.4, 9),
                                Color(0.745, 0.882, 1.0, ref_a))
