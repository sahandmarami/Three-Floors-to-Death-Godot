class_name World
extends Node2D
## دنیای بازی فاز ۲ — هم‌ارز ساختاری «state + update + render» نسخهٔ مرجع (خطوط ۵۰۳..۲۰۰۲ و ۴۷۵۴..۴۸۸۶)
## جریان: منو → شمارش معکوس → موج → صبح («شب شود» + فروشنده) → موج بعد → ... (۶ شب فصل ۱) → پیروزی فصل ۱
## فاز ۲: اقتصاد کامل — سه سلاح، ارتقاها، شش برجک + نصب، تله، کوله‌پشتی، دستفروش با ۴ ظاهر، سیو/ادامه.

const WAVES_IN_CH1 := 6

var mode := "menu"
var wave := 0
var coins := 0
var tower_hp := 100.0
var tower_max := 100.0
var dayness := 0.0
var day_target := 0.0
var going_night := false

var spawn_queue: Array = []
var spawn_timer := 0.0
var spawn_interval := 2.0

var zombies: Array = []
var bullets: Array = []
var coins_arr: Array = []
var particles: Array = []
var texts: Array = []
var decals: Array = []
var powerups: Array = []
var zaps: Array = []               # قوس‌های تسلا و حلقه‌های انفجار (خط ۱۶۸۶ مرجع)

var combo := 0
var combo_t := 0.0
var combo_pop := 0.0
var kills_since_drop := 0
var stats := {"kills": 0, "earned": 0, "shots": 0, "maxCombo": 0, "turKills": 0}
var hit_counter := 0

var aim_angle := -PI / 2
var mouse := Vector2(TFTD.TOWER_X, 120)
var mouse_down := false
var shake := 0.0
var flash := 0.0
var fire_flash := 0.0
var recoil := 0.0
var hit_mark := 0.0
var hit_mark_crit := false
var muzzle_glow := 0.0
var fire_timer := 0.0
var anim_time := 0.0
var intermission := TFTD.INTERMISSION_FIRST
var slowmo := 0.0
var power_rapid := 0.0
var power_freeze := 0.0
var adren_t := 0.0                 # آدرنالین دستفروش (خط ۲۰٫۰)
var regen := 0.0                   # شفای تدریجی کنسرو
var paused := false
var move_amt := 0.0                # v0.3.0 — حرکت آنالوگ (−۱..+۱) از جوی‌استیک/کیبورد
var _move_vel := 0.0               # v0.3.1 — سرعت نرم‌شدهٔ حرکت (شتاب/توقف طبیعی — بخش ۳)
var fire_hold := false             # v0.3.0 — نگه‌داشتن دکمهٔ شلیک لمسی
var fire_aim_vec := Vector2.ZERO   # v0.4.1 §2 — بردار نشانه‌گیریِ درگ روی دکمهٔ شلیک (Aim-on-Fire)
var joystick_vec := 0.0            # آخرین مقدار جوی‌استیک (برای دموی رکورد)
# ---- v0.3.1 بخش ۴ — سلامتی آرش: زامبی‌ها به خود بازیکن هم آسیب می‌زنند ----
var player_hp := 100.0
var player_max := 100.0
var player_iframe := 0.0           # محافظت کوتاه پس از ضربه (ضد ضربهٔ چندفریمی)
var player_regen_t := 0.0          # ثانیه از آخرین آسیب (شفای ملایم پس از تأخیر)
# ---- v0.3.2 بخش ۷ — ازپاافتادگی آرش: مستقل از سلامتی ساختمان ----
var player_down := false           # آرش روی زمین — دفاع ادامه دارد، شمارش احیا جریان دارد
var player_down_t := 0.0           # ثانیه از لحظهٔ افتادن (سقف = BALANCE.player_down_time)
# ---- v0.3.2 بخش ۶ — اسلات‌های تعقیب: فقط چند زامبی محدود روی آرش قفل می‌شوند ----
var chase_slots: Array = []        # زامبی‌های تعقیب‌کنندهٔ فعلی (سقف: BALANCE.zombie_chase_max)
# ---- v0.3.2 بخش ۴ — لبهٔ شلیک نیمه‌خودکار: هر فشار = یک شلیک؛ خودکار = پیوسته ----
var fire_latch := false
var _scene_touch_idx := -1        # v0.3.2 بخش ۲ — ایندکس لمسِ فعال روی صحنه (برای درگ نشانه‌گیری)
var announce_t := 0.0
var lightning_test := 0.0
var cam: Camera2D                  # v0.3.0 — دوربین دنبال‌کنندهٔ آرش
var climb := {}                    # v0.3.0 — وضعیت پله‌ها (فارغ = در دسترس)

var shake_root: Node2D
var backdrop: SceneBackdrop        # v0.2.8 بند ۴ — پس‌زمینهٔ ویدیویی روز/شب گیم‌پلی (CanvasLayer — مستقل از دوربین)
var ground_strip: GroundStrip      # v0.3.0 — نوار خیابان دنیا روی ویدیو (اسکرول‌شدنی با دوربین)
var scenery: Scenery
var tower_view: TowerView
var entities: Node2D
var turrets: Array = []            # برجک‌های نصب‌شده (Turret)
var trap: TowerTrap
var player: PlayerArash
var peddler: Peddler
var fx_layer: FxLayer
var hud: Hud
var shop: ShopUi
var economy: Economy
var font_bold: FontFile

# ---------- فاز ۰٫۲٫۲ — سیستم‌های جدید ----------
var audio: AudioSys                # موتور صوتی (SFX/موسیقی/گفتار)
var subs: SubtitleLayer            # زیرنویس تک‌خطی پایین صفحه
var arshan: Arshan                 # ارشان — دیده‌بان روی بام
var radio: RadioUi                 # معمای «کوک بی‌سیم»
var bp_ui: BackpackUi              # پنجرهٔ کوله‌پشتی
var menu_bg: MenuVideo            # پس‌زمینهٔ ویدیویی متحرک منو (بند ۳ v0.2.5)
var cine: DefeatCine = null        # کات‌سین مرگ و تخریب برج
var intro_active := false          # در حال پخش کات‌سین افتتاحیه
var heartbeat_cd := 0.0
var story: StorySys = null         # موتور داستان فصل ۱ (بخش ۵ v0.2.3)
var _story_on_done := Callable()   # ادامه پس از پایان گفت‌وگوی داستانی
var _horde_listen_done := false    # رویداد «مکث گله» شب ۲ — یک‌بار در هر اجرا
var events: EventManager           # مدیریت‌گر مرکزی رویدادها — بخش ۲ v0.2.4
var gate: ModalGate                # v0.2.7 بخش ۱۰ — دروازهٔ مرکزی تعاملات مودال
# v0.3.7 §5 — مکثِ وسط دیالوگ: وقتی رویداد دیگری (مثلاً قفل story/DIALOGUE_ACTIVE)
# مالک رویداد است، acquire("pause") ناموفق است و ModalGate وارد نمی‌شد — نتیجه:
# زیرنویس و صدای گفتار پشت منوی توقف ادامه می‌یافت. حالا در همین حالت، منوی توقف
# مستقیم به‌عنوان یک مالک مستقل وارد ModalGate می‌شود (فریز فوری دیالوگ + صدا)
# و با «ادامهٔ بازی» از همان نقطهٔ خط جاری ادامه می‌یابد.
var _pause_gate_direct := false
var _ped_pending := {}             # ورود به‌تعویق‌افتادهٔ فروشنده {look, dir} — وضعیت: در انتظار
var _ped_grace := 0.0              # مهلتِ آرام پس از IDLE شدن، پیش از ورود فروشنده
var video_player: StoryVideoPlayer # پخش‌کنندهٔ ویدیوهای داستان — بخش ۶ v0.2.4
# ---- v0.3.4 §5 — مین و تیغ خاردار نصب‌شده روی زمین ----
var traps: Array = []              # PlacedTrap های زنده روی نقشه
# v0.3.5 §1 — پناهگاه امن به‌طور کامل حذف شد (دستور کاربر): ساختمان و ورودی اصلی
# حفظ شد؛ آرش مثل قبل از زامبی‌ها آسیب می‌بیند؛ هیچ اثری از پناهگاه نماند.

# v0.2.9 بند ۶ — حالت نصب کامل: نوع + موقعیت پیش‌نمایش + وضعیت اعتبار + دلیل فارسی
var placing: Dictionary = {}       # {"type": kind, "pos": Vector2, "valid": bool, "reason": String}
var place_ghost: PlacementGhost    # پیش‌نمایش شبح‌وار + ناحیهٔ مجاز/غیرمجاز (بند ۶)
var place_reject_n := 0            # v0.3.1 — شمارش تأییدهای ناموفق؛ سومین = لغو خودکار (بخش ۱۷.۲)
# پیام‌های فارسیِ مصوب نصب — هیچ خطای فنی گودو به بازیکن نشان داده نمی‌شود؛
# خطاهای واقعی برنامه‌نویسی فقط در Debug Log (push_warning) ثبت می‌شوند.
const PLACE_ERR_SELECT := "ابتدا یک برجک انتخاب کن."
const PLACE_ERR_GROUND := "برجک فقط روی جدولِ کنار خیابان نصب می‌شود — نه وسط جاده."
const PLACE_ERR_OCCUPIED := "این جایگاه قبلاً پر شده است."
const PLACE_ERR_COINS := "سکه کافی برای خرید این برجک نداری."
const PLACE_ERR_MAX := "سقف برجک‌ها پر است!"
const PLACE_ERR_BP := "نقشهٔ ساخت این برجک را نداری!"
# v0.3.4 §5 — پیام‌های نصب مین/تیغ (مین روی جاده معنا دارد — مسیر خودِ زامبی‌ها)
const TRAP_ERR_GROUND := "تله روی جاده/جدول نصب می‌شود — جایی که زامبی‌ها رد می‌شوند."
const TRAP_ERR_MAX := "سقف تله‌ها پر است — اول تله‌های قبلی را مصرف کن!"
var peddler_stock: Array = []      # کالاهای کمیاب این بازدید
var ped_line_idx := 0
var _autosave_t := 0.0
var _warmup_left := 0              # v0.2.6 — گرم‌کردن شیدرها در منو (ضد هنگ اولین اجرا)
var _warmup_zombies: Array = []    # زامبی‌های موقت گرم‌سازی — بعد از چند فریم حذف می‌شوند

func _ready() -> void:
        font_bold = load("res://assets/fonts/ttf/Vazirmatn-Bold.ttf")
        Gfx.FONT_BOLD = font_bold
        Gfx.FONT_BLACK = load("res://assets/fonts/ttf/Vazirmatn-Black.ttf")

        economy = Economy.new()
        economy.name = "Economy"
        economy.world = self
        add_child(economy)

        shake_root = Node2D.new()
        shake_root.name = "ShakeRoot"
        add_child(shake_root)

        # v0.3.0 — دوربین دنبال‌کنندهٔ آرش: نرم، بدون تغییر Zoom، مرزها = ابعاد واقعی نقشه.
        # فرزند shake_root تا لرزش با مکانیزم موجود (جابه‌جایی shake_root) هماهنگ بماند.
        cam = Camera2D.new()
        cam.name = "FollowCam"
        cam.limit_left = 0
        cam.limit_right = int(TFTD.WORLD_W)
        cam.limit_top = 0
        cam.limit_bottom = int(TFTD.H)
        cam.position_smoothing_enabled = true
        cam.position_smoothing_speed = TFTD.CAM_SMOOTH
        shake_root.add_child(cam)
        cam.make_current()
        cam.position = Vector2(TFTD.TOWER_X, TFTD.H / 2.0)

        # v0.3.0 — پس‌زمینهٔ ویدیویی روز/شب: CanvasLayer(−۱۰) — مستقل از دوربین و همیشه
        # پرکنندهٔ قاب؛ ویدیو «لایهٔ اصلی محیط» می‌ماند (بند ۱۵ دستور) و کیفیت/حافظه
        # طبق v0.2.8/9 حفظ می‌شود (پوشش ۱۶:۹ بدون کشیدگی + بارگذاری تنبل شب).
        # زیر لایهٔ ویدیو، نوار خیابانِ دنیا (GroundStrip) در فضای جهان اسکرول می‌شود.
        backdrop = SceneBackdrop.new()
        backdrop.name = "SceneBackdrop"
        add_child(backdrop)
        scenery = Scenery.new()
        scenery.name = "Scenery"
        shake_root.add_child(scenery)

        # v0.3.0 — نوار خیابان جهان: منطقهٔ خیابانِ قاب ویدیو (که با دوربین ثابت می‌ماند)
        # با خیابانِ واقعیِ اسکرول‌شدنی در فضای جهان پوشانده می‌شود؛ رنگ‌ها از خود
        # ویدیوهای روز/شب نمونه‌برداری شده تا مرز افق یک‌دست دیده شود.
        ground_strip = GroundStrip.new()
        ground_strip.name = "GroundStrip"
        ground_strip.world = self
        ground_strip.visible = backdrop.available
        shake_root.add_child(ground_strip)

        # پس‌زمینهٔ ویدیویی متحرک منو (بند ۳ v0.2.5) — فایل کاربر، Loop، پشت همهٔ محتوا؛
        # فقط در حالت منو پخش می‌شود (Layer −۱۰؛ پخش/توقف با set_active)
        menu_bg = MenuVideo.new()
        menu_bg.name = "MenuVideoBg"
        menu_bg.visible = true
        add_child(menu_bg)

        tower_view = TowerView.new()
        tower_view.name = "TowerView"
        shake_root.add_child(tower_view)

        # ارشان — بند ۵ v0.2.5: روی بام کنار پرچم (عیناً جای مرجع drawTowerArshan:
        # x=TOWER.x+38، پای روی خط بام) — همراه آرش دفاع می‌کند؛ بعد از برج و قبل از
        # آرش ترسیم می‌شود تا همیشه پشت آراش باشد
        arshan = Arshan.new()
        arshan.name = "Arshan"
        arshan.world = self
        arshan.position = Vector2(TFTD.TOWER_X + TFTD.ARSHAN_ROOF_DX, TFTD.TOWER_TOP_Y)
        shake_root.add_child(arshan)

        entities = Node2D.new()
        entities.name = "Entities"
        entities.y_sort_enabled = true
        shake_root.add_child(entities)

        trap = TowerTrap.new()
        trap.world = self
        entities.add_child(trap)

        _add_turret("gatling", TFTD.TOWER_X - 152.0)

        # v0.3.0 — آرش: شخصیت اصلی زمینی؛ شروع در سطح زمین کنار برج
        player = PlayerArash.new()
        player.name = "Arash"
        player.position = Vector2(TFTD.TOWER_X + 150.0, TFTD.GROUND_Y)
        shake_root.add_child(player)

        peddler = Peddler.new()
        peddler.name = "Peddler"
        peddler.world = self
        shake_root.add_child(peddler)
        peddler.talk_line.connect(_on_ped_talk_line)
        # v0.4.4 — shop_ready دیگر مستقیم وصل نمی‌شود؛ گام «shop» صحنهٔ داستان
        # از world.story_open_peddler_shop() باز شدن پنجره را انجام می‌دهد
        peddler.left.connect(_on_ped_left)

        # v0.2.9 بند ۶ — پیش‌نمایش نصب برجک: شبح برجک در محل + نوار سبز زمین مجاز +
        # مناطق غیرمجاز + حلقهٔ برد؛ فقط حین حالت نصب دیده می‌شود
        place_ghost = PlacementGhost.new()
        place_ghost.name = "PlaceGhost"
        place_ghost.world = self
        shake_root.add_child(place_ghost)

        fx_layer = FxLayer.new()
        fx_layer.name = "Fx"
        fx_layer.world = self
        fx_layer.font_bold = font_bold
        fx_layer.font_black = Gfx.FONT_BLACK
        shake_root.add_child(fx_layer)

        # ---------- موتور صوتی + زیرنویس ----------
        audio = AudioSys.new()
        audio.name = "AudioSys"
        add_child(audio)
        subs = SubtitleLayer.new()
        subs.name = "Subtitles"
        subs.audio = audio
        add_child(subs)
        subs.advanced.connect(_on_subs_advanced)

        # موتور داستان — رویدادهای شب‌های ۱..۶ مرجع (بخش ۵ v0.2.3)
        story = StorySys.new()
        story.name = "Story"
        story.world = self
        add_child(story)

        # مدیریت‌گر مرکزی رویدادها — رادیو/فروشنده/دیالوگ/سینمایی/فروشگاه/کوله/مکث (بخش ۲ v0.2.4)
        events = EventManager.new()
        add_child(events)

        # v0.2.7 بخش ۱۰ — سیستم مرکزی مدیریت تعاملات مودال: با باز شدن پنجرهٔ
        # توضیحات/کوک بی‌سیم/کارت تصمیم/منوی توقف/پنجرهٔ دستفروش، دنیا واقعاً
        # متوقف می‌شود (SceneTree.paused) اما رابط خود پنجره زنده می‌ماند
        gate = ModalGate.new()
        gate.name = "ModalGate"
        add_child(gate)
        events.gate = gate
        gate.subs = subs
        gate.audio = audio

        # پخش‌کنندهٔ ویدیوهای داستان — آماده؛ تا وقتی فایل ویدیو نیست چیزی نمایش نمی‌دهد
        video_player = StoryVideoPlayer.new()
        video_player.name = "StoryVideo"
        add_child(video_player)

        hud = Hud.new()
        add_child(hud)
        hud.world = self
        # v0.2.7 بخش ۱۰ — رابط‌های تعاملی هنگام توقفِ دنیا زنده می‌مانند
        # (منوی توقف/تنظیمات/پنجرهٔ توضیحات — Process Mode گودو)
        hud.process_mode = Node.PROCESS_MODE_ALWAYS
        subs.process_mode = Node.PROCESS_MODE_ALWAYS
        audio.process_mode = Node.PROCESS_MODE_ALWAYS
        story.process_mode = Node.PROCESS_MODE_ALWAYS
        hud.start_pressed.connect(_on_start_pressed)
        hud.continue_pressed.connect(_on_continue_pressed)
        hud.night_pressed.connect(_on_night_pressed)
        hud.restart_pressed.connect(_on_restart_pressed)
        # v0.3.0 — کنترل جدید: جوی‌استیک آنالوگ + دکمهٔ شلیک + پله‌ها
        hud.move_vec_changed.connect(_on_move_vec_changed)
        hud.fire_hold_changed.connect(_on_fire_hold_changed)
        hud.aim_vec_changed.connect(_on_fire_aim_changed)   # v0.4.1 §2 — Aim-on-Fire
        hud.stair_requested.connect(_on_stair_requested)
        hud.pause_pressed.connect(_on_pause_pressed)
        hud.fullscreen_pressed.connect(_toggle_fullscreen)
        hud.save_exit_pressed.connect(_on_save_exit_pressed)
        hud.menu_requested.connect(_on_exit_to_menu)
        hud.wipe_save_requested.connect(_on_wipe_save)
        hud.weapon_cycle_requested.connect(_cycle_weapon)
        hud.night_hint_ack.connect(_on_night_hint_ack)
        hud.backpack_pressed.connect(_toggle_backpack)
        hud.radio_pressed.connect(_open_radio)
        hud.exit_requested.connect(_on_exit_game)
        # v0.4.4 §3 — دکمهٔ «بعدی / رد کردن» نوار دیالوگ → قطع صدا و خط بعدی
        hud.dialogue_advance.connect(func() -> void:
                if story != null:
                        story.advance())

        shop = ShopUi.new()
        shop.world = self
        add_child(shop)
        shop.buy_requested.connect(attempt_buy)
        shop.placement_requested.connect(start_placement)
        shop.peddler_buy_requested.connect(buy_rare)
        shop.weapon_selected.connect(select_weapon)
        shop.use_slot_requested.connect(use_item)
        shop.bubble_advanced.connect(_on_bubble_advanced)
        # v0.4.2 §2 — مسیر shop.night_requested حذف شد؛ دکمهٔ «شب شود» در نوار
        # بالای hud است و از hud.night_pressed (وصل در بالای همین تابع) می‌گذرد
        # پنجرهٔ کوله‌پشتی + رادیو
        bp_ui = BackpackUi.new()
        bp_ui.world = self
        add_child(bp_ui)
        bp_ui.use_item_requested.connect(use_item_by_id)
        bp_ui.closed.connect(func() -> void: events.release("bp"))
        radio = RadioUi.new()
        radio.world = self
        add_child(radio)
        # v0.2.7 بخش ۱۰ — فروشگاه/کوله/رادیو هم هنگام توقفِ دنیا زنده می‌مانند
        # (پنجرهٔ دستفروش خودش مودال است؛ رادیو/کوله با دکمهٔ برگشتِ موبایل هم
        # هنگام مودال‌های دیگر بسته نمی‌شوند چون ورودی‌شان فقط خودشان را می‌گیرد)
        shop.process_mode = Node.PROCESS_MODE_ALWAYS
        bp_ui.process_mode = Node.PROCESS_MODE_ALWAYS
        radio.process_mode = Node.PROCESS_MODE_ALWAYS
        # v0.2.4 — قفل‌های رویداد: رادیو/فروشگاه با باز/بسته شدن صاحب وضعیت می‌شوند
        radio.closed.connect(func() -> void: events.release("radio"))
        shop.opened.connect(func() -> void: events.acquire("shop", EventManager.St.SHOP_OPEN))
        shop.closed.connect(func() -> void: events.release("shop"))
        # v0.3.5 §3 — نگهبان همگام‌سازی قفل‌ها با وضعیت واقعی رابط: هر مسیرِ باز/بستن
        # (سربرگ پنل، تعویض زبانه، لغو با پیام، بستن اجباری) بدون سیگنالِ فراموش‌شده
        # هم قفل را درست آزاد/می‌گیرد — ریشهٔ «هنگ پس از خرید/بستن پنل» قطع می‌شود
        events.ui_probe = _ui_lock_state

        economy.coins_changed.connect(_update_hud)
        economy.backpack_changed.connect(func() -> void: shop.refresh_backpack())
        economy.economy_changed.connect(func() -> void: shop.refresh_all())

        scenery.dayness = 0.0
        _update_hud()
        hud.show_menu(Economy.has_save())
        # ---------- گرم‌سازی خطوط لولهٔ رندر (v0.2.6 — اصلاح هنگ بعد از ویدیو) ----------
        # ریشهٔ «هنگِ اولین اجرا» روی دستگاه‌های ضعیف/اندروید: بلافاصله بعد از پایان
        # ویدیو، صحنهٔ گیم‌پلی اولین‌بار دیده می‌شود و درایور باید همهٔ شیدرها را همان
        # لحظه کامپایل کند — چند ثانیه مسدودی کامل. راه‌حل: صحنه در همان ابتدای منو
        # با شفافیت صفر چند فریم ترسیم می‌شود تا کامپایل شیدرها زودتر از انتقال انجام
        # شود؛ کاربر چیزی نمی‌بیند، چون منو روی آن است.
        if OS.get_environment("TFTD_NO_WARMUP") == "":
                _warmup_left = 6
                shake_root.visible = true
                shake_root.modulate = Color(1, 1, 1, 0.0)
                for zk in ["normal", "fast", "tank"]:
                        var zw := spawn_zombie(zk)
                        zw.position.x = -90.0 - randf_range(0.0, 40.0)
                        zw.position.y = TFTD.GROUND_Y + (10.0 if zk == "fast" else 0.0)
                        _warmup_zombies.append(zw)

        # درایور ضبط تصویر (فقط وقتی متغیر محیطی TFTD_SHOT_DIR تنظیم شده باشد)
        var shot_dir := OS.get_environment("TFTD_SHOT_DIR")
        if shot_dir != "":
                var drv_script: Script = load("res://tests/shot_driver.gd")
                if drv_script != null:
                        var drv: Node = drv_script.new()
                        drv.set("world", self)
                        drv.set("out_dir", shot_dir)
                        drv.process_mode = Node.PROCESS_MODE_ALWAYS   # v0.2.7 — حین مودال هم زنده
                        add_child(drv)
        # کارگردان دمو (فقط برای ضبط ویدیو/اسکرین‌شات — TFTD_DEMO=1)
        if OS.get_environment("TFTD_DEMO") != "":
                var demo_script: Script = load("res://tests/demo_director.gd")
                if demo_script != null:
                        var demo: Node = demo_script.new()
                        demo.set("world", self)
                        demo.process_mode = Node.PROCESS_MODE_ALWAYS  # v0.2.7 — حین مودال هم زنده
                        add_child(demo)

# ---------------- جریان بازی ----------------
func _on_start_pressed() -> void:
        audio.click()
        start_game()

func _on_restart_pressed() -> void:
        audio.click()
        start_game()

func _on_continue_pressed() -> void:
        audio.click()
        continue_game()

func _on_night_pressed() -> void:
        start_night()

## v0.3.0 — حرکت آنالوگ از جوی‌استیک مجازی (−۱..+۱)؛ رها کردن = توقف
func _on_move_vec_changed(v: float) -> void:
        joystick_vec = clampf(v, -1.0, 1.0)

## v0.3.2 بخش ۶ — مدیریت اسلات تعقیب آرش:
## فقط تا سقف zombie_chase_max زامبی هم‌زمان بازیکن را رها می‌کنند و می‌روند
## سراغ ساختمان؛ درخواستِ اضافه رد می‌شود. با رفتن آرش از محدودهٔ رهاکردن یا
## مرگ زامبی، اسلات آزاد و نزدیک‌ترین درخواست‌دهندهٔ بعدی با فاصلهٔ زمانی می‌گیرد.
func chase_request(z: Zombie, pd: float, was_shot: bool) -> bool:
        if chase_slots.has(z):
                return true                       # صاحب اسلات است — پایدار می‌ماند (ضد پرش هدف)
        var aggro := float(TFTD.BALANCE.zombie_aggro)
        if pd > aggro and not (was_shot and pd < aggro * 2.2):
                return false
        if chase_slots.size() >= int(TFTD.BALANCE.zombie_chase_max):
                return false                      # سقف پر — این یکی مأمور ساختمان می‌ماند
        chase_slots.append(z)
        return true

func chase_release(z: Zombie) -> void:
        chase_slots.erase(z)

func _release_chase_all() -> void:
        for z in chase_slots:
                if is_instance_valid(z):
                        z.target_player = false
                        z.target_cd = float(TFTD.BALANCE.zombie_target_cd)
        chase_slots.clear()

## v0.3.0 — نگه‌داشتن دکمهٔ شلیک لمسی (شلیک پیوسته؛ مستقل از حرکت)
func _on_fire_hold_changed(on: bool) -> void:
        fire_hold = on

## v0.4.1 §2 — بردار نشانه‌گیری از کشیدن انگشت روی دکمهٔ شلیک (Aim-on-Fire)
func _on_fire_aim_changed(d: Vector2) -> void:
        # سلاح نیمه‌خودکار (کلت/شاتگان): شروعِ هر حرکتِ نشانه‌گیری = یک ضربهٔ مجاز
        # تازه — قبلاً پس از ضربهٔ اول، درگ هیچ شلیک دیگری نمی‌گرفت و هدف‌گیریِ
        # کشیدنی برای این سلاح‌ها عملاً بی‌اثر بود. آهنگ شلیک هنوز با fire_timer
        # سقف می‌خورد؛ نگه‌داشتنِ بدون حرکت هرگز تکرار نمی‌شود.
        if d != Vector2.ZERO and fire_aim_vec == Vector2.ZERO and fire_latch:
                fire_latch = false
        fire_aim_vec = d

## v0.3.0 — نشانه‌گیری خودکار دکمهٔ شلیک — v0.3.2 بخش ۳ بازنویسی:
## اولویت مطلق با «سمت نگاه» (facing_direction): گلوله هرگز به سمت مخالف نگاه
## شلیک نمی‌شود. اگر زامبی در سمت نگاه هست، همان هدف می‌شود (حتی اگر آن‌طرف
## زامبی نزدیک‌تری باشد). نبودِ هدف در سمت نگاه = ادامهٔ شلیک در همان جهت خالی.
## با رها شدن جوی‌استیک، آخرین جهت معتبر حفظ می‌شود (فقط نگاه، بدون حرکت).
## v0.4.1 §2 — Aim-on-Fire: اگر انگشت روی دکمهٔ شلیک درگ شده (بردار غیرصفر)،
## نشانه مستقیماً در امتداد همان بردار تنظیم می‌شود (player.position + dir*۲۶۰)
## تا بازیکن بتواند راحت به بالا، پایین، چپ و راست هدف بگیرد؛ سقف زاویهٔ ۲۰°
## در update_aim با _clamp_aim_angle حفظ می‌شود. قفل روی زامبی/سمت نگاه فقط
## وقتی بردار خنثی است.
func _auto_aim() -> void:
        if fire_aim_vec != Vector2.ZERO:
                mouse = player.position + fire_aim_vec.normalized() * 260.0
                update_aim()
                return
        var best_front: Node2D = null
        var bfd := INF
        var facing: int = player.facing_direction
        for z in zombies:
                if z.dead:
                        continue
                var d: float = absf(z.position.x - player.position.x)
                var side: int = 1 if z.position.x >= player.position.x else -1
                if side == facing and d < bfd:
                        bfd = d
                        best_front = z
        if best_front != null:
                mouse = Vector2(best_front.position.x, best_front.position.y - 22.0)
        elif absf(joystick_vec) > 0.02:
                mouse = player.position + Vector2(220.0 * signf(joystick_vec), -60.0)
        else:
                mouse = player.position + Vector2(220.0 * float(facing), -60.0)
        update_aim()

## v0.3.2 بخش ۹ — آیا پنل واقعاً مودال باز است؟ (گیم‌پلی پشتش باید بایستد)
func modal_ui_open() -> bool:
        return shop.panel_open() or bp_ui.panel_open() \
                        or radio.panel_open() or shop.ped_dialog_open()

func face_dir_of() -> int:
        return 1 if player.face_dir >= 0 else -1

# ---------------- v0.3.0 — پله‌ها: دسترسی روز به طبقات، محدودیت شب ----------------
## زون فعال پله‌ها برای وضعیت فعلی آرش: "up" (زمین/در مرکز)، "down" (بام/دریچه)، "" هیچ
func stair_zone() -> String:
        if not can_play() or not climb.is_empty() or player.downed:
                return ""
        var is_day := mode == "day" and dayness > 0.5 and not going_night
        if not is_day:
                return ""
        if not player.on_roof and absf(player.position.x - TFTD.TOWER_X) <= TFTD.STAIR_ZONE_HALF:
                return "up"
        if player.on_roof and absf(player.position.x - (TFTD.TOWER_X + TFTD.ROOF_HATCH_DX)) <= TFTD.ROOF_HATCH_HALF:
                return "down"
        return ""

## حلقهٔ پله‌ها: پیش‌نمایش دکمه + اجرای مراحل بالا/پایین رفتن (بدون Teleport)
func _stair_tick(dt: float) -> void:
        var zone := stair_zone()
        if zone == "up":
                hud.set_stair_prompt(true, TFTD.STAIR_MSG_UP)
        elif zone == "down":
                hud.set_stair_prompt(true, TFTD.STAIR_MSG_DOWN)
        else:
                hud.set_stair_prompt(false, "")
        if climb.is_empty():
                return
        climb.t += dt
        var ph := str(climb.get("phase", ""))
        match ph:
                "walk_in":
                        # ورود دیده‌شده تا پشت در (بالا) یا پشت دریچهٔ بام (پایین)
                        var to_roof0 := bool(climb.get("to_roof", true))
                        var target_x: float = TFTD.TOWER_X if to_roof0 else TFTD.TOWER_X + TFTD.ROOF_HATCH_DX
                        var dir_sign := signf(target_x - player.position.x)
                        if absf(target_x - player.position.x) > 3.0:
                                player.position.x += dir_sign * TFTD.ARASH_SPEED * dt
                                player.tick(dt, dir_sign)
                        else:
                                climb.phase = "wait"
                                climb.t = 0.0
                                player.visible = false     # داخل ساختمان — پشت نما/داخل دریچه
                "wait":
                        # مکث کوتاه داخل ساختمان (پله‌ها) — بدون نمایش، بدون Teleport
                        if climb.t >= TFTD.CLIMB_WAIT_T:
                                climb.phase = "emerge"
                                climb.t = 0.0
                                var to_roof := bool(climb.get("to_roof", true))
                                if to_roof:
                                        player.position = Vector2(TFTD.TOWER_X + TFTD.ROOF_HATCH_DX, TFTD.TOWER_TOP_Y)
                                else:
                                        player.position = Vector2(TFTD.TOWER_X, TFTD.GROUND_Y)
                                player.visible = true
                                spawn_particles(player.position.x, player.position.y - 6, 6,
                                        Color(0.85, 0.8, 0.7, 0.5), {"speed": 40, "life": 0.4, "size": 2.2, "grav": -30})
                "emerge":
                        # ظاهر شدن در مقصد با فید نرم
                        var k := clampf(climb.t / TFTD.CLIMB_OUT_T, 0.0, 1.0)
                        player.modulate.a = k
                        if climb.t >= TFTD.CLIMB_OUT_T:
                                var to_roof2 := bool(climb.get("to_roof", true))
                                player.on_roof = to_roof2
                                player.control_lock = false
                                player.modulate.a = 1.0
                                climb = {}
                                if to_roof2:
                                        _announce("روی بام شدی", "کنار ارشان از محیط مراقبت کن — با دریچه برگرد")
                                else:
                                        _announce("کنار برج شدی", "خیابان در اختیار توست — مواظب زامبی‌ها باش")

## درخواست رفتن به بام / پایین آمدن — از دکمهٔ HUD یا کلید E
func _on_stair_requested() -> void:
        var zone := stair_zone()
        if zone == "":
                # شب / وسط نبرد: مسیر بسته است — پیام داستانی، بدون گیر افتادن
                if can_play() and mode != "day":
                        _announce("پله‌ها شب‌ها بسته‌اند", TFTD.STAIR_MSG_NIGHT)
                return
        audio.click()
        climb = {"phase": "walk_in", "t": 0.0, "to_roof": zone == "up"}
        player.control_lock = true
        mouse_down = false
        fire_hold = false

## بازگشت امن خودکار هنگام غروب — آرش هیچ‌وقت روی بام گیر نمی‌کند (بند ۱۰ دستور)
func _safe_return_from_roof() -> void:
        if climb.is_empty() and player.on_roof:
                climb = {"phase": "walk_in", "t": 0.0, "to_roof": false}
                player.control_lock = true

## v0.3.5 §3 — وضعیت واقعی باز/بستهٔ رابط‌ها برای نگهبان EventManager
## (تنها منبع حقیقت = خودِ رابط؛ نه سیگنال‌هایی که بعضی مسیرها صادر نمی‌کنند)
func _ui_lock_state() -> Dictionary:
        return {
                "shop": shop.panel_open(),
                "bp": bp_ui.panel_open(),
                "radio": radio.panel_open(),
                "ped": shop.ped_dialog_open(),
                "pause": hud.pause_overlay != null and hud.pause_overlay.visible,
                "world_paused": paused,
        }

func cam_top_left() -> Vector2:
        if cam == null:
                return Vector2.ZERO
        return cam.get_screen_center_position() - Vector2(TFTD.W / 2.0, TFTD.H / 2.0)

## صفحه → جهان (برای اجزایی که مختصات صفحهٔ UI می‌دهند — مثل هدف سکه‌ها)
func screen_to_world(p: Vector2) -> Vector2:
        return cam_top_left() + p

## اورلی‌های تمام‌صفحه‌ای که در فضای جهان زندگی می‌کنند — دنبال کردن دوربین
## (کات‌سین افتتاحیه صحنهٔ خودش را در ۰..۹۶۰ می‌کشد → باید روی قاب فعلی بنشیند)
func _overlay_follow_cam() -> void:
        var tl := cam_top_left()
        for c in get_children():
                if c is IntroCine:
                        c.position = tl
        if cine != null and is_instance_valid(cine):
                cine.view_origin = tl

## توقف/ادامه — v0.2.7: با منوی توقف دنیا واقعاً متوقف می‌شود (PAUSED مودال است؛
## EventManager خودش ModalGate را وارد می‌کند). حین پنجرهٔ مودالِ دیگر یا
## سینمایی/ویدیو توقف بی‌اثر است تا تعامل فعال خراب نشود.
func _on_pause_pressed() -> void:
        if mode == "menu" or mode == "intro" or mode == "gameover" or mode == "victory" or mode == "defeatcine" or mode == "chapter_end":
                return
        audio.click()
        paused = not paused
        # v0.2.4 — وضعیت PAUSED فقط وقتی رویداد دیگری قفل را نگرفته (مالک جابه‌جا نمی‌شود)
        if paused and events.is_idle():
                events.acquire("pause", EventManager.St.PAUSED)
                _pause_gate_direct = false
        elif paused:
                # v0.3.7 §5 — مکث حین دیالوگ/رویداد فعال: قفل از آنِ رویداد است ولی
                # بازیکن باید بتواند مکث کند — منوی توقف مستقیم وارد ModalGate می‌شود:
                # زیرنویس منجمد+مخفی، صدای گفتار قطع، درخت متوقف (فریز فوری)
                _pause_gate_direct = true
                if gate != null and not gate.is_owner("pause_direct"):
                        gate.enter("pause_direct", true)
        elif not paused:
                if events.is_owner("pause"):
                        events.release("pause")
                if _pause_gate_direct:
                        _pause_gate_direct = false
                        if gate != null and gate.is_owner("pause_direct"):
                                gate.exit("pause_direct")
        hud.show_pause(paused)

## ذخیره و خروج به منو (btnSaveExit مرجع)
func _on_save_exit_pressed() -> void:
        audio.click()
        economy.save_game()
        hud.toast()
        _to_menu_common()

## خروج کامل از بازی (دکمهٔ «خروج» منو)
func _on_exit_game() -> void:
        audio.click()
        get_tree().quit()

## باز/بسته کردن پنجرهٔ کوله‌پشتی (بخش ۴) — با قفل INVENTORY_OPEN
func _toggle_backpack() -> void:
        audio.click()
        if bp_ui.panel_open():
                bp_ui.close_panel()
        else:
                # v0.3.4 §5 — باز شدن کوله حین نصب: با پیام روشن لغو می‌شود (نه بی‌صدا)
                if not placing.is_empty():
                        cancel_placement(true)
                # انحصار رابط‌ها: فروشگاه/دستفروش/رادیو بسته شوند
                if shop.panel_open():
                        shop._on_close()
                if shop.ped_dialog_open():
                        shop.close_ped_dialog()
                radio.close_panel()
                if events.is_owner("bp"):
                        pass
                elif not events.is_idle():
                        _announce("الان نمی‌شود", "اول رویداد جاری تمام شود")
                        return
                events.acquire("bp", EventManager.St.INVENTORY_OPEN)
                bp_ui.open_panel()

## باز کردن معمای رادیو (بخش ۸) — v0.2.4: فقط در حالت آزاد؛ در غیر این صورت در صف می‌ماند
## v0.3.4 §10 — گیت موج ۴: اگر تصمیم شب ۳ «بررسی همان امشب» بوده، رادیو همان شبِ موج ۴ (حین شلیک هم) باز است
func _open_radio() -> void:
        if radio.panel_open():
                radio.close_panel()
                return
        audio.click()
        var radio_ok := int(economy.saved_wave) >= 4 or wave >= 4 \
                        or (str(economy.d1_choice) == "probe" and wave >= 4)
        if radio_ok:
                # قانون ۲ کاربر: اگر بازیکن مشغول رویداد دیگری است، رادیو در صف انتظار می‌ماند
                if not placing.is_empty():
                        cancel_placement(true)
                if not events.is_idle():
                        if not events.has_pending("radio"):
                                events.enqueue("radio", EventManager.St.RADIO_ACTIVE, func() -> void: _radio_open_now())
                                _announce("رادیو در صف انتظار است", "اول کارت با فروشنده تمام کن؛ بعد بی‌سیم باز می‌شود")
                        return
                _radio_open_now()
        else:
                _announce("بی‌سیم هنوز فعال نیست", "از موج ۴ به بعد، شنودِ ایستگاه شمال ممکن می‌شود")

## باز شدن واقعی پنجرهٔ رادیو (پس از گرفتن قفل RADIO_ACTIVE)
func _radio_open_now() -> void:
        events.acquire("radio", EventManager.St.RADIO_ACTIVE)
        if shop.panel_open():
                shop._on_close()
        if shop.ped_dialog_open():
                shop.close_ped_dialog()
        bp_ui.close_panel()
        radio.open_panel()

## حل موفق معمای رادیو — سرنخ + ۴۰ سکه + ادامهٔ صف داستان (خط ۰۷۴ رادیو و بعدش)
func on_radio_solved(f: float) -> void:
        economy.radio_done = true
        coins += TFTD.RADIO_REWARD
        economy.coins = coins
        stats.earned += TFTD.RADIO_REWARD
        audio.place_t()
        audio.victory()
        _announce("بی‌سیم کوک شد!", "سرنخ «مسیر کانال» + " + Gfx.fa_num(TFTD.RADIO_REWARD) + " سکه")
        # v0.4.4 §1 — پیام کامل ایستگاه شمال (۰۷۴) از خود صف داستان پخش می‌شود (نه زیرنویس)
        if story != null:
                story.on_radio_solved()
        economy.save_game()
        _update_hud()

## v0.4.4 — باز شدن معمای کوک از گام داستانی صحنهٔ ۰۷ (بعد از خط ۰۷۳)
func radio_open_for_story() -> void:
        # قفل صحنهٔ فروشنده صبح آزاد می‌شود (پنجرهٔ دستفروش بسته شده است) تا رادیو مودال شود
        if events.is_owner("peddler"):
                events.release("peddler")
        if events.is_idle() or events.is_owner("radio"):
                events.acquire("radio", EventManager.St.RADIO_ACTIVE)
        _radio_open_now()

## مصرف آیتم بر اساس شناسه (از پنجرهٔ کوله‌پشتی)
func use_item_by_id(id: String) -> void:
        for i in range(Economy.BACKPACK_SLOTS):
                var s = economy.backpack[i]
                if s != null and str(s.id) == id:
                        use_item(i)
                        return
        _announce("این کالا در کوله نیست", "اول از فروشگاه بخر")

## خروج به منو از باخت/پیروزی (btnVicMenu مرجع — بدون نوشتن سیو در باخت)
func _on_exit_to_menu() -> void:
        _to_menu_common()

func _to_menu_common() -> void:
        paused = false
        mouse_down = false
        move_amt = 0.0
        fire_hold = false
        joystick_vec = 0.0
        climb = {}
        player.on_roof = false
        player.control_lock = false
        player.visible = true
        intro_active = false
        _story_on_done = Callable()
        story.reset_queue()
        subs.hide_now()
        events.reset_all()
        _pause_gate_direct = false         # v0.3.7 §5 — مالک مستقیمِ مکث هم پاک شود
        _ped_pending = {}
        _ped_grace = 0.0
        for c in get_children():
                if c is IntroCine:
                        c.queue_free()
        if cine != null and is_instance_valid(cine):
                cine.finish()
        cine = null
        if bp_ui.panel_open():
                bp_ui.close_panel()
        radio.close_panel()
        if shop.panel_open() or shop.is_panel_visible():
                shop._on_close()
        shop.hide_overlays_close()
        peddler.reset()
        _clear_zombies()
        bullets = []
        day_target = 1.0
        dayness = 1.0
        mode = "menu"
        tower_view.reset_cine()
        player.rotation = 0.0
        hud.hide_overlays()
        hud.show_menu(Economy.has_save())

func _on_wipe_save() -> void:
        Economy.delete_save()
        hud.show_menu(false)

## تعویض سلاح با کلیک چیپ کوچک بالای صفحه — چرخش بین سلاح‌های خریداری‌شده
func _cycle_weapon() -> void:
        var owned: Array = []
        for wid in ["pistol", "shotgun", "mg"]:
                if bool(economy.weapon_owned[wid]):
                        owned.append(wid)
        if owned.size() < 2:
                return
        var idx := owned.find(economy.current_weapon)
        select_weapon(str(owned[(idx + 1) % owned.size()]))

## پیام آموزشی شب — فقط یک‌بار (انتهای روز اول)
## v0.2.7 بخش ۱۰ — پنجرهٔ توضیحات «مودال» است: با باز شدن، دیالوگ afterWave،
## ورود فروشنده، حرکت/انیمیشن‌ها و همهٔ رویدادهای پس‌زمینه متوقف می‌شوند؛
## پس از «فهمیدم» بازی از همان وضعیت ادامه پیدا می‌کند و هیچ رویدادی از
## ابتدا اجرا نمی‌شود.
func _on_night_hint_ack() -> void:
        economy.night_hint_shown = true
        GameConfig.night_hint_shown = true
        GameConfig.save_cfg()
        economy.save_game()
        if events.is_owner("info"):
                events.release("info")     # ← پایان وضعیت مودال + آزادسازی دنیا
        paused = false                     # پاک‌سازی fallback مسیر بدون قفل
        _pause_gate_direct = false         # v0.3.7 §5

func _toggle_fullscreen() -> void:
        var win := get_window()
        if win.mode == Window.MODE_FULLSCREEN:
                win.mode = Window.MODE_WINDOWED
        else:
                win.mode = Window.MODE_FULLSCREEN

func start_game() -> void:
        economy.reset()
        coins = economy.coins
        mode = "intermission"
        wave = 0
        dayness = 0.0
        day_target = 0.0
        going_night = false
        tower_hp = 100.0
        tower_max = 100.0
        spawn_queue = []
        spawn_timer = 0.0
        spawn_interval = 2.0
        zombies = []
        bullets = []
        coins_arr = []
        particles = []
        texts = []
        decals = []
        powerups = []
        zaps = []
        events.reset_all()               # v0.2.4 — شروع تازه = همهٔ قفل‌ها/صف‌ها پاک
        if story != null:
                story.reset_queue()      # v0.4.4 — صف داستان هم از صفر
        _ped_pending = {}
        _ped_grace = 0.0
        for c in entities.get_children():
                if c is Zombie:
                        c.queue_free()
        for t in turrets:
                if is_instance_valid(t):
                        t.queue_free()
        turrets = []
        _add_turret("gatling", TFTD.TOWER_X - 152.0)
        # v0.3.4 §5 — پاک‌سازی تله‌ها در شروع تازه
        for tr in traps:
                if is_instance_valid(tr):
                        tr.queue_free()
        traps = []
        peddler_stock = []
        placing = {}
        adren_t = 0.0
        regen = 0.0
        combo = 0
        combo_t = 0.0
        combo_pop = 0.0
        kills_since_drop = 0
        stats = {"kills": 0, "earned": 0, "shots": 0, "maxCombo": 0, "turKills": 0}
        shake = 0.0
        flash = 0.0
        fire_flash = 0.0
        recoil = 0.0
        hit_mark = 0.0
        muzzle_glow = 0.0
        slowmo = 0.0
        power_rapid = 0.0
        power_freeze = 0.0
        fire_timer = 0.0
        mouse_down = false
        paused = false
        _pause_gate_direct = false         # v0.3.7 §5
        intermission = TFTD.INTERMISSION_FIRST
        player.position = Vector2(TFTD.TOWER_X + 150.0, TFTD.GROUND_Y)
        player.on_roof = false
        player.control_lock = false
        player.visible = true
        player.modulate.a = 1.0
        player.rotation = 0.0
        player.hit_flash = 0.0
        # v0.3.1 — بازنشانی کامل ارشان (پس از کات‌سین باخت سر جای بام برمی‌گردد)
        arshan.position = Vector2(TFTD.TOWER_X + TFTD.ARSHAN_ROOF_DX, TFTD.TOWER_TOP_Y)
        arshan.rotation = 0.0
        arshan.visible = true
        arshan.reset_run()
        # سلامتی آرش کامل (بخش ۴) — v0.3.2 بخش ۷: شروع تازه = ازپاافتادگی/احیا پاک
        player_max = float(TFTD.BALANCE.player_hp_max)
        player_hp = player_max
        player_iframe = 0.0
        player_regen_t = 0.0
        player_down = false
        player_down_t = 0.0
        player.downed = false
        fire_latch = false
        chase_slots.clear()
        climb = {}
        player.rapid_left = 0.0
        player.weapon_id = economy.current_weapon
        player.gold_ammo = false
        peddler.reset()
        peddler.meeting = ""
        shop.hide_bubble()
        shop.hide_overlays_close()
        hud.hide_overlays()
        hud.hide_announce()
        shop.refresh_backpack()
        tower_view.reset_cine()
        player.rotation = 0.0
        player.face_dir = 1
        arshan.reset_run()
        bp_ui.close_panel()
        radio.close_panel()
        subs.hide_now()
        cine = null
        placing = {}                     # v0.3.5 — هیچ وضعیت نصبی به منو منتقل نمی‌شود
        place_reject_n = 0
        _horde_listen_done = false
        _story_on_done = Callable()
        _update_hud()
        # v0.3.0 — دوربین بدون تاخیر روی نقطهٔ شروع بنشیند (بدون گِلاید اولِ بازی)
        if cam != null:
                cam.reset_smoothing()
        # ---------- شروع سینمایی افتتاحیه — بخش ۶ v0.2.4 + بند ۲ v0.2.5 ----------
        # ویدیوی نهایی سینمایی کاربر (assets/videos + manifest) پخش می‌شود؛
        # وگرنه کات‌سین اسپرایتیِ مرجع (بدون هیچ تصویر ثابتِ جانشین).
        # صدای ویدیو باید تمیز شنیده شود — موسیقی بازی هم‌زمان قطع (بدون هم‌پوشانی صدا)
        intro_active = true
        mode = "intro"
        hud.set_menu_mode(true)
        events.acquire("cine", EventManager.St.CUTSCENE_ACTIVE)
        if StoryVideoPlayer.has_video("intro"):
                audio.music_stop()
                video_player.play("intro", func() -> void:
                        economy.videos_seen["intro"] = true
                        economy.save_game()
                        _on_intro_finished())
        else:
                var intro := IntroCine.new()
                intro.name = "IntroCine"
                intro.world = self
                add_child(intro)
                intro.finished.connect(_on_intro_finished, CONNECT_ONE_SHOT)

## پایان کات‌سین افتتاحیه — هم‌ارز endIntro مرجع: fade → شروع موج اول + پیام
func _on_intro_finished() -> void:
        intro_active = false
        mode = "intermission"
        intermission = TFTD.INTERMISSION_FIRST
        dayness = 0.14
        day_target = 0.0
        hud.set_menu_mode(false)
        events.release("cine")
        # پاکسازی امن کات‌سین (مسیر سیگنال خودش را آزاد می‌کند؛ مسیر مستقل هم پوشش داده می‌شود)
        for c in get_children():
                if c is IntroCine:
                        c.queue_free()
        _announce("شب اول شد!", "برای شلیک کلیک/لمس کن — دفاع از برج را شروع کن")
        # v0.4.4 §1 — صحنهٔ ۰۱ «شروع شب ۱» (خطوط ۰۰۱..۰۱۱ CSV) با صدای واقعی،
        # درست پس از اینترنو؛ شمارش معکوس موج اول تا خالی شدن صف نگه داشته می‌شود
        if story != null:
                story.play_scene("01_shab1_shoroo")

## پایان دیالوگ‌ها — گفتگوی فروشنده یا دنبالهٔ داستانی (زیرنویس یکپارچه)
func _on_subs_advanced() -> void:
        # v0.2.4 — آزادسازی قفل دیالوگ داستانی پس از پایان کامل خطوط
        if events.is_owner("story"):
                events.release("story")
        if _story_on_done.is_valid():
                var cb := _story_on_done
                _story_on_done = Callable()
                cb.call()
        if peddler.phase == "talk":
                peddler.open_shop()

## ادامهٔ بازی از سیو — شروع از روزِ موج ذخیره‌شده (هم‌ارز applySave مرجع)
## v0.2.4 بخش ۴ — دو موجودی پس از بارگذاری هم جدا می‌مانند؛ ویدیو دوباره پخش نمی‌شود
## v0.3.4 §8 — بازیابی کامل موقعیت‌ها: برجک‌ها + تله‌ها + موقعیت/سلامتی آرش
func continue_game() -> void:
        var d := Economy.load_save_data()
        if d.is_empty():
                start_game()
                return
        start_game()
        economy.apply_save(d)
        coins = economy.coins
        # v0.3.9 §5 — سقف موج هنگام ادامه از سیوهای قدیمی: سیوهای قبلی می‌توانستند
        # wave=۷/۸ داشته باشند (موج ۷ خالی) — ادامه از آن‌ها دیگر به موج ۷ نمی‌رود
        wave = clampi(int(d.get("wave", 1)), 1, WAVES_IN_CH1)
        tower_max = float(d.get("towerMax", 100.0))
        tower_hp = clampf(float(d.get("towerHp", tower_max)), 1.0, tower_max)
        mode = "day"
        dayness = 1.0
        day_target = 1.0
        going_night = false
        # ---------- v0.3.4 §8 — بازیابی برجک‌های نصب‌شده (سیوهای قدیمی بدون این فیلد = پیش‌فرض) ----------
        var tlist: Array = d.get("turrets", [])
        if not tlist.is_empty():
                for t in turrets:
                        if is_instance_valid(t):
                                t.queue_free()
                turrets = []
                for tr in tlist:
                        if typeof(tr) == TYPE_DICTIONARY:
                                var tt := str(tr.get("t", "gatling"))
                                if TFTD.TURRETS.has(tt):
                                        _add_turret(tt, float(tr.get("x", TFTD.TOWER_X - 152.0)), float(tr.get("y", -1.0)))
                if turrets.is_empty():
                        _add_turret("gatling", TFTD.TOWER_X - 152.0)
        # ---------- v0.3.4 §8 — بازیابی تله‌های زنده (مین/تیغ) ----------
        for tr2 in traps:
                if is_instance_valid(tr2):
                        tr2.queue_free()
        traps = []
        for tl in d.get("traps", []):
                if typeof(tl) == TYPE_DICTIONARY:
                        var tk := str(tl.get("t", "mine"))
                        if tk == "mine" or tk == "blade":
                                _add_trap(tk, float(tl.get("x", TFTD.TOWER_X - 200.0)), int(tl.get("d", 6)))
        # ---------- v0.3.4 §8 — بازیابی موقعیت و سلامتی آرش ----------
        var ax := float(d.get("arashX", TFTD.TOWER_X + 150.0))
        player.position.x = clampf(ax, TFTD.ARASH_X_MIN, TFTD.ARASH_X_MAX)
        player.position.y = TFTD.GROUND_Y
        player_hp = clampf(float(d.get("playerHp", float(TFTD.BALANCE.player_hp_max))), 1.0, float(TFTD.BALANCE.player_hp_max))
        player_max = float(TFTD.BALANCE.player_hp_max)
        player.weapon_id = economy.current_weapon
        player.gold_ammo = bool(economy.buffs.goldAmmo)
        arshan.reset_run()
        tower_view.reset_cine()
        player.rotation = 0.0
        # v0.2.4 — ادامهٔ بازی هرگز کات‌سین/ویدیوی افتتاحیه را پخش نمی‌کند:
        # اینتروی ساخته‌شده در start_game پاک می‌شود و قفل سینمایی آزاد می‌ماند
        # v0.2.5 بند ۲ — پخش‌کنندهٔ ویدیو هم کامل teardown می‌شود تا ویدیوی اینترو
        # هرگز روی گیم‌پلی ادامه پیدا نکند و صدای آن دوبار پخش نشود
        intro_active = false
        if video_player != null and is_instance_valid(video_player):
                video_player.teardown()
        for c in get_children():
                if c is IntroCine:
                        c.queue_free()
        events.release("cine")
        hud.hide_overlays()
        shop.refresh_backpack()
        _update_hud()
        _announce("ادامهٔ بازی — روزِ پس از مرحلهٔ " + Gfx.fa_num(wave), "از فروشگاه خرید کن و شب را شروع کن")
        # بازگرداندن فروشندهٔ دوره‌گرد اگر موقع ذخیره در بازی بود — با همان کالاهایش
        var d3 := Economy.load_save_data()
        if bool(d3.get("peddlerHere", false)) and mode == "day":
                peddler_stock = _restore_ped_stock(d3.get("peddlerStock", []))
                economy.peddler.here = true
                var look_i := int(d3.get("peddlerLook", 0))
                # v0.3.7 §4 — جهت و موقعیت دقیق ذخیره‌شده: فروشنده از همان سمتی که بود
                # و در همان نقطهٔ x برمی‌گردد (قبلاً dir_from=1 هاردکد بود و موقعیت به
                # «چپ برج» تلپورت می‌شد — گزارش کاربر)
                var ped_dir := int(d3.get("peddlerDirFrom", 1))
                if ped_dir == 0:
                        ped_dir = 1
                peddler.enter(look_i, ped_dir)
                var ped_x := float(d3.get("peddlerX", 0.0))
                if absf(ped_x) > 1.0 and absf(ped_x - TFTD.TOWER_X) > Peddler.STAND_OFF * 0.4:
                        peddler.position.x = ped_x
                else:
                        peddler.position.x = TFTD.TOWER_X - Peddler.STAND_OFF * float(ped_dir)
                peddler.phase = "stay"
                events.acquire("peddler", EventManager.St.MERCHANT_ACTIVE)
                _announce("فروشندهٔ دوره‌گرد همین‌جاست", "پای برج منتظر است — لمسش کن")

func can_play() -> bool:
        return mode == "playing" or mode == "intermission" or mode == "day"

func wave_label_text() -> String:
        return "مرحله " + Gfx.fa_num(maxi(1, wave))

# ---------------- برجک‌ها ----------------
func _add_turret(ttype: String, x: float, y := -1.0) -> Turret:
        var t := Turret.new(ttype, x, y)
        t.world = self
        entities.add_child(t)
        t.setup_after_add()
        turrets.append(t)
        return t

# ---------------- جریان موج‌ها (خط ۶۴۸۳..۶۶۷۶) ----------------
func build_wave_queue(w: int) -> Array:
        if w >= TFTD.FINAL_WAVE:
                return ["boss"]
        var e := Zombie.world_wv_eff(w, TFTD.CHAPTER_1)
        var n := roundi((5.0 + e * 1.85) * TFTD.CHAPTER_1.mulCount)
        var f := roundi(n * 0.32) if e >= float(TFTD.CHAPTER_1.unlockFast) else 0
        var t := maxi(1, roundi(n * 0.16)) if e >= float(TFTD.CHAPTER_1.unlockTank) else 0
        n = maxi(3, n - roundi((f + t) * 0.55))
        var q: Array = []
        for i in range(n):
                q.append("normal")
        for i in range(f):
                q.append("fast")
        for i in range(t):
                q.append("tank")
        for i in range(q.size() - 1, 0, -1):
                var j := randi_range(0, i)
                var tmp = q[i]
                q[i] = q[j]
                q[j] = tmp
        return q

func spawn_interval_for(w: int) -> float:
        var e := Zombie.world_wv_eff(w, TFTD.CHAPTER_1)
        var ch := Zombie.wave_chapter(w)
        var base := clampf(2.15 - e * 0.12 - (ch - 1) * 0.16, 0.6, 2.15)
        # v0.3.1 بخش ۶ — فشار موج‌های ابتدایی شب متعادل‌تر: فاصلهٔ تولید بیشتر در شب ۱ و ۲
        if w <= 1:
                base += float(TFTD.BALANCE.wave1_interval_bonus)
        elif w == 2:
                base += float(TFTD.BALANCE.wave2_interval_bonus)
        return base

func start_wave(n: int) -> void:
        wave = n
        mode = "playing"
        spawn_queue = build_wave_queue(n)
        spawn_timer = 1.2
        spawn_interval = spawn_interval_for(n)
        going_night = false
        # v0.3.1 بخش ۴ — آرش با هر موج سالم‌سر می‌شود (انصاف؛ شفا تدریجی حین موج هم هست)
        player_max = float(TFTD.BALANCE.player_hp_max)
        player_hp = player_max
        player_iframe = 0.0
        player_regen_t = 0.0
        audio.wave_start()
        _announce(wave_label_text(), "دفاع کن!")
        _update_hud()

## پایان موج → روز: v0.3.2 بخش ۷ — اگر آرش افتاده بود، با آرامش صبح به هوش می‌آید
## (شب تمام شده و دفاع موفق بوده — شمارش احیا دیگر معنا ندارد)
func wave_complete() -> void:
        if wave >= WAVES_IN_CH1:
                _chapter1_end()
                return
        if player_down:
                player_down = false
                player_down_t = 0.0
                player.downed = false
                player_hp = maxf(player_hp, float(TFTD.BALANCE.player_revive_canned))
                player_iframe = float(TFTD.BALANCE.player_revive_iframe)
                hud.show_player_down(false, 0.0)
        audio.clear_wave()
        audio.morning()
        var bonus := 14 + wave * 4
        coins += bonus
        economy.coins = coins
        stats.earned += bonus
        add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 56, "جایزهٔ موج: +" + Gfx.fa_num(bonus), Color("#ffd873"), 16)
        _clear_zombies()
        bullets = []
        mode = "day"
        day_target = 1.0
        going_night = false
        slowmo = maxf(slowmo, 0.45)
        _announce("روز شد!", "موج " + Gfx.fa_num(wave) + " پاک شد — شب را شروع کن")
        # v0.2.7 بخش ۱۰ — پنجرهٔ آموزشی شب «اول» قفل مودال می‌گیرد تا ورود فروشنده
        # و دیالوگ afterWave پشت پنجره شروع نشوند (هر دو پس از «فهمیدم» انجام می‌شوند)
        var hint_modal := false
        if wave == 1 and not economy.night_hint_shown and not GameConfig.night_hint_shown:
                hint_modal = events.acquire("info", EventManager.St.INFO_WINDOW)
        # v0.4.4 §1 — ورود فروشنده حالا خودِ صحنهٔ داستانی مدیریت می‌کند (گام
        # «peddler» با ظاهر ثابت CSV) — ورود تصادفی/ملاقات M1 حذف شد
        # رویدادهای داستانی صبح — صحنهٔ CSV موج (تأخیر ۱٫۲ ثانیه + صبرِ ضدتعارض)
        # (تایمر با process_always=false ساخته می‌شود — حین توقفِ مودال نمی‌سوزد)
        story.after_wave(wave)
        # پیام آموزشی تغییر روز به شب — فقط در پایان روز اول، یک‌بار برای همیشه
        # v0.2.7 بخش ۱۰ — باز شدن پنجره = وضعیت مودال INFO_WINDOW: دنیا + دیالوگ‌ها
        # متوقف؛ پس از «فهمیدم» دیالوگ afterWave (که در صف تایمر بود) پخش می‌شود
        if wave == 1 and not economy.night_hint_shown and not GameConfig.night_hint_shown:
                if not hint_modal:
                        paused = true            # fallback نادر — قفل آزاد نبود؛ توقف با پرچم
                hud.show_night_hint()
        economy.save_game()
        _update_hud()

## پایان فصل ۱ — سینماییِ پایان مرجع: چنEND (برج‌سوزی/فرار/راوی) سپس پیروزی
## (chEnd مرجع — هیچ سکانس تازه‌ای ساخته نمی‌شود؛ سوارشدن ماشین فاز بعدی است)
func _chapter1_end() -> void:
        if mode == "chapter_end":
                return
        mode = "chapter_end"
        mouse_down = false
        combo = 0
        _clear_zombies()
        bullets = []
        spawn_queue = []
        if shop.panel_open():
                shop._on_close()
        peddler.reset()
        shop.hide_bubble()
        audio.clear_wave()
        audio.morning()
        # خطوط پایان فصل — عیناً مرجع (t30a1/t30a2/t30n1) سپس پیام + صفحهٔ پیروزی
        # v0.3.6 §7 — پس از دیالوگ: بیتِ آسیب برج (لرزش/ترک/گردوغبار) → ویدیوی فرار
        story.play(StorySys.CH_END, func() -> void:
                hud.announce(StorySys.CH_END_MSG, "آماده‌ی حرکت شو...")
                announce_t = 5.0
                _escape_beat())
        _update_hud()

## v0.3.6 §7 — بیتِ پایانی شب ۶ (بلافاصله صفحهٔ پیروزی باز نمی‌شود):
##   ۱) لرزش فزایندهٔ دوربین + رشد ترک‌های برج (cine_cracks) + دو موج گردوغبار
##      (پایه و طبقات) — آسیب‌دیدگی برج پس از شش شب دیده می‌شود؛
##   ۲) سپس اسلات «ch1_escape» از manifest.json پخش می‌شود (ویدیوی فرار با ماشین
##      از مسیر StoryVideo)؛ اگر فایل هنوز در دسترس نیست → بدون کرش و با گذار
##      کوتاه (۰٫۶ ثانیه) به صفحهٔ پایان فصل می‌رود.
const ESCAPE_BEAT_T := 1.6
func _escape_beat() -> void:
        if mode != "chapter_end":
                return
        tower_view.reset_cine()
        tower_view.cine_cracks = 0.0
        var t := 0.0
        while t < ESCAPE_BEAT_T and mode == "chapter_end":
                var dt := get_process_delta_time()
                t += dt
                var k := clampf(t / ESCAPE_BEAT_T, 0.0, 1.0)
                tower_view.cine_cracks = k
                # لرزش فزاینده — decay خودش را دارد، هر فریم دوباره پر می‌کنیم
                shake = maxf(shake, 2.0 + 5.0 * k)
                # گردوغبار پای برج (غبار فروریختن) — غیرگرافیکی و کارتونی
                if randf() < 0.75:
                        spawn_particles(TFTD.TOWER_X + randf_range(-95.0, 95.0),
                                TFTD.GROUND_Y - randf_range(4.0, 24.0), 2,
                                Color(0.545, 0.475, 0.365, 0.72),
                                {"speed": 46, "life": 0.75, "size": 2.6, "grav": -34, "spread": PI})
                # غبار ریز از طبقه‌ها + خرده‌آوار چوبی از بام
                if randf() < 0.4:
                        spawn_particles(TFTD.TOWER_X + randf_range(-46.0, 46.0),
                                TFTD.TOWER_TOP_Y + randf_range(16.0, 96.0), 2,
                                Color(0.62, 0.55, 0.45, 0.55),
                                {"speed": 24, "life": 0.8, "size": 2.2, "grav": 60, "spread": PI})
                await get_tree().process_frame
        if mode != "chapter_end":
                return
        tower_view.cine_cracks = 1.0     # ترک‌ها به‌عنوان شاهد آسیب شب ۶ می‌مانند
        shake = 0.0
        if StoryVideoPlayer.has_video("ch1_escape"):
                audio.music_stop()
                video_player.play("ch1_escape", func() -> void:
                        _victory_phase1())
        else:
                # فایل ویدیوی فرار هنوز ثبت نشده — گذار کوتاه و رفتن به پایان فصل
                await get_tree().create_timer(0.6).timeout
                if mode == "chapter_end":
                        _victory_phase1()

func _victory_phase1() -> void:
        mode = "victory"
        mouse_down = false
        combo = 0
        day_target = 1.0
        # v0.3.9 §5 — سیوِ دورِ تمام‌شدهٔ فصل ۱ پاک می‌شود (درخواست کاربر):
        # فصل ۱ فقط همین‌جا تمام می‌شود و ادامه‌ای وجود ندارد؛ باقی‌ماندن سیو
        # باعث می‌شد منوی اصلی پیام گمراه‌کنندهٔ «شبِ ذخیره‌شده: ۷» نشان دهد و
        # دکمهٔ «ادامه» بازیکن را به موج ۱ یا موج ۷ِ خالی ببرد. با پاک‌کردن سیو،
        # منو «سیوی نیست» می‌شود و ادامه غیرفعال است.
        Economy.delete_save()
        economy.saved_wave = 0
        spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 30, 30, Color("#ffd873"), {"speed": 240, "life": 1.1, "size": 3, "grav": 350})
        spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 30, 20, Color("#7bd389"), {"speed": 200, "life": 1.0, "size": 2.6, "grav": 350})
        if shop.panel_open():
                shop._on_close()       # پنل فروشگاه روی صفحهٔ پیروزی نمی‌ماند
        peddler.reset()
        hud.hide_announce()
        shop.hide_bubble()
        hud.show_victory(stats.kills, stats.earned, stats.maxCombo, stats.turKills, int(ceil(tower_hp)))
        _update_hud()

func start_night() -> void:
        if mode != "day" or going_night:
                return
        # v0.4.4 §2 — تا تمام شدن کامل صف دیالوگ، شب شروع نمی‌شود (دکمه هم مخفی است)
        if story != null and story.busy():
                return
        going_night = true
        audio.dusk()
        audio.click()
        # v0.3.0 — بازگشت امن: اگر آرش روی بام/در حال پله است، قبل از تاریکی پایین می‌آید
        # (بستن مسیر در شب هیچ‌وقت باعث گیر افتادن شخصیت نمی‌شود — بند ۱۰ دستور)
        _safe_return_from_roof()
        # v0.4.2 §2 — دکمهٔ شب در نوار بالای hud است؛ «بلافاصله مخفی» در همان فریم
        # (hideDayPanel مرجع) + شرط نمایانی در hud._process از فریم بعد هم تأیید می‌کند
        if hud != null and hud.night_btn != null:
                hud.night_btn.visible = false
        if shop.ped_dialog_open():
                shop.close_ped_dialog()     # dlg-on مرجع: با شروع شب دیالوگ بسته می‌شود
        # بدرقهٔ فروشنده — از همان سمتی که آمد (خط ۱۲۳۶۰ مرجع)
        # v0.3.8 §4 — خروجِ سریع (۴۰۰px/s ≈ هم‌گام با تاریک‌شدن) تا در موج‌های شب
        # کنار برج جا نماند؛ سیگنال left هم فقط پس از خروجِ واقعی از صحنه صادر می‌شود.
        if peddler.active:
                peddler.leave(true)
                shop.hide_bubble()
                _announce("غروب شد... باید رفت.", "فروشندهٔ دوره‌گرد رفت — شب بعد شاید برگشت")
        economy.peddler.here = false
        economy.save_game()
        day_target = 0.0
        _announce("شب می‌شود...", "موج " + Gfx.fa_num(wave + 1) + " در راه است — آماده باش!")
        # v0.4.4 §1 — پیش از موج آخر، صحنهٔ ۰۹ (آخرین شب) در صبحِ همان روز پخش شده است؛
        # خط‌های preFinalWave قدیمی حذف شدند (۰۹۵..۰۹۸ همان محتوا را با صدای واقعی می‌گویند)

func spawn_zombie(ztype: String) -> Zombie:
        var z := Zombie.make(ztype, wave, TFTD.CHAPTER_1, self)
        entities.add_child(z)
        zombies.append(z)
        spawn_particles(8.0 if z.dir > 0 else TFTD.WORLD_W - 8.0, TFTD.GROUND_Y - 4, 5, Color(0.353, 0.29, 0.2),
                {"speed": 55, "life": 0.4, "size": 2.2, "grav": 180, "up": true})
        _update_hud()
        return z

## رویداد «مکثِ گله» — شب ۲ مرجع: زامبی‌ها وسطِ راه مکث می‌کنند و گوش می‌سپارند
func _horde_listen() -> void:
        var n := 0
        for z in zombies:
                if not z.dead:
                        z.listen_t = 2.4 + randf_range(0.0, 0.6)
                        n += 1
        if n > 0:
                shake = maxf(shake, 2.0)

# ---------------- فروشندهٔ دوره‌گرد (خط ۱۲۶۳۶ مرجع) ----------------
## هر روز (فقط در حالت day): بعد از ۱ روزِ خالی، شانس ۵۵٪ — با ۴ ظاهر اسپرایتی
## v0.2.4 بخش ۲ — ورود فروشنده فقط از حالت آزاد (IDLE)؛ اگر بازیکن مشغول رادیو/
## دیالوگ/فروشگاه/کوله باشد، ورود به تعویق می‌افتد و گم نمی‌شود (وضعیت: در انتظار).
func peddler_roll(force := false) -> void:
        economy.peddler.here = false
        peddler.reset()
        _ped_pending = {}
        _ped_grace = 0.0
        var rolled := false
        if force:
                economy.peddler.cd = 1
                economy.peddler.visits += 1
                peddler_stock = _pick_rare_stock()
                rolled = true
        else:
                if int(economy.peddler.cd) > 0:
                        economy.peddler.cd -= 1
                        return
                if randf() < TFTD.PED_CHANCE:
                        economy.peddler.cd = 1
                        economy.peddler.visits += 1
                        peddler_stock = _pick_rare_stock()
                        rolled = true
        if not rolled:
                return
        var v0 := maxi(0, int(economy.peddler.visits) - 1)
        var look := v0 % TFTD.PED_LOOKS.size()
        var dir_from := 1 if v0 % 2 == 0 else -1
        # ملاقات ۱ داستانی — عیناً MEET[1].look مرجع: شنل‌پوش از سمت چپ
        if peddler.meeting == "m1":
                look = 0
                dir_from = 1
        _ped_enter(look, dir_from)

## ورود واقعی فروشنده — فقط با گرفتن قفل MERCHANT_ACTIVE
func _ped_enter(look: int, dir_from: int) -> void:
        if not events.acquire("peddler", EventManager.St.MERCHANT_ACTIVE):
                # بازیکن مشغول است — در صف انتظار می‌ماند؛ با فاصلهٔ کوتاه بعد از آزادشدن می‌آید
                if _ped_pending.is_empty():
                        _ped_pending = {"look": look, "dir": dir_from, "status": "pending"}
                        _ped_grace = 0.0
                return
        _ped_pending = {}
        _ped_grace = 0.0
        peddler.enter(look, dir_from)
        economy.peddler.here = true
        audio.peddler()
        _announce("فروشنده‌ای از راه می‌رسد...", "پای برج منتظر است — لمسش کن و کالای کمیاب ببین")

## بازگرداندن کالاهای فروشنده از سیو — فقط کالاهای معتبر
func _restore_ped_stock(arr) -> Array:
        var out: Array = []
        if typeof(arr) != TYPE_ARRAY:
                return out
        for e in arr:
                if typeof(e) != TYPE_DICTIONARY:
                        continue
                var id := str(e.get("id", ""))
                if id == "" or (not bool(e.get("bp", false)) and not TFTD.RARE.has(id)) \
                                or (bool(e.get("bp", false)) and not TFTD.BLUEPRINTS.has(id)):
                        continue
                # v0.4.4 §4 — قیمت پویای قفل‌شدهٔ بازدید هم در سیو می‌ماند (سیوهای قدیمی
                # بدون قیمت → کلید «price» گذاشته نمی‌شود تا قیمت جدول استفاده شود)
                var out_item := {"id": id, "bp": bool(e.get("bp", false)), "bought": bool(e.get("bought", false))}
                var pr := int(e.get("price", 0))
                if pr > 0:
                        out_item["price"] = pr
                out.append(out_item)
        return out

## انتخاب کالای این بازدید (خط ۱۲۶۵۶) — نقشه + کالای کمیاب
func _pick_rare_stock() -> Array:
        var visits := int(economy.peddler.visits)
        var stock: Array = []
        if visits >= 1:
                var closed: Array = []
                for k in TFTD.BLUEPRINTS:
                        if not bool(economy.bps[k]):
                                closed.append(k)
                if not closed.is_empty() and randf() < 0.7:
                        closed.shuffle()
                        stock.append({"id": closed[0], "bp": true, "bought": false})
        var perm_left: Array = []
        for k in ["vest", "goldAmmo", "helmet"]:
                if not bool(economy.buffs[k]):
                        perm_left.append(k)
        var consum: Array = ["airstrike", "freezeBomb", "adrenaline"]
        var pool: Array = perm_left + consum
        pool.shuffle()
        var n := 1 + (1 if randf() < 0.65 else 0) - (1 if not stock.is_empty() else 0)
        var take := maxi(1, n)
        for i in range(mini(take, pool.size())):
                stock.append({"id": pool[i], "bought": false})
        return stock

## گفتگوی فروشنده از طریق زیرنویس یکپارچهٔ پایین صفحه (بخش ۳)
## گفتگوی فروشنده — عادی یا ملاقات ۱ داستانی (بخش ۵ v0.2.3)
## گفتگوی فروشنده — عادی یا ملاقات ۱ داستانی (بخش ۵ v0.2.3)
## v0.2.4 اصلاح: هر سه خط M1 با صفِ زیرنویس پشت‌سرهم پخش می‌شود (در v0.2.3 فقط خط اول پخش می‌شد)
func _on_ped_talk_line(idx: int) -> void:
        # v0.4.4 — گفت‌وگوی فروشنده کاملاً از صف داستان (CSV) پخش می‌شود؛
        # سیگنال رسیدن فروشنده دیگر زیرنویس مستقل نمی‌سازد
        ped_line_idx = idx

## v0.4.4 — گام «shop» صحنه: فاز فروشنده به stay + تضمین نقشهٔ تسلا در بازدید اول
## + باز شدن پنجرهٔ دستفروش (تا بسته‌شدنش صف صبر می‌کند — بند ۲ دستور)
func story_open_peddler_shop() -> void:
        shop.panel.visible = false
        shop.collapsed = true
        shop._apply_collapsed()
        if story != null and story.scene_running == "03_baad_shab2_forooshande1" \
                        and not bool(economy.bps.tesla):
                # کالای ویژهٔ بازدید ۱ (شنل‌پوش): نقشهٔ ساخت تسلا تضمین می‌شود — با قیمت پویا
                peddler_stock = [{"id": "tesla", "bp": true, "bought": false}]
                _apply_dynamic_prices()
        peddler.open_shop()
        shop.open_ped_dialog()

## بسته شدن پنجرهٔ دستفروش توسط بازیکن — صف داستان ادامه پیدا می‌کند (زنجیرهٔ ۰۶→۰۷)
func on_ped_dialog_closed() -> void:
        if story != null:
                story.on_shop_closed()

## v0.4.4 — ورود داستانی فروشنده با ظاهر ثابت صحنه + قفل قیمت پویا در لحظهٔ ورود
func peddler_enter_for_scene(look: int) -> void:
        economy.peddler.here = false
        peddler.reset()
        peddler.meeting = ""
        _ped_pending = {}
        _ped_grace = 0.0
        economy.peddler.cd = 1
        economy.peddler.visits += 1
        peddler_stock = _pick_rare_stock()
        _apply_dynamic_prices()
        var dir_from := 1 if look % 2 == 0 else -1
        _ped_enter(look, dir_from)

## v0.4.4 §4 — قیمت پویا: ۶۰..۹۲٪ سکه‌های فعلی، مضرب ۵، کف منطقی؛
## قفل شدن در لحظهٔ ورود (در هر آیتم ذخیره و در سیو حفظ می‌شود)
func _apply_dynamic_prices() -> void:
        for it in peddler_stock:
                if typeof(it) != TYPE_DICTIONARY or bool(it.get("bought", false)):
                        continue
                var base := float(maxi(1, coins))
                var step := float(TFTD.PED_DYN_STEP)
                var p := int(round(base * randf_range(TFTD.PED_DYN_LO, TFTD.PED_DYN_HI) / step)) * TFTD.PED_DYN_STEP
                it["price"] = maxi(TFTD.PED_DYN_MIN, p)

func _on_ped_left() -> void:
        shop.hide_bubble()

func _on_bubble_advanced() -> void:
        # حباب قدیمی حذف شد — ادامهٔ گفتگو با لمس صفحه روی زیرنویس (بخش ۳)
        subs.advance()

## خرید از دستفروش: ۳۰٪ تقلبی (خط ۱۲۸۹۵)
func buy_rare(idx: int) -> void:
        if peddler.phase != "stay" or idx < 0 or idx >= peddler_stock.size():
                return
        var it: Dictionary = peddler_stock[idx]
        if bool(it.get("bought", false)):
                return
        var is_bp: bool = it.get("bp", false)
        var id := str(it.id)
        var r: Dictionary = TFTD.BLUEPRINTS[id] if is_bp else TFTD.RARE[id]
        # v0.4.4 §4 — قیمت پویای قفل‌شدهٔ این بازدید (نبود → قیمت جدول)
        var price := int(it.get("price", r.price))
        if coins < price:
                audio.deny()
                shop.deny_stock(idx)
                _deny_message(price)
                return
        coins -= price
        economy.coins = coins
        it.bought = true
        if randf() < TFTD.PED_SCAM and not is_bp:
                # کلک خوردی! کالای تقلبی — سکه می‌سوزد (خط ۱۲۹۰۵)
                audio.scam()
                shop.scam_shake()
                _announce("بهت کلک زد!", "کالا تقلبی بود — " + Gfx.fa_num(price) + " سکه‌ات پرت شد!")
                spawn_particles(150, 180, 18, Color("#9f8fd0"), {"speed": 170, "life": 0.75, "size": 2.6, "grav": 280})
                _update_hud()
                economy.save_game()
                return
        if is_bp:
                economy.bps[id] = true
                audio.buy()
                _announce("نقشه باز شد: " + str(r.name), "حالا از تب «برجک‌ها» نصبش کن — " + str(TFTD.TURRETS[id].name))
                spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 20, 22, Color(str(r.color)), {"speed": 180, "life": 0.7, "size": 2.8, "grav": 260, "up": true})
                # دیالوگ دستفروش باز می‌ماند — فقط کالاهای باقی‌مانده تازه می‌شوند (بخش ۶)
                _update_hud()
                economy.save_game()
                return
        if not economy.give_item(id):
                # کوله پر بود → سکه برمی‌گردد (خط ۱۲۹۲۸)
                coins += price
                economy.coins = coins
                it.bought = false
                _announce("کوله‌پشتی پر است!", "از پنجرهٔ کوله‌پشتی (نوار بالا) مصرف کن")
                shop.deny_stock(idx)
                _update_hud()
                return
        audio.buy()
        _announce("گرفتی: " + str(r.name), "از کوله‌پشتی مصرفش کن — " + str(r.desc))
        _update_hud()
        economy.save_game()

# ---------------- خریدهای فروشگاه (هم‌ارز attemptBuy — خط ۱۶۷۶) ----------------
func _deny_message(price := 0) -> void:
        _announce("سکه کافی نداری!", ("قیمت: " + Gfx.fa_num(price) + " سکه — با کشتن زامبی‌ها سکه جمع کن") if price > 0 else "پول کافی نداری")

func attempt_buy(kind: String) -> void:
        if not can_play():
                return
        audio.click()
        # سلاح‌های یک‌بار خرید — مالکیت دائمی (خط ۲۸٫۰)
        if kind == "pistol":
                select_weapon("pistol")
                return
        if kind == "shotgun" or kind == "mg":
                if bool(economy.weapon_owned[kind]):
                        select_weapon(kind)
                        return
                var price := int(TFTD.WEAPONS[kind].price)
                if coins < price:
                        shop.deny_tile(kind)
                        _deny_message(price)
                        return
                coins -= price
                economy.coins = coins
                economy.weapon_owned[kind] = true
                economy.weapon_spent += price
                economy.weapon_owned["pistol"] = true
                audio.buy()
                select_weapon(kind)
                _announce(str(TFTD.WEAPONS[kind].name) + " مالِ خودت شد", "با کلید " + str(TFTD.WEAPONS[kind].key) + " هر وقت خواستی عوضش کن")
                _update_hud()
                shop.refresh_all()
                economy.save_game()
                return
        # تعمیر سریع
        if kind == "repair":
                if tower_hp >= tower_max - 0.5:
                        shop.deny_tile(kind)
                        return
                var u: Dictionary = TFTD.UPGRADES.repair
                if coins < int(u.price):
                        audio.deny()
                        shop.deny_tile(kind)
                        _deny_message(int(u.price))
                        return
                coins -= int(u.price)
                economy.coins = coins
                audio.buy()
                heal_tower(int(round(tower_max * float(u.frac))))
                _update_hud()
                shop.refresh_all()
                economy.save_game()
                return
        # ارتقاهای سطح‌دار
        if TFTD.UPGRADES.has(kind) and kind != "repair":
                var up: Dictionary = TFTD.UPGRADES[kind]
                var lvl := int(economy.upgrades[kind])
                if lvl >= int(up.max):
                        return
                var price2 := economy.price_of(kind)
                if coins < price2:
                        audio.deny()
                        shop.deny_tile(kind)
                        _deny_message(price2)
                        return
                coins -= price2
                economy.coins = coins
                economy.upgrades[kind] = lvl + 1
                audio.buy()
                if kind == "health":
                        tower_max += float(int(up.bonus))
                        tower_hp = minf(tower_max, tower_hp + float(int(up.bonus)))
                        add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 40, "+" + Gfx.fa_num(int(up.bonus)), Color("#6fce62"), 15)
                if kind == "turretUp":
                        for t in turrets:
                                spawn_particles(t.position.x, t.position.y - 18, 10, Color("#ffd873"), {"speed": 130, "life": 0.5, "size": 2.2, "grav": 250, "up": true})
                        if not turrets.is_empty():
                                add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 40, "برجک‌ها قوی‌تر شدند!", Color("#ffd873"), 14)
                if kind == "trap" and lvl == 0:
                        spawn_particles(TFTD.TOWER_X, TFTD.GROUND_Y - 8, 16, Color("#ffcf6e"), {"speed": 150, "life": 0.5, "size": 2.5, "grav": 300, "up": true})
                        shake = minf(8.0, shake + 4.0)
                _update_hud()
                shop.refresh_all()
                economy.save_game()
                return
        # وسایل بقا
        if TFTD.GEAR.has(kind):
                buy_gear(kind)
                return

## خرید وسایل بقا: چراغ‌قوه یک‌بار؛ بقیه به کوله‌پشتی می‌روند (خط ۱۱۴۷۴)
func buy_gear(kind: String) -> void:
        if not can_play():
                return
        var g: Dictionary = TFTD.GEAR[kind]
        if kind == "flashlight":
                if bool(economy.torch.owned):
                        shop.deny_tile(kind)
                        return
                if coins < int(g.price):
                        audio.deny()
                        shop.deny_tile(kind)
                        _deny_message(int(g.price))
                        return
                coins -= int(g.price)
                economy.coins = coins
                audio.buy()
                economy.torch.owned = true
                economy.torch.battery = 100.0
                _announce("چراغ‌قوه گرفتی!", "برای مه و قطع برق (فازهای بعد) — باتری: ۱۰۰٪")
                spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 20, 16, Color("#f5d76e"), {"speed": 150, "life": 0.6, "size": 2.4, "grav": 250, "up": true})
                economy.save_game()
                _update_hud()
                shop.refresh_all()
                return
        if coins < int(g.price):
                audio.deny()
                shop.deny_tile(kind)
                _deny_message(int(g.price))
                return
        if not economy.give_item(kind):
                _announce("کوله‌پشتی پر است!", "از پنجرهٔ کوله‌پشتی (نوار بالا) مصرف کن")
                shop.deny_tile(kind)
                return
        coins -= int(g.price)
        economy.coins = coins
        audio.buy()
        add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 46, str(g.name) + " → کوله", Color("#9fe08a"), 13)
        economy.save_game()
        _update_hud()
        shop.refresh_all()

# ---------------- نصب برجک (خط ۱۲۴۸ مرجع) ----------------
## بررسی محل نصب — خروجی همیشه با دلیل فارسی؛ منطقِ «چرا» فقط همین‌جاست (بند ۶)
## ۱) نوار جدول کنار خیابان (ممنوعیت وسط جاده/مسیر زامبی‌ها — بخش ۱۷.۲)
## ۲) بیرون پایهٔ برج ۳) فاصله از برجک‌های موجود (جایگاه پر)
## ۴) دور از چاله‌ها — سکه/سقف هم این‌جا چک می‌شوند تا وضعیتِ پیش‌نمایش کامل باشد
func placement_check(x: float, y: float, kind: String) -> Dictionary:
        # v0.3.4 §5 — مین/تیغ: روی جاده (مسیر خودِ زامبی‌ها) + جدول؛ فاصله از هم؛ سقف جدا
        if kind == "mine" or kind == "blade":
                return _trap_check(x, y, kind)
        var td: Dictionary = TFTD.TURRETS[kind]
        if turrets.size() >= TFTD.MAX_TURRETS:
                return {"valid": false, "reason": PLACE_ERR_MAX}
        if coins < int(td.price):
                return {"valid": false, "reason": PLACE_ERR_COINS}
        var y_min := TFTD.GROUND_Y + float(TFTD.BALANCE.placement_y_min)
        var y_max := TFTD.GROUND_Y + float(TFTD.BALANCE.placement_y_max)
        if y < y_min or y > y_max:
                return {"valid": false, "reason": PLACE_ERR_GROUND}
        if x < 26.0 or x > TFTD.WORLD_W - 26.0:
                return {"valid": false, "reason": PLACE_ERR_GROUND}
        if absf(x - TFTD.TOWER_X) < TFTD.TOWER_BASE_HALF + 34.0:
                return {"valid": false, "reason": PLACE_ERR_GROUND}
        for t in turrets:
                if Vector2(t.position.x - x, t.position.y - y).length() < 44.0:
                        return {"valid": false, "reason": PLACE_ERR_OCCUPIED}
        # v0.4.4 — برکه‌های ثابت قدیمی محیط (fallback حذف‌شده) همین‌جا نگه داشته می‌شوند؛
        # نصب برجک روی آن‌ها همچنان ممنوع است (همان سه برکهٔ مرجع)
        for p in TFTD.SCENERY_PUDDLES:
                if absf(x - float(p.x)) < float(p.w) / 2.0 + 8.0:
                        return {"valid": false, "reason": PLACE_ERR_GROUND}
        return {"valid": true, "reason": ""}

## v0.3.4 §5 — اعتبارسنجی نصب مین/تیغ: نوار جاده + جدول (فقط جایی که زامبی رد می‌شود)
func _trap_check(x: float, y: float, kind: String) -> Dictionary:
        var max_n := int(TFTD.BALANCE.mine_max) if kind == "mine" else int(TFTD.BALANCE.blade_max)
        var have := 0
        for tr in traps:
                if is_instance_valid(tr) and tr.ttype == kind:
                        have += 1
        if have >= max_n:
                return {"valid": false, "reason": TRAP_ERR_MAX}
        var price := int(TFTD.BALANCE.mine_price) if kind == "mine" else int(TFTD.BALANCE.blade_price)
        if coins < price:
                return {"valid": false, "reason": PLACE_ERR_COINS}
        # نوار جاده + جدول: زامبی‌ها در y ≈ GROUND_Y−۲۷..GROUND_Y رد می‌شوند
        var y_min_t := TFTD.GROUND_Y - 34.0
        var y_max_t := TFTD.GROUND_Y + float(TFTD.BALANCE.placement_y_max)
        if y < y_min_t or y > y_max_t:
                return {"valid": false, "reason": TRAP_ERR_GROUND}
        if x < 26.0 or x > TFTD.WORLD_W - 26.0:
                return {"valid": false, "reason": TRAP_ERR_GROUND}
        # داخل پایهٔ برج ممنوع (در پناهگاه تله نگذار)
        if absf(x - TFTD.TOWER_X) < 96.0:
                return {"valid": false, "reason": TRAP_ERR_GROUND}
        # فاصله از تله‌ها و برجک‌ها
        for tr in traps:
                if is_instance_valid(tr) and absf(tr.position.x - x) < 30.0:
                        return {"valid": false, "reason": PLACE_ERR_OCCUPIED}
        for t in turrets:
                if is_instance_valid(t) and absf(t.position.x - x) < 34.0:
                        return {"valid": false, "reason": PLACE_ERR_OCCUPIED}
        return {"valid": true, "reason": ""}

## سازگاری با تست‌های قدیمی — امضای بدون نوع
func placement_valid(x: float, y: float, kind: String = "gatling") -> bool:
        return bool(placement_check(x, y, kind).valid)

func start_placement(kind: String) -> void:
        if not can_play():
                return
        # v0.3.2 بخش ۷ — حین ازپاافتادگی آرش، نصب برجک انجام نمی‌شود (دفاع خودکار جریان دارد)
        if player_down:
                _announce("الان نمی‌شود", "آرش از پا افتاده — اول احیا کن")
                return
        var is_trap := kind == "mine" or kind == "blade"
        if not placing.is_empty():
                if str(placing.get("type", "")) == kind:
                        cancel_placement(true)
                else:
                        # v0.3.4 — تعویض هدف نصب با ریست کامل وضعیت (قبلاً کلید pos/valid جا می‌ماند)
                        cancel_placement(false)
                        _start_placement_now(kind, is_trap)
                return
        _start_placement_now(kind, is_trap)

func _start_placement_now(kind: String, is_trap: bool) -> void:
        var td: Dictionary = TFTD.TURRETS[kind] if not is_trap else {}
        var price := int(TFTD.BALANCE.mine_price) if kind == "mine" else (int(TFTD.BALANCE.blade_price) if kind == "blade" else int(td.price))
        var item_name := ("مین" if kind == "mine" else "تیغ خاردار") if is_trap else str(td.name)
        if not is_trap:
                if bool(td.get("rare", false)) and not bool(economy.bps[kind]):
                        audio.deny()
                        _announce("نقشهٔ ساخت نداری!", "این برجک ویژه فقط از «دستفروش مرموز» باز می‌شود")
                        shop.deny_tile(kind)
                        return
                if turrets.size() >= TFTD.MAX_TURRETS:
                        audio.deny()
                        shop.deny_tile(kind)
                        _announce("سقف برجک‌ها پر است!", "حداکثر " + Gfx.fa_num(TFTD.MAX_TURRETS) + " برجک روی نقشه جا می‌شود")
                        return
        else:
                var max_n := int(TFTD.BALANCE.mine_max) if kind == "mine" else int(TFTD.BALANCE.blade_max)
                var have := 0
                for tr in traps:
                        if is_instance_valid(tr) and tr.ttype == kind:
                                have += 1
                if have >= max_n:
                        audio.deny()
                        shop.deny_tile(kind)
                        _announce(TRAP_ERR_MAX, "")
                        return
        if coins < price:
                audio.deny()
                shop.deny_tile(kind)
                _deny_message(price)
                return
        placing = {"type": kind, "pos": Vector2(mouse), "valid": false, "reason": ""}
        place_reject_n = 0
        # v0.2.9 — پنل جمع می‌شود (نه حذف) تا بازیکن بتواند برجک دیگری را عوض کند؛
        # نوار تأیید/لغو پایین صفحه + پیش‌نمایش شبح‌وار فعال می‌شوند
        shop.collapsed = true
        shop._apply_collapsed()
        shop.show_placement(kind)
        # v0.3.6 §4 — راهنمای شفاف مین/تیغ: بازیکن باید بداند «کجا» بکار/نصب کند؛
        # نوار تأیید/انصراف پایین صفحه هم برای تله‌ها فعال است (shop.show_placement)
        if kind == "mine":
                _announce("کاشت مین", "روی جادهٔ خاکی لمس/کلیک کن — مین جایی کاشته می‌شود که زامبی‌ها رد می‌شوند؛ «انصراف» پایین صفحه لغو می‌کند")
        elif kind == "blade":
                _announce("نصب تیغ خاردار", "روی جادهٔ خاکی لمس/کلیک کن — تیغ مسیر زامبی‌ها را می‌بُرد؛ «انصراف» پایین صفحه لغو می‌کند")
        else:
                _announce("نصب " + item_name, "محل نصب را لمس/کلیک کن — سبز = مجاز، قرمز = غیرمجاز")

func cancel_placement(notify: bool) -> void:
        if placing.is_empty():
                return
        placing = {}
        shop.hide_placement()
        if notify:
                hud.announce("نصب لغو شد", "")
                announce_t = 0.9

## تأیید نصب — دسکتاپ: کلیک روی محل | لمس: دکمهٔ «تأیید نصب» (بند ۶ گام‌های ۶..۸)
## سکه فقط پس از اعتبارسنجی کامل و همین‌جا کم می‌شود؛ شکست = بدون هزینه
func confirm_placement() -> void:
        if placing.is_empty():
                # دفاعی: دکمهٔ تأیید فقط در حالت نصب دیده می‌شود
                _announce(PLACE_ERR_SELECT, "")
                return
        var kind := str(placing.get("type", ""))
        var is_trap := kind == "mine" or kind == "blade"
        var td: Dictionary = TFTD.TURRETS[kind] if not is_trap else {}
        var price := int(TFTD.BALANCE.mine_price) if kind == "mine" else (int(TFTD.BALANCE.blade_price) if kind == "blade" else int(td.price))
        var p: Vector2 = placing.get("pos", mouse)
        var chk := placement_check(p.x, p.y, kind)
        if not bool(chk.valid):
                # ناموفق — هیچ سکه‌ای کم نمی‌شود؛ دلیل مشخص فارسی + لغش شدید نشانگر؛
                # v0.3.4 §5: پنج تلاش ناموفق = لغو خودکار نصب با پیام روشن (قبلاً ۳ و خیلی زود بود)
                audio.deny()
                placing.valid = false
                placing.reason = str(chk.reason)
                place_reject_n += 1
                place_ghost.reject_flash = 1.0
                hud.announce(str(chk.reason), "محل دیگری را انتخاب کن یا «انصراف» بزن")
                announce_t = 1.8
                shop.deny_tile(kind)
                push_warning("[Placement] rejected: kind=%s pos=%s reason=%s n=%d" % [kind, str(p), str(chk.reason), place_reject_n])
                _update_placement_state()
                if place_reject_n >= int(TFTD.BALANCE.placement_reject_max):
                        cancel_placement(false)
                        _announce("نصب لغو شد", "پنج بار محلِ نامجاز تأیید شد — برای نصب دوباره از فروشگاه شروع کن")
                return
        if coins < price:
                # بین پیش‌نمایش و تأیید سکه کم شده؟ — خطای واقعی: لاگ + پیام
                push_error("[Placement] coins changed during placement: %d < %d" % [coins, price])
                audio.deny()
                _announce(PLACE_ERR_COINS, "")
                cancel_placement(false)
                return
        coins -= price
        economy.coins = coins
        if is_trap:
                _add_trap(kind, p.x)
        else:
                _add_turret(kind, p.x, p.y)
        audio.place_t()
        spawn_particles(p.x, p.y, 14, Color("#cfd8e6"), {"speed": 130, "life": 0.5, "size": 2.4, "grav": 320, "up": true})
        placing = {}
        shop.hide_placement()
        # v0.3.4 §5 — پیام نصب موفق (دستور: «پیام نصب موفق نمایش داده شود»)
        var ok_name := ("مین" if kind == "mine" else "تیغ خاردار") if is_trap else str(TFTD.TURRETS[kind].name)
        _announce(ok_name + " نصب شد", "وسیله روی زمین فعال است")
        economy.save_game()
        _update_hud()
        shop.refresh_all()

## v0.3.4 §5 — افزودن تلهٔ نصب‌شده به دنیا (مین/تیغ — PlacedTrap واقعی روی زمین)
func _add_trap(ttype: String, x: float, dur := 6) -> PlacedTrap:
        var tr := PlacedTrap.new(ttype, x, dur)
        tr.world = self
        entities.add_child(tr)
        traps.append(tr)
        return tr

## سازگاری با کدهای قبلی
func handle_place_click() -> void:
        confirm_placement()

## به‌روزرسانی وضعیت پیش‌نمایش (موقعیت/اعتبار/دلیل) — از _process و ورودی لمس
func _update_placement_state() -> void:
        if placing.is_empty():
                return
        var kind := str(placing.get("type", ""))
        var p: Vector2 = placing.get("pos", mouse)
        var chk := placement_check(p.x, p.y, kind)
        placing.pos = p
        placing.valid = bool(chk.valid)
        placing.reason = str(chk.reason)
        shop.set_placement_state(bool(chk.valid), str(chk.reason))

# ---------------- سلاح‌ها ----------------
func select_weapon(id: String) -> void:
        if not TFTD.WEAPONS.has(id) or not bool(economy.weapon_owned[id]):
                if economy.current_weapon == id:
                        economy.weapon_owned["pistol"] = true
                        economy.current_weapon = "pistol"
                return
        if economy.current_weapon == id:
                return
        economy.current_weapon = id
        add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 52, str(TFTD.WEAPONS[id].name), Color("#8fd6ff"), 14)
        shop.refresh_all()

func weapon_dmg() -> int:
        return economy.weapon_dmg(economy.current_weapon, adren_t > 0.0)

func gun_anchor() -> Vector2:
        # v0.2.7 بند ۱۳ — لنگر اسلحه با مقیاس بدن هم‌رشد می‌شود (زانوی آرش)
        return player.position + Vector2(0.0, TFTD.GUN_KNEE_Y)

func gun_muzzle() -> Vector2:
        var w: Dictionary = TFTD.WEAPONS[economy.current_weapon]
        var a := gun_anchor()
        # طول لولهٔ منطقی هم با ضریب تناسب بدن مقیاس می‌شود تا با رندر یکی باشد
        return a + Vector2(cos(aim_angle), sin(aim_angle)) * ((float(w.barrel) + 6.0) * TFTD.GUN_K)

## v0.3.5 §7 — سقف زاویهٔ شلیک به بالا (حدود ۲۰ درجه — دستور کاربر):
## شلیک افقی/کمی رو به بالا آزاد، شلیک تقریباً عمودی به آسمان ممنوع؛
## جهت چپ/رست حفظ می‌شود و همین تابع برای رندر لوله، دهانه و مسیر گلوله به‌کار می‌رود
func _clamp_aim_angle(a: float) -> float:
        if a >= 0.0:
                return a                       # نیم‌صفحهٔ پایین (به سمت زمین) — آزاد
        var max_up := deg_to_rad(float(TFTD.BALANCE.aim_max_up_deg))
        var elev := minf(-a, PI + a)           # فاصلهٔ زاویه‌ای از افق در نیم‌صفحهٔ بالا
        if elev <= max_up:
                return a
        var side := 0                          # سمت افقی حفظ شود (راست +۱ / چپ −۱)
        if cos(a) > 0.0001:
                side = 1
        elif cos(a) < -0.0001:
                side = -1
        else:
                side = 1 if player.facing_direction >= 0 else -1   # عمودِ کامل = سمت نگاه
        return -max_up if side > 0 else -(PI - max_up)

func update_aim() -> void:
        var a := gun_anchor()
        aim_angle = _clamp_aim_angle(atan2(mouse.y - a.y, mouse.x - a.x))

func try_shoot() -> void:
        if fire_timer > 0:
                return
        var wid := economy.current_weapon
        var w: Dictionary = TFTD.WEAPONS[wid]
        fire_timer = economy.fire_rate(wid, power_rapid > 0.0)
        update_aim()
        # v0.3.6 §1 — نقطهٔ شروع گلوله/جرقه همیشه «نوک واقعی لولهٔ اسپرایت» است:
        # عادی = دهانهٔ پوز شلیک (فریم شعله)؛ اگر انیمیشن شلیک در دسترس نبود هم
        # مسیر برداریِ ارتفاع زانو استفاده نمی‌شود — همان muzzle_local اندازه‌گیری‌شده
        # با فلیپ scale.x منفی (گزارش کاربر: «هیچ تیری از وسط بدن خارج نشود»)
        var m := player.muzzle_world_any(1 if mouse.x >= player.position.x else -1)
        # v0.2.8 بند ۳ — افکت شلیک مخصوص همان سلاح: بدن از فریمِ شعلهٔ دهانه
        # شروع می‌شود (هم‌زمان با شلیک واقعی) و گلوله از دهانهٔ داخل انیمیشن
        # خارج می‌شود؛ جهت گلوله از دهانهٔ واقعی به سمت هدف محاسبه می‌شود.
        var base_a := aim_angle
        player.play_shot(wid, 1 if mouse.x >= player.position.x else -1)
        if player.shot_active:
                m = player.shot_muzzle_world()
                # v0.3.5 §7 — مسیر گلوله هم از سقف زاویه پیروی می‌کند (نه فقط رندر لوله)
                base_a = _clamp_aim_angle(atan2(mouse.y - m.y, mouse.x - m.x))
        var dmg := weapon_dmg()
        var is_pellet := int(w.pellets) > 1
        for i in range(int(w.pellets)):
                var a: float = base_a + (randf() - 0.5) * 2.0 * float(w.spread)
                var sp: float = float(w.spd) * randf_range(0.92, 1.08)
                bullets.append({
                        "x": m.x, "y": m.y,
                        "vx": cos(a) * sp, "vy": sin(a) * sp,
                        "dmg": dmg, "r": 4.0, "life": float(w.ttl),
                        "knock": float(w.knock), "dead": false,
                        "pellet": is_pellet, "gold": bool(economy.buffs.goldAmmo), "src": "player",
                })
        stats.shots += 1
        fire_flash = 0.07
        muzzle_glow = 0.07
        recoil = 1.0
        if wid == "pistol":
                audio.shoot_pistol()
        elif wid == "shotgun":
                audio.shoot_shotgun()
        else:
                audio.shoot_mg()
        spawn_particles(m.x, m.y, 3, Color("#ffe9a8"), {"speed": 90, "life": 0.18, "size": 2, "grav": 0, "dir": base_a, "spread": PI / 3})
        # پوکهٔ پرتاب‌شده (خط ۹۳۴) — v0.3.7 §2: پوکه از «محل خودِ سلاح» پرت می‌شود
        # (کمی عقب‌تر از دهانه = پورت تخلیه پوکه)؛ قبلاً از gun_anchor یعنی ارتفاع
        # زانو بیرون می‌آمد و با دهانه هم‌دید نبود (گزارش کاربر)
        var gx := m - Vector2(cos(base_a), sin(base_a)) * 14.0
        var sa := base_a + randf_range(1.6, 2.2)
        particles.append({
                "x": gx.x, "y": gx.y,
                "vx": cos(sa) * randf_range(60, 130), "vy": sin(sa) * randf_range(60, 130) - 70,
                "age": 0.0, "life": randf_range(0.5, 0.8), "size": 2.6, "color": Color("#d9a441"), "grav": 900,
                "shell": true, "rot": randf_range(0, 6.28), "vr": randf_range(-9, 9),
        })

# ---------------- افکت‌های ویژه: تسلا/موشک ----------------
## قوس آذرخش تسلا — زیگزاگِ بنفشِ لرزان (خط ۱۷۲۳)
func add_tesla_arc(x0: float, y0: float, x1: float, y1: float) -> void:
        var pts: Array = [Vector2(x0, y0)]
        for i in range(1, 5):
                var t := float(i) / 5.0
                pts.append(Vector2(x0 + (x1 - x0) * t + randf_range(-9, 9), y0 + (y1 - y0) * t + randf_range(-9, 9)))
        pts.append(Vector2(x1, y1))
        zaps.append({"pts": pts, "age": 0.0, "life": 0.16, "tesla": true})
        spawn_particles(x1, y1, 4, Color("#c04dff"), {"speed": 90, "life": 0.3, "size": 2, "grav": 120})

## انفجار موشک: آسیبِ محدوده‌ای + موج انفجار + لرزش (خط ۱۰۱۶)
func missile_burst(b: Dictionary) -> void:
        var R := float(TFTD.TURRETS.missile.splash)
        shake = maxf(shake, 7.0)
        spawn_particles(b.x, b.y, 16, Color("#ffb26e"), {"speed": 240, "life": 0.5, "size": 3.2, "grav": 240})
        spawn_particles(b.x, b.y, 10, Color(1, 0.941, 0.784, 0.95), {"speed": 170, "life": 0.35, "size": 2.4, "grav": 120})
        spawn_particles(b.x, b.y, 8, Color(0.471, 0.431, 0.392, 0.6), {"speed": 110, "life": 0.7, "size": 3.4, "grav": -20})
        zaps.append({"pts": [Vector2(b.x, b.y)], "age": 0.0, "life": 0.28, "ring": true, "rr": R})
        for z in zombies:
                if z.dead:
                        continue
                var d := Vector2(z.position.x - b.x, (z.position.y - 20.0) - b.y).length()
                if d < R:
                        var f := 1.0 - d / R * 0.55
                        var dmg := maxi(2, roundi(float(b.dmg) * f))
                        hit_zombie(z, dmg, b.x, b.y, 1 if z.position.x >= b.x else -1, false, float(TFTD.TURRETS.missile.knock), "missile")

# ---------------- آسیب‌ها (خط ۱۱۲۶..۱۲۲۲) ----------------
func hit_zombie(z: Zombie, dmg: float, bx: float, by: float, dir: int, crit: bool, knock: float, src: String) -> void:
        if z.dead:
                return
        z.killed_by = src
        var total := dmg * 2.0 if crit else dmg
        z.hp -= total
        z.hit_flash = 0.15
        z.stagger = 0.15
        z.position.x += dir * knock * (1.7 if crit else 1.0)
        hit_counter += 1
        var s := (z.radius / 15.0) * z.depth
        var ty := z.position.y - (52.0) * s
        if crit:
                add_text(z.position.x, ty, Gfx.fa_num(int(round(total))), Color("#ffb347"), 16)
                spawn_particles(bx, by, 4, Color("#ffd873"), {"speed": 150, "life": 0.35, "size": 2.2, "grav": 300})
        elif z.type == "boss" or hit_counter % 4 == 0:
                add_text(z.position.x, ty, Gfx.fa_num(int(round(total))), Color(1, 1, 1, 0.85), 11)
        spawn_particles(bx, by, 2, Color("#8fd06a"), {"speed": 110, "life": 0.3, "size": 2, "grav": 400})
        spawn_particles(bx, by, 2, Color("#7a2f2f"), {"speed": 90, "life": 0.35, "size": 2, "grav": 500})
        # v0.3.4 §2 — واکنش زامبی به ضربهٔ برجک تک‌تیرانداز: لرش قوی‌تر + لرزش کوتاه کنترل‌شدهٔ دوربین در محل اصابت
        if src == "sniper":
                z.stagger = maxf(z.stagger, float(TFTD.TURRETS.sniper.get("stagger", 0.35)))
                if GameConfig.shake_on:
                        shake = maxf(shake, 3.2)
        elif src == "mine":
                z.stagger = maxf(z.stagger, 0.4)
        if randf() < 0.3:
                add_decal(z.position.x, false)
        hit_mark = 0.14
        hit_mark_crit = crit
        if crit:
                audio.crit()
        else:
                audio.hit()
        # v0.3.2 بخش ۶ — گلولهٔ آرش می‌تواند زامبیِ ضرب‌خورده را موقتاً معطوف خود کند
        # (فقط اگر در شعاع معقول باشد — خودِ اسلات سقف تعداد را کنترل می‌کند)
        if src == "player":
                z.shot_aggro = 2.5
        if z.hp <= 0:
                kill_zombie(z)

func kill_zombie(z: Zombie) -> void:
        if z.dead:
                return
        z.dead = true
        z.death_t = 0.0
        chase_release(z)                 # v0.3.2 بخش ۶ — اسلات تعقیب فوراً آزاد می‌شود
        stats.kills += 1
        audio.death()
        if z.killed_by != "" and z.killed_by != "player":
                stats.turKills += 1
        spawn_particles(z.position.x, z.position.y - 18, 9, Color("#5f8f3e"), {"speed": 150, "life": 0.4, "size": 2.6, "grav": 500})
        spawn_particles(z.position.x, z.position.y - 18, 5, Color("#7a2f2f"), {"speed": 110, "life": 0.35, "size": 2.2, "grav": 500})
        # v0.3.2 بخش ۸ — پف گردوغبار کوتاه هنگام افتادن (غیرگرافیکی، کارتونی)
        spawn_particles(z.position.x, z.position.y - 6, 10, Color(0.545, 0.475, 0.365, 0.75),
                {"speed": 75, "life": 0.38, "size": 2.8, "grav": -40, "spread": PI})
        add_decal(z.position.x, true)
        drop_coins(z)
        maybe_drop_powerup(z)
        _bump_combo()
        _update_hud()

func drop_coins(z: Zombie) -> void:
        var range_: Array = TFTD.ZTYPES[z.type].coins
        var n := randi_range(int(range_[0]), int(range_[1]))
        for i in range(n):
                coins_arr.append({
                        "x": z.position.x, "y": z.position.y - 18,
                        "vx": randf_range(-100, 100), "vy": randf_range(-280, -140),
                        "phase": "drop", "t": 0.0, "bounces": 0, "flySpeed": 420.0, "dead": false,
                })

func maybe_drop_powerup(z: Zombie) -> void:
        if z.type == "boss":
                spawn_powerup(_pick_power_type(), z.position.x - 24, z.position.y - 40)
                spawn_powerup(_pick_power_type(), z.position.x + 24, z.position.y - 40)
                kills_since_drop = 0
                return
        kills_since_drop += 1
        if kills_since_drop > 24 or randf() < 0.085:
                kills_since_drop = 0
                spawn_powerup(_pick_power_type(), z.position.x, z.position.y - 20)

func _pick_power_type() -> String:
        var r := randf()
        if r < 0.30:
                return "medkit"
        elif r < 0.57:
                return "rapid"
        elif r < 0.80:
                return "freeze"
        return "coin"

func spawn_powerup(type: String, x: float, y: float) -> void:
        powerups.append({
                "type": type, "x": x, "y": y,
                "vx": randf_range(-70, 70), "vy": randf_range(-260, -150),
                "phase": "drop", "t": 0.0, "fs": 260.0, "dead": false, "bob": randf_range(0, 6.28),
        })

func apply_powerup(p: Dictionary) -> void:
        var def: Dictionary = TFTD.PTYPES[p.type]
        match p.type:
                "medkit":
                        audio.power()
                        heal_tower(int(round(float(def.heal))))
                "rapid":
                        audio.power()
                        power_rapid = def.dur
                        add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 44, "شلیک سریع", Color("#ffd873"), 15)
                        spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 30, 14, Color("#ffd873"), {"speed": 160, "life": 0.5, "size": 2.4, "grav": 250, "up": true})
                "freeze":
                        audio.freeze()
                        power_freeze = def.dur
                        add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 44, "انجماد", Color("#8fd6ff"), 15)
                        spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 30, 18, Color("#bfe6ff"), {"speed": 180, "life": 0.7, "size": 2.4, "grav": 120})
                "coin":
                        audio.coin()
                        coins += def.bonus
                        economy.coins = coins
                        stats.earned += def.bonus
                        for c in coins_arr:
                                c.phase = "fly"
                        add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 44, "+" + Gfx.fa_num(def.bonus), Color("#f5c542"), 15)

## ترمیم برج (کیت/تعمیر — خط ۱۷۲۰)
func heal_tower(n: int) -> void:
        var heal := minf(float(n), tower_max - tower_hp)
        tower_hp = minf(tower_max, tower_hp + heal)
        add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 40, "+" + Gfx.fa_num(int(round(heal))), Color("#6fce62"), 16)
        spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 30, 14, Color("#6fce62"), {"speed": 150, "life": 0.55, "size": 2.5, "grav": 250, "up": true})

# ---------------- کوله‌پشتی: مصرف آیتم (خط ۱۱۵۰۹ مرجع) ----------------
func use_item(i: int) -> void:
        if not can_play() or i < 0 or i >= Economy.BACKPACK_SLOTS:
                return
        var s = economy.backpack[i]
        if s == null:
                return
        var id := str(s.id)
        audio.click()
        # v0.3.2 بخش ۷ — حین ازپاافتادگی، آیتم درمان = احیای آرش (به‌جای اثر عادی)
        if player_down and (id == "medkit" or id == "canned"):
                var hp_back: float = float(TFTD.BALANCE.player_revive_medkit) if id == "medkit" \
                                else float(TFTD.BALANCE.player_revive_canned)
                _revive_player(hp_back)
                economy.backpack[i] = null
                economy.backpack_changed.emit()
                economy.save_game()
                _update_hud()
                return
        match id:
                "battery":
                        if not bool(economy.torch.owned):
                                _announce("چراغ‌قوه نداری!", "اول چراغ‌قوه را از فروشگاه بخر (تب بقا)")
                                shop.deny_tile("battery")
                                return
                        audio.power()
                        economy.torch.battery = clampf(float(economy.torch.battery) + 50.0, 0.0, 100.0)
                        add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 46, "+۵۰٪ باتری", Color("#7be389"), 15)
                "canned":
                        audio.power()
                        regen += 45.0
                        add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 46, "شفای تدریجی", Color("#e8a13c"), 15)
                "medkit":
                        audio.power()
                        heal_tower(70)
                "airstrike":
                        if not _use_airstrike():
                                return            # هدفی نبود → مصرف نشود
                "freezeBomb":
                        audio.freeze()
                        power_freeze = maxf(power_freeze, 6.0)
                        _announce("انجماد کامل!", "همهٔ زامبی‌ها ۶ ثانیه خشک زدند — ببار!")
                        for z in zombies:
                                if not z.dead:
                                        spawn_particles(z.position.x, z.position.y - 24, 8, Color("#cfeaff"), {"speed": 120, "life": 0.6, "size": 2.4, "grav": 140})
                "adrenaline":
                        audio.power()
                        adren_t = 12.0
                        power_rapid = maxf(power_rapid, 12.0)
                        _announce("آدرنالین تزریق شد!", "۱۲ ثانیه: شلیک سریع + دمیج دوبرابر!")
                        spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 30, 20, Color("#ff6a8a"), {"speed": 190, "life": 0.7, "size": 2.6, "grav": 220, "up": true})
                        shake = minf(8.0, shake + 4.0)
                _:
                        if TFTD.RARE.has(id):
                                if bool(economy.buffs[id]):
                                        _announce("از قبل فعال است: " + str(TFTD.RARE[id].name), "برای بعد نگهش دار")
                                        return
                                economy.buffs[id] = true
                                if id == "helmet":
                                        tower_max += 40.0
                                        tower_hp += 40.0
                                if id == "goldAmmo":
                                        player.gold_ammo = true
                                _announce("فعال شد: " + str(TFTD.RARE[id].name), str(TFTD.RARE[id].desc))
                                spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 30, 18, Color(str(TFTD.RARE[id].color)), {"speed": 170, "life": 0.6, "size": 2.6, "grav": 200, "up": true})
                        else:
                                return
        economy.backpack[i] = null
        economy.backpack_changed.emit()
        economy.save_game()
        _update_hud()

## کد قرمز (v0.4.2 §5 نام تازهٔ «بی‌سیمِ حملهٔ هوایی»): بمبارانِ همهٔ زامبی‌های زنده (خط ۱۱۶۰۴)
func _use_airstrike() -> bool:
        var targets: Array = []
        for z in zombies:
                if not z.dead:
                        targets.append(z)
        if targets.is_empty():
                _announce("هدفی نیست!", "برای موج بعد نگهش دار")
                return false
        shake = 14.0
        flash = 0.6
        audio.missile_boom()
        audio.cs_whoosh()
        _announce("کد قرمز!", "بمباران آنی همهٔ زامبی‌های صفحه در یک لحظه!")
        for z in targets:
                spawn_particles(z.position.x, z.position.y - 10, 14, Color("#ffb26e"), {"speed": 230, "life": 0.5, "size": 3, "grav": 320})
                spawn_particles(z.position.x, z.position.y - 10, 6, Color(1, 0.941, 0.784, 0.95), {"speed": 170, "life": 0.35, "size": 2.4, "grav": 160})
                zaps.append({"pts": [Vector2(z.position.x, z.position.y - 10)], "age": 0.0, "life": 0.28, "ring": true, "rr": 60.0})
                hit_zombie(z, 900.0 if z.type == "boss" else 160.0, z.position.x, z.position.y - 10,
                        1 if z.position.x >= TFTD.TOWER_X else -1, false, 3.0, "airstrike")
        for i in range(5):
                spawn_particles(120 + i * 170, 60, 3, Color(0.863, 0.902, 0.941, 0.7), {"speed": 300, "life": 0.4, "size": 2.2, "grav": 0})
        return true

func damage_tower(amount: float, src_x: float) -> void:
        if mode != "playing":
                return
        tower_hp = maxf(0.0, tower_hp - economy.tower_bite_damage(amount))
        flash = 1.0
        shake = minf(10.0, shake + 3)
        audio.tower_hit()
        var side := -1 if src_x < TFTD.TOWER_X else 1
        add_text(TFTD.TOWER_X + side * (TFTD.TOWER_BASE_HALF + 6), TFTD.GROUND_Y - 60, Gfx.fa_num(int(round(amount))), Color("#ff6b5e"), 16)
        spawn_particles(TFTD.TOWER_X + side * TFTD.TOWER_BASE_HALF, TFTD.GROUND_Y - randf_range(10, 55), 7, Color("#8a6f52"), {"speed": 130, "life": 0.45, "size": 2.6, "grav": 500})
        spawn_particles(TFTD.TOWER_X + side * TFTD.TOWER_BASE_HALF, TFTD.GROUND_Y - randf_range(8, 40), 3, Color("#c9b38a"), {"speed": 100, "life": 0.35, "size": 2, "grav": 500})
        _update_hud()
        if tower_hp <= 0:
                _game_over()

## v0.3.2 بخش ۷ — آسیب زامبی به خودِ آرش:
## · سلامتی آرش کاملاً مستقل از ساختمان است — صفر شدنش هرگز برج را تخریب نمی‌کند
## · صفر شدن سلامتی = حالت ازپاافتادگی (۶ ثانیه فرصت احیا با آیتم درمان)
## · حین ازپاافتادگی گاز ثبت نمی‌شود؛ ارشان/برجک‌ها/تله به دفاع ادامه می‌دهند
func damage_player(amount: float, src_x: float) -> void:
        # v0.3.5 §1 — پناهگاه حذف شد: آرش هرجا باشد از زامبی آسیب می‌بیند
        if mode != "playing" or player_iframe > 0.0 or player.on_roof or player_down:
                return
        player_hp = maxf(0.0, player_hp - economy.bite_damage(amount))
        player_iframe = float(TFTD.BALANCE.player_iframe)
        player_regen_t = 0.0
        player.hit_flash = 0.28
        shake = minf(6.0, shake + 1.6)
        audio.tower_hit()
        var side := -1 if src_x < player.position.x else 1
        add_text(player.position.x + side * 10.0, TFTD.GROUND_Y - 74, "-" + Gfx.fa_num(int(round(amount))), Color("#ff5a4e"), 15)
        spawn_particles(player.position.x, TFTD.GROUND_Y - 34, 8, Color("#c0302a"), {"speed": 110, "life": 0.4, "size": 2.4, "grav": 420})
        if player_hp <= 0.0:
                _player_downed()

## v0.3.2 بخش ۷ — ازپاافتادگی آرش: نه تخریب برج، نه پایان فوری — ۶ ثانیه فرصت
func _player_downed() -> void:
        if player_down:
                return
        player_down = true
        player_down_t = 0.0
        player.downed = true
        player.hit_flash = 0.0
        fire_hold = false
        mouse_down = false
        fire_latch = false
        _release_chase_all()             # تعقیب‌کننده‌ها برمی‌گردند سراغ ساختمان
        audio.death()
        shake = minf(9.0, shake + 4.0)
        spawn_particles(player.position.x, TFTD.GROUND_Y - 20, 14, Color("#b03230"), {"speed": 140, "life": 0.5, "size": 2.6, "grav": 380})
        _announce("آرش از پا افتاد!", "با آیتم درمان از کوله احیا کن — ارشان و برجک‌ها همچنان دفاع می‌کنند")
        hud.show_player_down(true, float(TFTD.BALANCE.player_down_time))

## v0.3.2 بخش ۷ — احیا با آیتم درمان (کنسرو/کیت) — محدود به آیتمِ واقعی؛ بی‌نهایت نیست
func _revive_player(hp_back: float) -> void:
        player_down = false
        player_down_t = 0.0
        player.downed = false
        player_hp = clampf(hp_back, 1.0, player_max)
        player_iframe = float(TFTD.BALANCE.player_revive_iframe)
        player_regen_t = 0.0
        audio.power()
        _announce("آرش به هوش آمد!", "سلامتی برگشت + محافظت کوتاه — مواظب باش")
        hud.show_player_down(false, 0.0)

## v0.3.2 بخش ۷ — شکستِ «از دست رفتن آرش»: صفحهٔ باخت مخصوص — بدون کات‌سین تخریب برج
## تخریب ساختمان فقط و فقط با صفر شدن سلامتی خودِ ساختمان رخ می‌دهد (damage_tower)
func _game_over_arash() -> void:
        if mode == "gameover" or mode == "defeatcine":
                return
        mode = "gameover"
        mouse_down = false
        fire_hold = false
        combo = 0
        player_down = false
        audio.music_stop()
        if shop.panel_open() or shop.is_panel_visible():
                shop._on_close()
        shop.hide_overlays_close()
        shop.hide_bubble()
        bp_ui.close_panel()
        radio.close_panel()
        peddler.reset()
        subs.hide_now()
        hud.hide_announce()
        hud.show_player_down(false, 0.0)
        events.reset_all()
        _ped_pending = {}
        _ped_grace = 0.0
        audio.gameover()
        hud.show_gameover_arash(stats.kills, stats.maxCombo, wave)
        _update_hud()

## باخت — به‌جای صفحهٔ فوری: کات‌سین سقوط برج (بخش ۱۱ مرجع ۱۲٫۰/۱۵٫۰)
func _game_over() -> void:
        if mode == "gameover" or mode == "defeatcine":
                return
        mode = "defeatcine"
        mouse_down = false
        combo = 0
        day_target = 0.0
        shake = 14.0
        flash = 1.0
        spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y + 40, 36, Color("#8a6f52"), {"speed": 260, "life": 0.9, "size": 3.5, "grav": 600})
        spawn_particles(TFTD.TOWER_X, TFTD.TOWER_TOP_Y + 40, 16, Color("#e04b3a"), {"speed": 200, "life": 0.7, "size": 3, "grav": 600})
        # بستن همهٔ رابط‌ها مثل مرجع (setBuildPanel سینمایی + پنهان‌سازی)
        if shop.panel_open() or shop.is_panel_visible():
                shop._on_close()
        shop.hide_overlays_close()
        shop.hide_bubble()
        bp_ui.close_panel()
        radio.close_panel()
        peddler.reset()
        subs.hide_now()
        hud.hide_announce()
        events.reset_all()               # v0.2.4 — همهٔ قفل‌ها آزاد؛ سینمایی مالک می‌شود
        _ped_pending = {}
        _ped_grace = 0.0
        events.acquire("cine", EventManager.St.CUTSCENE_ACTIVE)
        audio.defeat_sting()
        audio.music_stop()          # سکوت سینمایی (۱۲٫۰ مرجع)
        cine = DefeatCine.new()
        cine.name = "DefeatCine"
        shake_root.add_child(cine)
        cine.setup(self)

## پایان کات‌سین → صفحهٔ باخت (finishDefeatCine مرجع)
func _finish_defeat_cine() -> void:
        mode = "gameover"
        shake = 0.0
        flash = 0.0
        player.rotation = 0.0
        tower_view.reset_cine()
        events.release("cine")            # v0.2.4
        audio.gameover()
        hud.show_gameover(stats.kills, stats.maxCombo, wave)
        _update_hud()

func _bump_combo() -> void:
        combo += 1
        combo_t = TFTD.COMBO_WINDOW
        combo_pop = 0.25
        stats.maxCombo = maxi(stats.maxCombo, combo)
        audio.combo(combo)
        if TFTD.COMBO_MILESTONES.has(combo):
                var m: Dictionary = TFTD.COMBO_MILESTONES[combo]
                coins += m.bonus
                economy.coins = coins
                stats.earned += m.bonus
                add_text(TFTD.TOWER_X, TFTD.TOWER_TOP_Y - 46, "+" + Gfx.fa_num(m.bonus), Color("#ffd873"), 15)
                _announce(m.msg, "جایزهٔ کمبو: +" + Gfx.fa_num(m.bonus) + " سکه")

# ---------------- اعلان ----------------
func _announce(big: String, sub: String) -> void:
        hud.announce(big, sub)
        announce_t = 1.6

# ---------------- ذرات/متن/لکه ----------------
func spawn_particles(x: float, y: float, n: int, color: Color, o: Dictionary = {}) -> void:
        if particles.size() >= TFTD.PARTS_MAX:
                return
        var speed: float = o.get("speed", 120.0)
        var life: float = o.get("life", 0.4)
        var size: float = o.get("size", 2.5)
        var grav: float = o.get("grav", 400.0)
        n = mini(n, TFTD.PARTS_MAX - particles.size())
        for i in range(n):
                var a: float
                if o.has("dir"):
                        a = o.dir + randf_range(-(o.get("spread", 1.0)) / 2.0, (o.get("spread", 1.0)) / 2.0)
                elif o.get("up", false):
                        a = randf_range(-PI, -0.2)
                else:
                        a = randf_range(0, TAU)
                var sp := speed * randf_range(0.5, 1.15)
                particles.append({
                        "x": x, "y": y,
                        "vx": o.get("vxf", cos(a) * sp), "vy": o.get("vyf", sin(a) * sp),
                        "age": 0.0, "life": life * randf_range(0.7, 1.2), "size": size * randf_range(0.7, 1.3),
                        "color": color, "grav": grav,
                })

func add_text(x: float, y: float, str_: String, color: Color, size: float) -> void:
        texts.append({"x": x, "y": y, "str": str_, "color": color, "size": size, "age": 0.0, "life": 0.8})

func add_decal(x: float, big: bool) -> void:
        decals.append({
                "x": x + randf_range(-6, 6), "y": TFTD.GROUND_Y + randf_range(3, 10),
                "r": randf_range(7, 12) if big else randf_range(3.5, 7), "a": 1.0,
        })
        if decals.size() > 45:
                decals.pop_front()

func _clear_zombies() -> void:
        for z in zombies:
                if is_instance_valid(z):
                        z.queue_free()
        zombies = []

## پاکسازی ذراتِ گرم‌سازی — فقط ذراتِ زامبی‌های موقتِ منو (v0.2.6)
func _clear_warm_particles() -> void:
        particles = []

func _update_hud() -> void:
        coins = economy.coins
        var ratio := tower_hp / tower_max
        var txt := wave_label_text()
        # v0.3.1 بخش ۱۱ — «تعداد زامبی‌های باقی‌مانده قابل مشاهده باشد»:
        # حین موج، شمارندهٔ زندهٔ دشمن‌های باقی‌مانده (زنده + در صف تولید) روی چیپ مرحله
        if mode == "playing":
                var left := 0
                for z in zombies:
                        if not z.dead:
                                left += 1
                left += spawn_queue.size()
                txt += " • " + Gfx.fa_num(left) + " زامبی"
        hud.update_hud(ratio, int(ceil(tower_hp)), int(tower_max), coins, txt)

# ---------------- حلقهٔ اصلی ----------------
func _process(delta: float) -> void:
        anim_time += delta
        scenery.anim_time = anim_time
        tower_view.anim_time = anim_time
        player.anim_time = anim_time
        arshan.anim_time = anim_time
        arshan.dayness = dayness
        fx_layer.queue_redraw()

        # v0.3.2 بخش ۹ — پنل‌های واقعاً مودال گیم‌پلی پشت خود را متوقف می‌کنند:
        # زامبی، شلیک، حرکت، شمارش موج و دیالوگ‌ها بدون اطلاع بازیکن ادامه پیدا نمی‌کنند
        if paused or modal_ui_open():
                return

        var dt := delta
        if slowmo > 0:
                dt = delta * 0.3
                slowmo = maxf(0.0, slowmo - delta)

        # ---------- صدا: نگاشت حالت → قطعه (MUSIC.update مرجع) ----------
        if mode == "menu" and audio.music_current() != "menu":
                audio.music_set("menu")
        elif (mode == "day" or mode == "intermission") and audio.music_current() != "day" and not intro_active:
                audio.music_set("day")
        elif mode == "playing" and audio.music_current() != "night":
                audio.music_set("night")
        elif mode == "victory" and audio.music_current() != "victory":
                audio.music_set("victory")

        # ---------- نمای منو: صحنهٔ گیم‌پلی پنهان، پس‌زمینهٔ ویدیویی متحرک ----------
        # حین گرم‌سازی صحنه ترسیم می‌شود ولی شفاف است — منو روی آن است و چیزی دیده نمی‌شود
        var menu_vis := mode == "menu" or _warmup_left > 0
        if shake_root.visible == menu_vis:
                shake_root.visible = not menu_vis
                menu_bg.visible = menu_vis
                menu_bg.set_active(menu_vis)     # بند ۳ v0.2.5 — پخش فقط در منو (صرفه‌جویی منابع)
        if _warmup_left > 0:
                _warmup_left -= 1
                if _warmup_left == 0:
                        # پایان گرم‌سازی — پاکسازی زامبی‌های موقت و بازگشت به نمای منو
                        shake_root.modulate = Color(1, 1, 1, 1.0)
                        for zw2 in _warmup_zombies:
                                if is_instance_valid(zw2):
                                        zw2.queue_free()
                        _warmup_zombies = []
                        zombies = []
                        _clear_warm_particles()

        # ---------- ارشان: رصد و بارک‌ها (بخش ۸) ----------
        arshan.tick(dt, dayness < 0.45, mode == "playing" and not paused, mode == "day")

        # ---------- v0.2.4 بخش ۲ — ورود به‌تعویق‌افتادهٔ فروشنده ----------
        # قانون ۵..۷ کاربر: فقط در روزِ عادی و از حالت آزاد؛ پس از پایان رادیو/دیالوگ/
        # فروشگاه/کوله با یک فاصلهٔ کوتاه (مهلت آرام) وارد می‌شود — نه همان لحظه.
        if not _ped_pending.is_empty():
                if mode != "day" or going_night:
                        # روز تمام شد — ملاقات این روز کنسل می‌شود (وضعیت: تکمیل‌شده/لغو)
                        _ped_pending = {}
                        _ped_grace = 0.0
                elif not paused and events.is_idle() and can_play():
                        _ped_grace += dt
                        if _ped_grace >= 1.2:
                                _ped_enter(int(_ped_pending.get("look", 0)), int(_ped_pending.get("dir", 1)))
        # آزادکردن قفل فروشنده پس از رفتن کامل از صحنه
        if events.is_owner("peddler") and not peddler.active:
                events.release("peddler")

        # ضربان قلب بحرانی (مرجع state.heartT)
        var hp_ratio := tower_hp / maxf(1.0, tower_max)
        if mode == "playing" and hp_ratio < 0.3:
                heartbeat_cd -= dt
                if heartbeat_cd <= 0.0:
                        heartbeat_cd = 0.95
                        audio.heartbeat()

        # گذار روز/شب
        if absf(dayness - day_target) > 0.0008:
                dayness += (day_target - dayness) * minf(1.0, dt * 1.15)
        if mode == "day" and going_night and dayness <= 0.08:
                going_night = false
                dayness = 0.0
                # v0.3.9 §5 — سقف سخت شب: هرگز موج ۷ِ خالی شروع نمی‌شود (WAVES_IN_CH1=۶)
                start_wave(mini(wave + 1, WAVES_IN_CH1))

        fire_timer = maxf(0.0, fire_timer - dt)
        shake = maxf(0.0, shake - dt * 22)
        flash = maxf(0.0, flash - dt * 2.2)
        fire_flash = maxf(0.0, fire_flash - dt)
        recoil = maxf(0.0, recoil - dt * 6)
        hit_mark = maxf(0.0, hit_mark - dt)
        muzzle_glow = maxf(0.0, muzzle_glow - dt)
        combo_pop = maxf(0.0, combo_pop - dt)
        power_rapid = maxf(0.0, power_rapid - dt)
        power_freeze = maxf(0.0, power_freeze - dt)
        adren_t = maxf(0.0, adren_t - dt)
        player.rapid_left = power_rapid
        player.weapon_id = economy.current_weapon
        player.gold_ammo = bool(economy.buffs.goldAmmo)
        if announce_t > 0:
                announce_t -= dt
                if announce_t <= 0:
                        hud.hide_announce()
        if combo > 0:
                combo_t -= dt
                if combo_t <= 0:
                        combo = 0
        # شفای تدریجی کنسرو (۳٫۷۵ جون در ثانیه)
        if regen > 0.0 and can_play():
                var heal := minf(regen, 3.75 * dt)
                regen -= heal
                tower_hp = minf(tower_max, tower_hp + heal)

        # ---- v0.3.2 بخش ۷ — شمارش معکوس احیای آرش (مستقل از ساختمان) ----
        if player_down and can_play():
                player_down_t += dt
                var left_t: float = maxf(0.0, float(TFTD.BALANCE.player_down_time) - player_down_t)
                hud.update_player_down(left_t)
                if player_down_t >= float(TFTD.BALANCE.player_down_time):
                        _game_over_arash()

        # ---- v0.3.1 بخش ۴ — سلامتی آرش: i-frame + شفای ملایم + همگام‌سازی رندر ----
        player_iframe = maxf(0.0, player_iframe - dt)
        if mode == "playing" and can_play() and not player_down:
                player_regen_t += dt
                if player_regen_t >= float(TFTD.BALANCE.player_regen_delay) and player_hp < player_max:
                        player_hp = minf(player_max, player_hp + float(TFTD.BALANCE.player_regen_rate) * dt)
        player.player_hp = player_hp
        player.player_max = player_max
        player.iframe = player_iframe
        # v0.3.5 §2 — نوار سلامتی بالای صفحه حذف شد؛ تنها نمایش سلامتی آرش
        # نوار کوچک بالای سر شخصیت است (با خود او و دوربین جابه‌جا می‌شود)

        # v0.2.9 — وضعیت زندهٔ نصب: دنبال‌کردن ماوس روی دسکتاپ + اعتبارسنجی هر فریم
        if not placing.is_empty() and can_play():
                if not hud.touch_mode:
                        placing.pos = mouse
                _update_placement_state()

        # ---- v0.3.4 §5 — تله‌های نصب‌شده (مین/تیغ) ----
        for i in range(traps.size() - 1, -1, -1):
                var tr3: PlacedTrap = traps[i]
                if not is_instance_valid(tr3):
                        traps.remove_at(i)
                        continue
                tr3.tick(dt, zombies)
                if tr3._dead:
                        traps.remove_at(i)

        # ---------- v0.3.0 — حرکت آرش (بازسازی کنترل) ----------
        # v0.3.1 بخش ۳ — نرمی حرکت: شتاب کوتاه در شروع/تغییر جهت و توقف طبیعی هنگام
        # رهاکردن جوی‌استیک (بدون پرش سرعت)، بدون تغییر در پاسخ‌گویی (~۷۰ms)
        var mv := 0.0
        var mv_raw := 0.0
        if can_play():
                var kd := 0
                if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
                        kd -= 1
                if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
                        kd += 1
                mv_raw = joystick_vec if absf(joystick_vec) > 0.02 else float(kd)
                mv_raw = clampf(mv_raw, -1.0, 1.0)
                # v0.3.2 بخش ۷ — حین ازپاافتادگی ورودی حرکت قفل است (شمارش احیا جریان دارد)
                if player.control_lock or not climb.is_empty() or player.downed:
                        mv_raw = 0.0
        _move_vel = move_toward(_move_vel, mv_raw,
                        (13.0 if absf(mv_raw) > 0.05 else 19.0) * dt)
        mv = _move_vel
        move_amt = mv
        if can_play():
                if player.on_roof:
                        # گشت روی بام + دیوار نرم ناحیهٔ ارشان (هیچ‌کدام روی دیگری قرار نمی‌گیرند)
                        var nrx := clampf(player.position.x + mv * TFTD.ARASH_SPEED * dt,
                                TFTD.TOWER_X - TFTD.ARASH_ROAM, TFTD.TOWER_X + TFTD.ARASH_ROAM)
                        var az := arshan.position.x
                        if absf(nrx - az) < TFTD.ROOF_GAP:
                                if absf(player.position.x - az) >= TFTD.ROOF_GAP:
                                        nrx = az - TFTD.ROOF_GAP if player.position.x < az else az + TFTD.ROOF_GAP
                                else:
                                        nrx = player.position.x
                        player.position.x = nrx
                        player.position.y = TFTD.TOWER_TOP_Y
                else:
                        # سطح زمین: تمام طول دنیا — سرعت ∝ جوی‌استیک (طبیعی و کنترل‌شده)
                        player.position.x = clampf(
                                player.position.x + mv * TFTD.ARASH_SPEED * dt,
                                TFTD.ARASH_X_MIN, TFTD.ARASH_X_MAX)
                        player.position.y = TFTD.GROUND_Y
                player.tick(dt, mv)
        else:
                player.tick(dt, 0.0)

        # v0.3.0 — پله‌ها: به‌روزرسانی پیش‌نمایش + اجرای حرکت بین زمین و بام
        _stair_tick(dt)
        # دوربین: دنبال کردن نرم آرش (در کات‌سین باخت: برج) — بدون تغییر Zoom
        if cam != null:
                if cine != null:
                        cam.position = Vector2(TFTD.TOWER_X, TFTD.H / 2.0)
                else:
                        cam.position = Vector2(player.position.x, TFTD.H / 2.0)
        _overlay_follow_cam()

        update_aim()
        # v0.3.0 — شلیک: لمس/کلیک صحنه + نگه‌داشتن دکمهٔ شلیک (حین حرکت هم — دو ورودی مستقل)
        # v0.3.2 بخش ۴ — تفکیک سلاح خودکار/نیمه‌خودکار:
        #  · خودکار (مسلسل): نگه‌داشتن = شلیک پیوسته با همان Fire Rate
        #  · نیمه‌خودکار (کلت/شاتگان): هر فشار = فقط یک شلیک معتبر — نگه‌داشتن بی‌اثر
        #  · حین ازپاافتادگی آرش: هیچ شلیکی انجام نمی‌شود
        var want_fire := (mouse_down or fire_hold) and can_play() \
                        and placing.is_empty() and climb.is_empty() and not player.downed
        if want_fire:
                var wfire: Dictionary = TFTD.WEAPONS[economy.current_weapon]
                var is_auto := bool(wfire.get("auto", false))
                # v0.4.1 §2 — نشانه‌گیریِ زنده در هر فریمِ نگه‌داشتن (بیرونِ قفلِ شلیک):
                # برای سلاح نیمه‌خودکار، پس از ضربهٔ اول قفل بسته می‌شد و درگِ ادامهٔ
                # انگشت دیگر جهتِ نشانه را عوض نمی‌کرد؛ حالا نشانه هر فریم دنبال
                # بردارِ درگ می‌رود (فقط شلیک هنوز به قفل/آهنگ تیر respect می‌کند)
                if fire_hold and not mouse_down:
                        _auto_aim()
                if is_auto or not fire_latch:
                        try_shoot()
                        fire_latch = true
        else:
                fire_latch = false

        # شمارش معکوس موج اول — تا پایان دیالوگ افتتاحیه نگه داشته می‌شود
        if mode == "intermission":
                # v0.4.4 §2 — صحنهٔ ۰۱ (شروع شب ۱) تا خالی شدن صف کامل، موج را نگه می‌دارد
                if not intro_active and (story == null or not story.busy()):
                        intermission -= dt
                        if intermission <= 0:
                                # v0.3.9 §5 — سقف سخت شب (هم‌سو با گذار شب)
                                start_wave(mini(wave + 1, WAVES_IN_CH1))

        if mode == "playing":
                if spawn_queue.size() > 0:
                        spawn_timer -= dt
                        if spawn_timer <= 0:
                                spawn_zombie(spawn_queue.pop_front())
                                var burst := 0.18 if randf() < 0.12 else 1.0
                                spawn_timer = spawn_interval * randf_range(0.7, 1.3) * burst
                elif zombies.all(func(z: Zombie) -> bool: return z.dead):
                        wave_complete()
                # مکث گله — فقط شب ۲، وقتی نیمی از گروه راه افتاده (بخش ۵ v0.2.3)
                if wave == 2 and not _horde_listen_done and spawn_queue.is_empty() and zombies.size() >= 5:
                        _horde_listen_done = true
                        _horde_listen()
                var ratio := tower_hp / tower_max
                if ratio < 0.4 and randf() < dt * (15.0 if ratio < 0.2 else 7.0):
                        var K := TFTD.TOWER_K      # v0.2.9 — نقاط دود/شرار روی برج پهن‌تر
                        var spots := [
                                [TFTD.TOWER_X - 36.0 * K, TFTD.GROUND_Y - 108.0 * K],
                                [TFTD.TOWER_X + 36.0 * K, TFTD.GROUND_Y - 108.0 * K],
                                [TFTD.TOWER_X - 28.0 * K, TFTD.GROUND_Y - 176.0 * K],
                                [TFTD.TOWER_X + 28.0 * K, TFTD.GROUND_Y - 176.0 * K],
                        ]
                        var sp: Array = spots[randi_range(0, 3)]
                        if randf() < 0.7:
                                spawn_particles(sp[0], sp[1], 1, Color("#ff9a3d") if randf() < 0.5 else Color("#ffd24d"),
                                        {"dir": -PI / 2, "spread": 0.7, "speed": 26, "life": 0.7, "size": 2.6, "grav": -40})
                        else:
                                spawn_particles(sp[0], sp[1], 1, Color("#454a52"),
                                        {"dir": -PI / 2, "spread": 0.5, "speed": 14, "life": 1.5, "size": 3.4, "grav": -30})

        if can_play():
                _update_zombies(dt)
                _update_bullets(dt)
                for t in turrets:
                        t.tick(dt, zombies)
                trap.tick(dt, zombies)
                peddler.tick(dt)
                _update_coins(dt)
                _update_powerups(dt)
                _update_zaps(dt)
                for dd in decals:
                        dd.a -= dt / float(TFTD.BALANCE.decal_life)   # v0.3.2 بخش ۸ — لکه‌ها زود پاک می‌شوند
                decals = decals.filter(func(dd2) -> bool: return dd2.a > 0)
        # v0.3.8 §4 — فروشندهٔ در حال خروج حتی بیرون از can_play (مودهای گذاری مثل منو)
        # هم به راه‌رفتن ادامه می‌دهد تا در طول موج‌های شب کنار برج جا نماند؛
        # در مکث طبق بند ۵ v0.3.7 منجمد می‌ماند (پردازش از همان ابتدا متوقف است).
        elif peddler.active and peddler.phase == "leave" and not paused:
                peddler.tick(dt)
        _update_particles(dt)
        _update_texts(dt)

        # ذخیرهٔ دوره‌ای در روز/وقفه — هر ۱۰ ثانیه (خط ۶۸۹۲ مرجع)
        if mode == "day" or mode == "intermission":
                _autosave_t += delta
                if _autosave_t >= 10.0:
                        _autosave_t = 0.0
                        economy.save_game()
        else:
                _autosave_t = 0.0

        # همگام‌سازی وضعیت رندر
        scenery.dayness = dayness
        ground_strip.dayness = dayness               # v0.3.0 — خیابان جهان هم‌گذر روز/شب
        # v0.2.8 بند ۴ — پس‌زمینهٔ ویدیویی: کراس‌فید با dayness؛ فقط داخل بازی فعال؛
        # منو/بین‌بازی، استریم‌ها pause می‌شوند (صرفه منابع)
        backdrop.set_dayness(dayness, mode != "menu")
        # v0.4.4 — محافظ FPS فقط نوار خیابان را باز/بسته می‌کند (fallback وکتوری حذف شد؛
        # Scenery فقط رعدوبرق است و همیشه مجاز به رسم)
        if not backdrop.video_should_show():
                if ground_strip.visible:
                        ground_strip.visible = false
        else:
                if not ground_strip.visible:
                        ground_strip.visible = true
        tower_view.dayness = dayness
        tower_view.hp = tower_hp
        tower_view.max_hp = tower_max
        tower_view.stair_hint = stair_zone() != ""   # v0.3.0 — نشانگر پله‌ها
        player.dayness = dayness
        player.aim_angle = aim_angle
        player.recoil = recoil
        player.fire_flash = fire_flash
        for z in zombies:
                z.dayness = dayness
                z.freeze_active = power_freeze > 0
                z.queue_redraw()
        for t2 in turrets:
                t2.queue_redraw()
        player.queue_redraw()
        # لرزش دوربین
        if shake > 0.2:
                shake_root.position = Vector2(randf_range(-0.5, 0.5) * shake, randf_range(-0.5, 0.5) * shake)
        else:
                shake_root.position = Vector2.ZERO

func _update_zaps(dt: float) -> void:
        for z in zaps:
                z.age += dt
        zaps = zaps.filter(func(z2) -> bool: return z2.age < z2.life)

func _update_zombies(dt: float) -> void:
        var rank := {"-1": 0, "1": 0}
        var attackers: Array = []
        for z in zombies:
                if not z.dead and z.attacking:
                        attackers.append(z)
        attackers.sort_custom(func(a: Zombie, b: Zombie) -> bool:
                return absf(TFTD.TOWER_X - a.position.x) < absf(TFTD.TOWER_X - b.position.x))
        for z in attackers:
                z.attack_side = -1 if z.position.x < TFTD.TOWER_X else 1
                z.lane = mini(rank[str(z.attack_side)], 4)
                rank[str(z.attack_side)] += 1
        for z in zombies:
                z.tick(dt, TFTD.TOWER_X, TFTD.TOWER_BASE_HALF, rank[str(-1 if z.position.x < TFTD.TOWER_X else 1)])
        # ---- v0.3.1 بخش ۱۷.۳ — برخورد فیزیکی زامبی × آرش (تفکیک‌شده از سیستم آسیب):
        # زامبی از وسط بدن آرش عبور نمی‌کند؛ از هر دو سمت؛ فقط خروجی نرم بدون لرزش
        if mode == "playing" and not player.on_roof:
                const PBODY := 15.0     # نیم‌پهنای بدن آرش (هم‌مقیاس اسپرایت)
                for z in zombies:
                        if z.dead:
                                continue
                        var gap: float = float(z.radius) + PBODY
                        var ddx: float = float(z.position.x) - player.position.x
                        if absf(ddx) < gap and absf(float(z.position.y) - player.position.y) < 26.0:
                                if ddx == 0.0:
                                        ddx = 1.0 if randf() < 0.5 else -1.0
                                var push: float = (gap - absf(ddx)) * minf(1.0, dt * 14.0)
                                # هر دو طرف یک‌سان هدایت می‌شوند — آرش اولویت مسیر دارد
                                z.position.x += signf(ddx) * push
        # v0.3.6 §5 — جسد: پس از محوِ کوتاه، نمونهٔ نود واقعاً queue_free می‌شود؛
        # قبلاً فقط از آرایه حذف می‌شد و نودِ نامرئی برای همیشه در درخت می‌ماند
        # (نشتی حافظه + مانع دیده‌شدن لاشه‌های قدیمی روی زمین)
        var corpse_limit := float(TFTD.BALANCE.corpse_fade)
        for z2 in zombies:
                if z2.dead and z2.death_t >= corpse_limit and is_instance_valid(z2):
                        z2.queue_free()
        zombies = zombies.filter(func(z: Zombie) -> bool: return not z.dead or z.death_t < corpse_limit)

func _update_bullets(dt: float) -> void:
        for b in bullets:
                if b.dead:
                        continue
                b.x += b.vx * dt
                b.y += b.vy * dt
                b.life -= dt
                # رد برفی/دودی/شعله‌ای (خط ۹۵۴..۹۷۹)
                if b.get("frost", false) and randf() < dt * 34.0:
                        particles.append({"x": b.x, "y": b.y, "vx": randf_range(-12, 12), "vy": randf_range(-12, 12),
                                "age": 0.0, "life": 0.3, "size": 1.3, "color": Color(0.804, 0.941, 1.0, 0.9), "grav": 30})
                if b.get("missile", false) and randf() < dt * 55.0:
                        particles.append({"x": b.x, "y": b.y, "vx": randf_range(-9, 9), "vy": randf_range(-9, 9),
                                "age": 0.0, "life": randf_range(0.25, 0.5), "size": randf_range(2, 3.4),
                                "color": Color(0.745, 0.667, 0.588, 0.5), "grav": -14})
                if b.get("flame", false) and randf() < dt * 30.0:
                        particles.append({"x": b.x, "y": b.y, "vx": randf_range(-8, 8), "vy": randf_range(-12, 2),
                                "age": 0.0, "life": randf_range(0.12, 0.26), "size": randf_range(2.2, 3.8),
                                "color": Color(1, 0.588, 0.235, 0.85) if randf() < 0.6 else Color(1, 0.863, 0.471, 0.8),
                                "grav": -40, "glow": true})
                if b.y > TFTD.GROUND_Y + 4:
                        b.dead = true
                        if b.get("missile", false):
                                missile_burst(b)
                                continue
                        if b.get("flame", false):
                                spawn_particles(b.x, TFTD.GROUND_Y, 3, Color(1, 0.549, 0.235, 0.8), {"speed": 40, "life": 0.25, "size": 2.6, "grav": -30})
                                continue
                        spawn_particles(b.x, TFTD.GROUND_Y, 4, Color("#6a5a43"), {"speed": 70, "life": 0.3, "size": 2, "grav": 300, "up": true})
                        continue
                if b.x < -40 or b.x > TFTD.WORLD_W + 40 or b.y < -40 or b.life <= 0:
                        b.dead = true
                        if b.get("missile", false):
                                missile_burst(b)
                        continue
                var dir := 1 if b.vx >= 0 else -1
                var src: String = b.get("tur", b.get("src", "player"))
                for z: Zombie in zombies:
                        if z.dead:
                                continue
                        var s := (z.radius / 15.0) * z.depth
                        var hx: float = z.position.x + z.dir * 3.0 * s
                        var hy: float = z.position.y - 36.0 * s
                        var hr: float = 7.0 * s + b.r
                        if Vector2(b.x - hx, b.y - hy).length_squared() < hr * hr:
                                b.dead = true
                                if b.get("missile", false):
                                        missile_burst(b)
                                        break
                                hit_zombie(z, b.dmg, b.x, b.y, dir, bool(b.get("crit", false)), b.knock, src)
                                if b.get("frost", false):
                                        z.chill = maxf(z.chill, float(TFTD.TURRETS.frost.chill))
                                if b.get("flame", false):
                                        z.burn = maxf(z.burn, float(TFTD.TURRETS.flame.burn))
                                break
                        var dx: float = z.position.x - b.x
                        var dy: float = (z.position.y - 20.0 * s) - b.y
                        var rr2: float = z.radius * z.depth + b.r + 3
                        if dx * dx + dy * dy < rr2 * rr2:
                                b.dead = true
                                if b.get("missile", false):
                                        missile_burst(b)
                                        break
                                hit_zombie(z, b.dmg, b.x, b.y, dir, bool(b.get("crit", false)), b.knock, src)
                                if b.get("frost", false):
                                        z.chill = maxf(z.chill, float(TFTD.TURRETS.frost.chill))
                                if b.get("flame", false):
                                        z.burn = maxf(z.burn, float(TFTD.TURRETS.flame.burn))
                                break
        bullets = bullets.filter(func(b2) -> bool: return not b2.dead)

func _update_coins(dt: float) -> void:
        # v0.3.0 — هدف پرواز سکه‌ها: شمارندهٔ UI در فضای صفحه است → به فضای جهان تبدیل می‌شود
        var target := screen_to_world(hud.coin_target())
        for c in coins_arr:
                if c.dead:
                        continue
                c.t += dt
                if c.phase == "drop":
                        c.vy += 900 * dt
                        c.x += c.vx * dt
                        c.y += c.vy * dt
                        if c.y > TFTD.GROUND_Y - 6:
                                c.y = TFTD.GROUND_Y - 6
                                c.vy *= -0.45
                                c.vx *= 0.7
                                c.bounces += 1
                                if absf(c.vy) < 40 or c.bounces >= 2 or c.t > 0.9:
                                        c.phase = "fly"
                else:
                        var dv := target - Vector2(c.x, c.y)
                        var d := dv.length()
                        if d < 0.001:
                                d = 0.001
                        c.flySpeed += 1400 * dt
                        var step := minf(d, c.flySpeed * dt)
                        c.x += dv.x / d * step
                        c.y += dv.y / d * step
                        if d < 18:
                                c.dead = true
                                coins += 1
                                economy.coins = coins
                                stats.earned += 1
                                audio.coin()
                                _update_hud()
                                continue
                if c.t > 4:
                        c.dead = true
                        coins += 1
                        economy.coins = coins
                        stats.earned += 1
        coins_arr = coins_arr.filter(func(c2) -> bool: return not c2.dead)

func _update_powerups(dt: float) -> void:
        var tx := TFTD.TOWER_X
        var ty := TFTD.TOWER_TOP_Y - 24
        for p in powerups:
                if p.dead:
                        continue
                p.t += dt
                if p.phase == "drop":
                        p.vy += 800 * dt
                        p.x += p.vx * dt
                        p.y += p.vy * dt
                        if p.y > TFTD.GROUND_Y - 10:
                                p.y = TFTD.GROUND_Y - 10
                                p.vy *= -0.42
                                p.vx *= 0.65
                                if absf(p.vy) < 30 or p.t > 0.8:
                                        p.phase = "wait"
                elif p.phase == "wait":
                        if p.t > 1.15:
                                p.phase = "fly"
                else:
                        var dv := Vector2(tx - p.x, ty - p.y)
                        var d := maxf(dv.length(), 0.001)
                        p.fs += 900 * dt
                        var step := minf(d, p.fs * dt)
                        p.x += dv.x / d * step
                        p.y += dv.y / d * step
                        if d < 18:
                                apply_powerup(p)
                                p.dead = true
                                _update_hud()
                                continue
                if p.t > TFTD.POWER_LIFE:
                        p.dead = true
        powerups = powerups.filter(func(p2) -> bool: return not p2.dead)

func _update_particles(dt: float) -> void:
        for p in particles:
                p.age += dt
                p.vy += p.grav * dt
                p.x += p.vx * dt
                p.y += p.vy * dt
                if p.get("shell", false):
                        p.rot += p.vr * dt
                if p.y > TFTD.GROUND_Y + 2 and p.vy > 0 and p.grav >= 0:
                        p.y = TFTD.GROUND_Y + 2
                        p.vy *= -0.3
                        p.vx *= 0.6
        particles = particles.filter(func(p2) -> bool: return p2.age < p2.life)

func _update_texts(dt: float) -> void:
        for t in texts:
                t.age += dt
                t.y -= 45 * dt
        texts = texts.filter(func(t2) -> bool: return t2.age < t2.life)

# ---------------- ورودی ----------------
func _unhandled_input(event: InputEvent) -> void:
        # v0.2.7 بخش ۱۰ — لمس ادامهٔ دیالوگ مسدودکننده حالا در SubtitleLayer خود
        # پردازش می‌شود (با Process Mode ALWAYS — حتی هنگام توقفِ مودال)؛
        # این‌جا دیگر تکرار نمی‌شود تا هیچ خطی دو بار جلو نپرد.
        if mode == "menu":
                # v0.3.4 §8 — گارد منو: فقط Enter/Space بازی تازه می‌سازد؛ هر کلیک/لمسِ
                # آزاد بازی جدید نمی‌سازد (قبلاً یک لمس وسط صفحه بعد از «ذخیره و خروج»
                # بازی تازه می‌ساخت و اتوسیو، سیوی ذخیره‌شده را بازنویسی می‌کرد)
                if event is InputEventKey and event.pressed and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
                        start_game()
                return
        # دکمهٔ برگشت موبایل — بستن پنجرهٔ باز (بخش ۴: کوله با برگشت بسته شود)
        if event.is_action_pressed("ui_cancel"):
                if bp_ui.panel_open():
                        bp_ui.close_panel()
                        return
                if radio.panel_open():
                        radio.close_panel()
                        return
        if event is InputEventMouseMotion:
                # v0.3.2 بخش ۲ — روی دستگاه لمسی، حرکتِ ماوسِ شبیه‌سازی‌شده نشانه‌گیری را
                # نمی‌دزدد (فقط اولین انگشت را دنبال می‌کرد) — نشانه‌گیری فقط از لمس واقعی
                if hud.touch_mode:
                        return
                mouse = get_global_mouse_position()
                update_aim()
        elif event is InputEventMouseButton:
                if event.button_index == MOUSE_BUTTON_LEFT:
                        # v0.3.2 بخش ۲ — روی دستگاه لمسی، رویداد ماوسِ شبیه‌سازی‌شده از لمس
                        # (emulate_mouse_from_touch) کامل نادیده گرفته می‌شود تا هیچ لمسی
                        # دوبار پردازش نشود (شلیک دوگانه/نصب دوگانه — دستور بخش ۲)
                        if hud.touch_mode:
                                return
                        mouse = screen_to_world(event.position)
                        update_aim()
                        if event.pressed:
                                if not placing.is_empty() and can_play():
                                        # دسکتاپ: کلیک = تأیید؛ روی دستگاه لمسی رویداد ماوس
                                        # شبیه‌سازی‌شده نادیده گرفته می‌شود (پیش‌نمایش + دکمهٔ تأیید)
                                        if not hud.touch_mode:
                                                confirm_placement()
                                        return
                                mouse_down = true
                                if can_play():
                                        try_shoot()
                        else:
                                mouse_down = false
                elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
                        if not placing.is_empty():
                                cancel_placement(true)
        elif event is InputEventScreenTouch:
                # v0.3.2 بخش ۲ — مختصات خودِ لمس (نه ماوس شبیه‌سازی‌شده) — با چندلمسی،
                # نشانگر ماوس فقط اولین لمس را دنبال می‌کند؛ نشانه‌گیری از انگشت دوم غلط می‌شد
                mouse = screen_to_world(event.position)
                update_aim()
                if event.pressed and not placing.is_empty() and can_play():
                        # لمس حین نصب = فقط انتقال پیش‌نمایش به آن نقطه (گام ۴..۵ مرجع)؛
                        # تأیید نهایی با دکمهٔ مشخص «تأیید نصب» تا نصب تصادفی رخ ندهد
                        placing.pos = mouse
                        _update_placement_state()
                        return
                # v0.3.2 بخش ۲ — ردیابی ایندکس لمسِ صحنه برای درگ صحیح چندلمسی
                if event.pressed:
                        _scene_touch_idx = event.index
                elif event.index == _scene_touch_idx:
                        _scene_touch_idx = -1
                mouse_down = event.pressed
                if event.pressed and can_play():
                        try_shoot()
        elif event is InputEventScreenDrag:
                # v0.3.2 بخش ۲ — کشیدن همان انگشتی که صحنه را لمس کرده = نشانه‌گیری زنده؛
                # درگ انگشتِ جوی‌استیک/دکمه‌ها هرگز مسیر نشانه‌گیری را عوض نمی‌کند
                if not hud.touch_mode or event.index != _scene_touch_idx:
                        return
                mouse = screen_to_world(event.position)
                update_aim()
        elif event is InputEventKey and event.pressed and not event.echo:
                var keycode: int = event.keycode
                if keycode == KEY_ESCAPE:
                        if not placing.is_empty():
                                cancel_placement(true)
                        elif shop.panel_open():
                                shop._on_close()
                        else:
                                _on_pause_pressed()
                        return
                if keycode == KEY_P:
                        _on_pause_pressed()
                        return
                if keycode == KEY_F11:
                        _toggle_fullscreen()
                        return
                if keycode == KEY_B and can_play():
                        shop.toggle_from_key()
                        return
                # سلاح‌ها: ۱/۸/۹ (BUILD_DEFS مرجع)
                if keycode == KEY_1:
                        select_weapon("pistol")
                elif keycode == KEY_8:
                        select_weapon("shotgun")
                elif keycode == KEY_9:
                        select_weapon("mg")
                # کوله‌پشتی: Q W E R Y U (خط ۱۱۴۴۶)
                elif keycode == KEY_Q:
                        use_item(0)
                elif keycode == KEY_W:
                        use_item(1)
                elif keycode == KEY_E:
                        use_item(2)
                elif keycode == KEY_R:
                        use_item(3)
                elif keycode == KEY_Y:
                        use_item(4)
                elif keycode == KEY_U:
                        use_item(5)
                # v0.3.0 — پله‌ها (دسکتاپ): F = رفتن به بام / پایین آمدن از دریچه
                elif keycode == KEY_F:
                        _on_stair_requested()
                        return
