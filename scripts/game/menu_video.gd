class_name MenuVideo
extends CanvasLayer
## پس‌زمینهٔ متحرک جدید منوی اصلی — بند ۳ درخواست v0.2.5.
## فایل ویدیویی کاربر (پس‌زمینه.mp4 → menu_bg.ogv با Ogg Theora) به‌صورت Loop
## پشت صفحهٔ منو پخش می‌شود — صحنهٔ مستقل منو، نه نمای گیم‌پلی:
##   · پوشش کامل قاب ۹۶۰×۵۶۰ با نسبت ۱۶:۹ حفظ‌شده (برش ۱۸px از هر طرف — بدون کشیدگی)
##   · Loop نرم و پیوسته تا هنگام باز بودن منو متوقف نشود
##   · صدای ویدیو بی‌صدا است تا با موسیقی منو تلاقی نکند (موسیقی منو حفظ شده)
##   · توقف کامل هنگام خروج از منو — بدون مصرف منابع بی‌مورد
##   · فایل اصلی کاربر دست‌نخورده باقی است؛ فقط کدگذاریِ سازگار با گودو استفاده می‌شود

const VIDEO_PATH := "res://assets/videos/menu_bg.ogv"

var player: VideoStreamPlayer
var _active := false

func _ready() -> void:
        layer = -10                      # پایین‌تر از همهٔ محتوای canvas پیش‌فرض (صحنه/HUD)
        player = VideoStreamPlayer.new()
        player.name = "MenuBgPlayer"
        player.expand = true
        # پوشش ۱۶:۹ در قاب ۹۶۰×۵۶۰: عرض = ۵۶۰ × (۱۶/۹) ≈ ۹۹۵٫۶ → برش متقارن ۱۷٫۸px
        player.set_anchors_preset(Control.PRESET_FULL_RECT)
        player.anchor_left = 0.0
        player.anchor_right = 1.0
        player.anchor_top = 0.0
        player.anchor_bottom = 1.0
        player.offset_left = -17.8
        player.offset_right = 17.8
        player.offset_top = 0.0
        player.offset_bottom = 0.0
        player.mouse_filter = Control.MOUSE_FILTER_IGNORE
        player.volume_db = -80.0         # بی‌صدا — موسیقی منو باقی می‌ماند
        player.loop = true
        add_child(player)
        if ResourceLoader.exists(VIDEO_PATH) or FileAccess.file_exists(VIDEO_PATH):
                var st: VideoStream = load(VIDEO_PATH)
                if st != null:
                        player.stream = st
        visible = false

## فعال‌سازی/غیرفعال‌سازی پخش — منو باز است یا نه (صرفه‌جویی منابع)
func set_active(on: bool) -> void:
        if _active == on:
                if on and player != null and not player.is_playing() and player.stream != null:
                        player.play()
                return
        _active = on
        if player == null or player.stream == null:
                return
        if on:
                if not player.is_playing():
                        player.play()
        else:
                player.stop()
