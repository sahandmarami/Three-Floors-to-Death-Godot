class_name Gfx
## ابزارهای رسم و کمکی — معادل توابع کمکی Canvas مرجع (faNum/rand/mixHex/rr/circle و...)
## همهٔ توابع استاتیک‌اند و CanvasItem مقصد را به‌عنوان پارامتر می‌گیرند.

# ---- مولد تصادفی با بذر ثابت ۱۳۷۹ — عین srand مرجع (خط ۱۵۸) تا منظره دقیقاً یکی باشد ----
static var _seed := 1379

# فونت‌های مشترک رسم (در world._ready بارگذاری می‌شوند)
static var FONT_BOLD: Font = null
static var FONT_BLACK: Font = null

static func srand_reset() -> void:
        _seed = 1379

static func srand() -> float:
        _seed = int((_seed * 16807) % 2147483647)
        return float(_seed - 1) / 2147483646.0

static func srange(a: float, b: float) -> float:
        return a + srand() * (b - a)

# ---- ارقام فارسی (خط ۱۵۱) ----
static func fa_num(n) -> String:
        var fa := "۰۱۲۳۴۵۶۷۸۹"
        var s := str(n)
        var out := ""
        for ch in s:
                if ch >= "0" and ch <= "9":
                        match ch:
                                "0": out += fa[0]
                                "1": out += fa[1]
                                "2": out += fa[2]
                                "3": out += fa[3]
                                "4": out += fa[4]
                                "5": out += fa[5]
                                "6": out += fa[6]
                                "7": out += fa[7]
                                "8": out += fa[8]
                                "9": out += fa[9]
                else:
                        out += ch
        return out

# ---- ترکیب دو رنگ با ضریب روز/شب — معادل mixHex (خط ۲۱۸۶) ----
static func mix(a: Color, b: Color, t: float) -> Color:
        return Color(
                a.r + (b.r - a.r) * t,
                a.g + (b.g - a.g) * t,
                a.b + (b.b - a.b) * t,
                a.a + (b.a - a.a) * t)

## شبیه‌ساز _zsh مرجع (خط ۲۸۵۹): تیره/روشن‌کردن یک رنگ
static func shade(c: Color, m: float) -> Color:
        return Color(minf(c.r * m, 1.0), minf(c.g * m, 1.0), minf(c.b * m, 1.0), c.a)

# ---- ماتریس تبدیل هم‌ارز ctx.translate/rotate/scale ----
## نام mtx (نه tr) تا با متد ترجمهٔ Object.tr تداخل نکند
static func mtx(off: Vector2, rot: float, sx: float = 1.0, sy: float = 1.0) -> Transform2D:
        var c := cos(rot)
        var s := sin(rot)
        return Transform2D(Vector2(c * sx, s * sx), Vector2(-s * sy, c * sy), off)

# ---- مستطیل گرد — معادل rr مرجع (خط ۲۱۷۲) ----
static func rr_points(x: float, y: float, w: float, h: float, r: float, seg := 4) -> PackedVector2Array:
        r = minf(r, minf(w, h) * 0.5)
        var pts := PackedVector2Array()
        var arcs := [
                [Vector2(x + w - r, y + r), -PI * 0.5, 0.0],
                [Vector2(x + w - r, y + h - r), 0.0, PI * 0.5],
                [Vector2(x + r, y + h - r), PI * 0.5, PI],
                [Vector2(x + r, y + r), PI, PI * 1.5],
        ]
        for a in arcs:
                var center: Vector2 = a[0]
                var a0: float = a[1]
                var a1: float = a[2]
                for i in range(seg + 1):
                        var ang := a0 + (a1 - a0) * float(i) / float(seg)
                        pts.append(center + Vector2(cos(ang), sin(ang)) * r)
        return pts

static func rr_fill(it: CanvasItem, x: float, y: float, w: float, h: float, r: float, col: Color) -> void:
        it.draw_colored_polygon(rr_points(x, y, w, h, r), col)

static func rr_stroke(it: CanvasItem, x: float, y: float, w: float, h: float, r: float, col: Color, width: float) -> void:
        var pts := rr_points(x, y, w, h, r)
        pts.append(pts[0])
        it.draw_polyline(pts, col, width, true)

# ---- بیضی ----
static func ellipse_pts(cx: float, cy: float, rx: float, ry: float, rot := 0.0, n := 22) -> PackedVector2Array:
        var pts := PackedVector2Array()
        for i in range(n):
                var a := TAU * float(i) / float(n)
                var p := Vector2(cos(a) * rx, sin(a) * ry)
                if rot != 0.0:
                        p = p.rotated(rot)
                pts.append(Vector2(cx, cy) + p)
        return pts

static func ellipse_fill(it: CanvasItem, cx: float, cy: float, rx: float, ry: float, col: Color, rot := 0.0, n := 22) -> void:
        it.draw_colored_polygon(ellipse_pts(cx, cy, rx, ry, rot, n), col)

static func ellipse_stroke(it: CanvasItem, cx: float, cy: float, rx: float, ry: float, col: Color, width: float, rot := 0.0, n := 30) -> void:
        var pts := ellipse_pts(cx, cy, rx, ry, rot, n)
        pts.append(pts[0])
        it.draw_polyline(pts, col, width, true)

# ---- بزیه درجه ۲ و ۳ ----
static func qpts(a: Vector2, c: Vector2, b: Vector2, n := 10) -> PackedVector2Array:
        var pts := PackedVector2Array()
        for i in range(n + 1):
                var t := float(i) / float(n)
                var u := 1.0 - t
                pts.append(a * (u * u) + c * (2.0 * u * t) + b * (t * t))
        return pts

static func cpts(a: Vector2, c1: Vector2, c2: Vector2, b: Vector2, n := 12) -> PackedVector2Array:
        var pts := PackedVector2Array()
        for i in range(n + 1):
                var t := float(i) / float(n)
                var u := 1.0 - t
                pts.append(a * (u * u * u) + c1 * (3.0 * u * u * t) + c2 * (3.0 * u * t * t) + b * (t * t * t))
        return pts

static func qpoly_fill(it: CanvasItem, a: Vector2, c: Vector2, b: Vector2, col: Color) -> void:
        var pts := qpts(a, c, b, 12)
        pts.append(a)
        it.draw_colored_polygon(pts, col)

# ---- هالهٔ نور دو لایه (جایگزین گرادیان شعاعی مرجع — سبک خط ۴۱۹۴) ----
static func glow(it: CanvasItem, pos: Vector2, r: float, col: Color, a: float) -> void:
        var halo := Color(col.r, col.g, col.b, a * 0.28)
        it.draw_circle(pos, r * 2.4, halo)
        var core := Color(col.r, col.g, col.b, a)
        it.draw_circle(pos, r, core)

# ---- روبان چندرنگ عمودی (جایگزین گرادیان آسمان/زمین با رنگ رأس‌ها) ----
static func vgradient(it: CanvasItem, x: float, y0: float, y1: float, w: float, c0: Color, c1: Color) -> void:
        var pts := PackedVector2Array([Vector2(x, y0), Vector2(x + w, y0), Vector2(x + w, y1), Vector2(x, y1)])
        var cols := PackedColorArray([c0, c0, c1, c1])
        it.draw_polygon(pts, cols)

static func vgradient4(it: CanvasItem, x: float, y0: float, y1: float, w: float, stops: Array, cols: Array) -> void:
        ## stops: آرایهٔ ضرایب ۰..۱ صعودی؛ cols هم‌طول stops — هر باند خطی مثل گرادیان مرجع
        for i in range(stops.size() - 1):
                var s0: float = stops[i]
                var s1: float = stops[i + 1]
                var ya := y0 + (y1 - y0) * s0
                var yb := y0 + (y1 - y0) * s1
                var pts := PackedVector2Array([Vector2(x, ya), Vector2(x + w, ya), Vector2(x + w, yb), Vector2(x, yb)])
                var cc := PackedColorArray([cols[i], cols[i], cols[i + 1], cols[i + 1]])
                it.draw_polygon(pts, cc)

# ---- خط‌چین دستی (جایگزین setLineDash) ----
static func dashed_line(it: CanvasItem, a: Vector2, b: Vector2, col: Color, width: float, dash := 5.0, gap := 4.0) -> void:
        var ln := a.distance_to(b)
        if ln < 1.0:
                return
        var dir := (b - a) / ln
        var t := 0.0
        while t < ln:
                var t2 := minf(t + dash, ln)
                it.draw_line(a + dir * t, a + dir * t2, col, width, true)
                t = t2 + gap
