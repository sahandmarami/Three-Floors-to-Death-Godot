class_name SceneBackdrop
extends CanvasLayer
## v0.2.8 بند ۴ — پس‌زمینهٔ متحرک محیط گیم‌پلی فصل ۱ (روز/شب) از دارایی‌های کاربر:
##   · دو ویدیوی ۱۶ ثانیه‌ای Loop کاربر: «حالت روز» هنگام روز، «حالت شب» هنگام شب
##   · کراس‌فید نرم بر اساس dayness (بدون پرش ناگهانی — هم‌گام با گذر روز/شب بازی)
##   · فقط ویدیوی زمان فعلی decode می‌شود: ویدیوی غیرفعال pause (صرفهٔ CPU/باتری)
##   · بارگذاری تنبل: استریم شب فقط اولین باری که شب فرا می‌رسد ساخته می‌شود
##   · پوشش کامل قاب ۹۶۰×۵۶۰ با حفظ نسبت ۱۶:۹ (برش متقارن ۱۷٫۸px — بدون کشیدگی)
##   · v0.3.0 — CanvasLayer(−۱۰): مستقل از دوربین دنبال‌کننده؛ ویدیو «لایهٔ اصلی
##     محیط» می‌ماند و همیشه قاب را کامل پر می‌کند؛ خیابانِ گیم‌پلی روی آن با
##     GroundStrip در فضای جهان اسکرول می‌شود (نواحی مهم: بام/برج/شخصیت‌ها روی همه)
##   · زیر همهٔ عناصر گیم‌پلی (شخصیت/برجک/برج/ذرات روی آن)
##   · صدا بی‌صدا (هم‌روال منو) تا با محیط صوتی خودِ بازی تلاقی نکند — فایل اصلی کامل است
##   · اگر فایل نبود یا decode نشد → «available=false» و محیطِ برنامه‌ای قبلی
##     (Scenery) به‌طور خودکار برمی‌گردد — هیچ چیزی نمی‌شکند
## ویدیوی سینمایی مقدمه و پس‌زمینهٔ مستقل منو دست‌نخورده‌اند (بخش ۴ درخواست کاربر).

const DAY_PATH := "res://assets/videos/bg_day.ogv"
const NIGHT_PATH := "res://assets/videos/bg_night.ogv"

var day_player: VideoStreamPlayer = null
var night_player: VideoStreamPlayer = null
var available := false
var night_loaded := false
var _active := false
var _day_on := false
var _night_on := false
# ---- محافظ FPS (بند ۴ درخواست: پخش نباید FPS را بیندازد یا هنگ کند) ----
# v0.2.9 — آستانهٔ بسیار ملایم‌تر شد: در v0.2.8 با ۶ ثانیه زیر ۲۵fps ویدیو برای
# همیشه خاموش می‌شد و «محیط قبلی» جای ویدیوهای کاربر را می‌گرفت (گزارش کاربر)؛
# روی دستگاه‌های متوسط اولین شب (کامپایل شیدر + موج) می‌توانست محافظ را فعال کند.
# حالا فقط افت واقعی و پایدار (زیر ۱۵fps به‌مدت ۱۵ ثانیه در حال بازی) ویدیو را
# تعطیل می‌کند تا بازی قابل‌اجرا بماند؛ بازی‌های سالم هرگز آن را نمی‌بینند.
const FPS_MIN := 15.0
const FPS_GRACE_SEC := 15.0
var _slow_t := 0.0
var _disabled := false

func _process(delta: float) -> void:
        if _disabled or not _active or not available:
                return
        if OS.get_environment("TFTD_NO_FPS_GUARD") != "":
                return
        var fps := Engine.get_frames_per_second()
        if fps > 0.0 and fps < FPS_MIN:
                _slow_t += delta
                if _slow_t >= FPS_GRACE_SEC:
                        _disabled = true
                        available = false
                        set_alpha_raw(0.0, 0.0)
                        _apply(day_player, false, true)
                        _apply(night_player, false, false)
                        print("[SceneBackdrop] FPS پایین (", fps, ") — بازگشت به محیط برنامه‌ای")
        else:
                _slow_t = maxf(0.0, _slow_t - delta * 2.0)

func _ready() -> void:
        layer = -10                      # زیر همهٔ محتوای جهان/HUD — هم‌الگوی MenuVideo
        day_player = _make_player(DAY_PATH)
        if day_player != null:
                add_child(day_player)
                available = true
        # v0.3.5 §4 — پیش‌بارگذاری استریم شب همین‌جا (زمان منو):
        # قبلاً استریم شب در «اولین فریمِ گذار روز→شب» با load() همگام روی رشتهٔ اصلی
        # ساخته می‌شد — روی اندروید چند ثانیه فریز واقعی هنگام شروع شب می‌ساخت.
        # حالا هزینه در منو پرداخت می‌شود و گذار شب کاملاً نرم است.
        _ensure_night()
        visible = true

func _make_player(path: String) -> VideoStreamPlayer:
        if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
                push_warning("[SceneBackdrop] ویدیو پیدا نشد: " + path)
                return null
        var st: VideoStream = load(path)
        if st == null:
                push_warning("[SceneBackdrop] استریم باز نشد: " + path)
                return null
        var p := VideoStreamPlayer.new()
        p.name = "BgPlayer_" + path.get_file().get_basename()
        p.expand = true
        # v0.3.0 — پوشش کامل قاب با نسبت ۱۶:۹ حفظ‌شده (هم‌الگوی MenuVideo):
        # عرض = ۵۶۰×۱۶/۹ ≈ ۹۹۵٫۶ → برش متقارن ۱۷٫۸px از هر طرف — بدون کشیدگی
        p.set_anchors_preset(Control.PRESET_FULL_RECT)
        p.anchor_left = 0.0
        p.anchor_right = 1.0
        p.anchor_top = 0.0
        p.anchor_bottom = 1.0
        p.offset_left = -17.8
        p.offset_right = 17.8
        p.offset_top = 0.0
        p.offset_bottom = 0.0
        p.mouse_filter = Control.MOUSE_FILTER_IGNORE
        p.volume_db = -80.0
        p.loop = true
        p.stream = st
        p.modulate.a = 0.0
        return p

## فعال/غیرفعال کل سامانه (منو = خاموش؛ داخل بازی = روشن)
func set_active(on: bool) -> void:
        _active = on
        if not on:
                _apply(day_player, false, true)
                _apply(night_player, false, false)

## هم‌گام با روز/شب دنیا: d = dayness (۱ = روز کامل، ۰ = شب کامل)
func set_dayness(d: float, on: bool) -> void:
        _active = on
        if not on or not available:
                set_alpha_raw(0.0, 0.0)
                # منو/غیرفعال: هر دو استریم متوقف — صفر مصرف decode
                _apply(day_player, false, true)
                _apply(night_player, false, false)
                return
        set_alpha_raw(d, 1.0 - d)
        if d > 0.02:
                _apply(day_player, true, _day_on)
        else:
                _apply(day_player, false, _day_on)
        if d < 0.98:
                _ensure_night()
                _apply(night_player, true, _night_on)
        elif night_player != null:
                _apply(night_player, false, _night_on)

func set_alpha_raw(da: float, na: float) -> void:
        if day_player != null:
                day_player.modulate.a = da
        if night_player != null:
                night_player.modulate.a = na

func _ensure_night() -> void:
        if night_loaded:
                return
        night_loaded = true
        night_player = _make_player(NIGHT_PATH)
        if night_player != null:
                add_child(night_player)
                # استریم شب از همان ابتدا آماده — هنگام استفاده فقط play() می‌شود
                night_player.paused = true

## کنترل پخش با حالت صریح (pause حفظِ فریم برای ادامهٔ نرم پس از کراس‌فید)
func _apply(p: VideoStreamPlayer, want_on: bool, is_day: bool) -> void:
        # v0.2.9 — منطق واحدِ حالت‌محور: تصمیم از وضعیت واقعی پخش‌کننده گرفته می‌شود
        # (نه از کتاب‌داری داخلی) تا هیچ ترکیب pause/play خلاف انتظار باقی نماند
        if p == null or p.stream == null:
                return
        if want_on:
                if p.paused:
                        p.paused = false
                if not p.is_playing():
                        p.play()
        else:
                if not p.paused:
                        p.paused = true
        if is_day:
                _day_on = want_on
        else:
                _night_on = want_on
