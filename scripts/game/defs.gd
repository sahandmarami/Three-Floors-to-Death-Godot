class_name TFTD
## ثابت‌ها و جداول گیم‌پلی — کپی وفادار از کد مرجع (HTML v43 — main_v25.js)
## منبع: خطوط ۳۲..۱۴۵، ۶۳۳۸..۶۵۰۶، ۱۱۴۰۴..۱۱۴۵۸ و ۱۹۹۶۵..۲۰۰۲۰ از main_v25.js
## فاز ۲: اقتصاد کامل — سه سلاح، ارتقاها، شش برجک، کوله‌پشتی، دستفروش.
## باس/فصل‌های ۲-۴ هنوز وارد بازی نمی‌شوند (فازهای بعد).

const W := 960.0
const H := 560.0
const GROUND_Y := 492.0

const TOWER_X := 480.0                    # برج وسط (W/2)
const TOWER_BASE_HALF := 68.0
const TOWER_FLOOR_H := 66.0
const TOWER_FLOORS := 3
const TOWER_TOP_Y := GROUND_Y - TOWER_FLOOR_H * TOWER_FLOORS   # 294 = بام برج

const FINAL_WAVE := 36                    # کل بازی (۶+۸+۱۰+۱۲) — فاز ۲ فقط فصل ۱ را بازی می‌کند
const WAVES_CH := [6, 8, 10, 12]
const INTERMISSION_FIRST := 3.0           # شمارش معکوس قبل از موج اول
const PARTS_MAX := 900
const COMBO_WINDOW := 2.2
const POWER_LIFE := 9.5
const MAX_TURRETS := 6

# ---- چهار نوع دشمن (منبع: خط ۵۳) — boss در فاز ۲ تولید نمی‌شود ولی جدول کامل می‌ماند ----
const ZTYPES := {
        "normal": {"r": 15.0, "hpBase": 11.0, "hpWave": 3.1, "spdBase": 27.0, "spdWave": 7.5, "bite": 1.0, "dmg": 5, "coins": [5, 7],
                "skin": "#7fa657", "shirt": "#4a5d73", "pants": "#333d4d"},
        "fast": {"r": 12.0, "hpBase": 7.0, "hpWave": 2.2, "spdBase": 64.0, "spdWave": 9.5, "bite": 0.7, "dmg": 3, "coins": [4, 5],
                "skin": "#c9a35a", "shirt": "#7a5a2e", "pants": "#4d3d20"},
        "tank": {"r": 22.0, "hpBase": 64.0, "hpWave": 13.0, "spdBase": 14.0, "spdWave": 2.4, "bite": 1.5, "dmg": 11, "coins": [12, 16],
                "skin": "#8a8794", "shirt": "#565364", "pants": "#3a3846"},
        "boss": {"r": 50.0, "hpBase": 7000.0, "hpWave": 0.0, "spdBase": 13.5, "spdWave": 1.0, "bite": 1.8, "dmg": 48, "coins": [80, 100],
                "skin": "#9c3546", "shirt": "#5e1f2c", "pants": "#3f151d"},
}

# ---- سه سلاح (منبع: خط ۸۰) — knock = پس‌زنی زامبی در هر برخورد ----
const WEAPONS := {
        "pistol": {"name": "کلت", "dmg": 3, "rate": 0.30, "spd": 720.0, "pellets": 1, "spread": 0.02, "ttl": 2.0,
                "price": 0, "owned": true, "barrel": 18.0, "flash": 5.0, "knock": 5.0, "key": "۱"},
        "shotgun": {"name": "شاتگان", "dmg": 2, "rate": 0.95, "spd": 640.0, "pellets": 6, "spread": 0.16, "ttl": 0.5,
                "price": 120, "owned": false, "barrel": 22.0, "flash": 9.0, "knock": 2.6, "key": "۸"},
        "mg": {"name": "مسلسل", "dmg": 2, "rate": 0.12, "spd": 760.0, "pellets": 1, "spread": 0.055, "ttl": 2.0,
                "price": 260, "owned": false, "barrel": 24.0, "flash": 6.0, "knock": 1.6, "key": "۹"},
}

# ---- تنظیمات ساخت‌وساز (منبع: خط ۱۰۶) — قیمت ارتقا تصاعدی growth^سطح ----
const UPGRADES := {
        "weapon": {"name": "ارتقای اسلحه", "base": 15, "growth": 1.55, "max": 8},
        "speed": {"name": "سرعت شلیک", "base": 18, "growth": 1.55, "max": 6},
        "health": {"name": "افزایش جون برج", "base": 12, "growth": 1.45, "max": 8, "bonus": 30},
        "trap": {"name": "نصب تله پایه برج", "base": 20, "growth": 1.55, "max": 5,
                "dps": 10.0, "dpsPerLvl": 8.0, "radius": 95.0},
        "turretUp": {"name": "ارتقای برجک‌ها", "base": 90, "growth": 1.55, "max": 5},
        "repair": {"price": 25, "frac": 0.5},
}

# ---- شش برجک (منبع: خط ۱۱۷) — سه ویژه فقط با نقشهٔ ساخت دستفروش باز می‌شوند ----
const TURRETS := {
        "gatling": {"name": "برجک مسلسل", "price": 65, "dmg": 1.6, "rate": 0.34, "range": 230.0, "spd": 640.0,
                "len": 17.0, "h": 16.0, "knock": 1.2, "sub": "رگبار پیوسته • دمیج ۲ • برد ۲۳۰"},
        "sniper": {"name": "برجک تک‌تیرانداز", "price": 150, "dmg": 12.0, "rate": 2.15, "range": 400.0, "spd": 950.0,
                "len": 30.0, "h": 19.0, "knock": 6.0, "crit": 0.20, "sub": "تک‌ضرب کُشنده • دمیج ۱۲ • برد ۴۰۰"},
        "frost": {"name": "برجک یخ‌زن", "price": 95, "dmg": 2.0, "rate": 1.05, "range": 175.0, "spd": 380.0,
                "len": 13.0, "h": 20.0, "knock": 0.0, "chill": 2.0, "sub": "کند کردن زامبی • دمیج ۲ • برد ۱۷۵"},
        "tesla": {"name": "برجک تسلا", "price": 180, "dmg": 9.0, "rate": 2.3, "range": 260.0, "spd": 0.0,
                "len": 14.0, "h": 24.0, "knock": 2.0, "chain": 3, "rare": true,
                "sub": "آذرخش زنجیره‌ای به ۳ هدف • فقط از دستفروش"},
        "missile": {"name": "برجک موشک‌انداز", "price": 225, "dmg": 26.0, "rate": 3.4, "range": 520.0, "spd": 430.0,
                "len": 16.0, "h": 20.0, "knock": 5.0, "splash": 95.0, "rare": true,
                "sub": "انفجارِ محدوده‌ای • فقط از دستفروش"},
        "flame": {"name": "برجک شعله‌افکن", "price": 160, "dmg": 2.4, "rate": 0.085, "range": 150.0, "spd": 330.0,
                "len": 15.0, "h": 17.0, "knock": 0.4, "burn": 2.4, "burnDps": 6.0, "rare": true,
                "sub": "شعلهٔ پیوسته + آتشِ‌گیرندگی • فقط از دستفروش"},
}

# ---- جعبه‌های قدرت (منبع: خط ۱۲۹) ----
const PTYPES := {
        "medkit": {"name": "کمک‌های اولیه", "color": "#7be389", "heal": 24},
        "rapid": {"name": "شلیک سریع", "color": "#ffd873", "dur": 8},
        "freeze": {"name": "انجماد", "color": "#8fd6ff", "dur": 5},
        "coin": {"name": "بار سکه", "color": "#f5c542", "bonus": 15},
}

# ---- رکوردهای کمبو (منبع: خط ۱۳۸) ----
const COMBO_MILESTONES := {
        3: {"msg": "سه‌گانه!", "bonus": 3},
        5: {"msg": "کشتار مضاعف!", "bonus": 5},
        8: {"msg": "توقف‌ناپذیر!", "bonus": 8},
        12: {"msg": "زمین‌لرزه!", "bonus": 12},
        18: {"msg": "خدای زامبی‌کُش!", "bonus": 18},
}

# ---- وسایل بقا (منبع: خط ۱۱۴۱۲) ----
const GEAR := {
        "flashlight": {"name": "چراغ‌قوه", "price": 80, "color": "#f5d76e",
                "desc": "برای مه و قطع برق (فازهای بعد) — باتری دارد"},
        "battery": {"name": "باتری", "price": 30, "color": "#7be389",
                "desc": "+۵۰٪ شارژ چراغ‌قوه — ذخیره در کوله، مصرف با کلیک"},
        "canned": {"name": "کنسرو", "price": 25, "color": "#e8a13c",
                "desc": "شفای تدریجی ۴۵ جون در ۱۲ ثانیه"},
        "medkit": {"name": "کیت کمک‌های اولیه", "price": 45, "color": "#ff8a8a",
                "desc": "۷۰ جون برج را فوراً برمی‌گرداند"},
}

# ---- آیتم‌های کمیاب دستفروش (منبع: خط ۱۱۴۲۲) ----
const RARE := {
        "vest": {"name": "جلیقهٔ ضد گازگزش", "price": 260, "color": "#8fd6ff",
                "desc": "گازِ زامبی‌ها کمتر می‌گیرد — آسیب ۲۵٪ کمتر، دائمی"},
        "goldAmmo": {"name": "فشنگ‌های طلایی", "price": 320, "color": "#ffd873",
                "desc": "دمیج همهٔ گلوله‌ها ۲۵٪ بیشتر — دائمی"},
        "helmet": {"name": "کلاهخود فولادی", "price": 200, "color": "#b8c4d4",
                "desc": "+۴۰ به حداکثر جون برج (و همین‌جا ترمیم) — دائمی"},
        "airstrike": {"name": "بی‌سیمِ حملهٔ هوایی", "price": 380, "color": "#ff8a5a",
                "desc": "مصرف = بمبارانِ همهٔ زامبی‌های صفحه (یک‌بارمصرف)"},
        "freezeBomb": {"name": "بمب یخی", "price": 240, "color": "#8fd6ff",
                "desc": "مصرف = انجمادِ کاملِ ۶ ثانیه‌ایِ همه (یک‌بارمصرف)"},
        "adrenaline": {"name": "آدرنالین", "price": 190, "color": "#ff6a8a",
                "desc": "مصرف = ۱۲ ثانیه شلیک سریع + دمیج دوبرابر (یک‌بارمصرف)"},
}

# ---- نقشه‌های ساخت برجک ویژه (منبع: خط ۱۱۴۳۶) ----
const BLUEPRINTS := {
        "tesla": {"name": "نقشهٔ برجک تسلا", "price": 320, "color": "#c04dff",
                "desc": "برجک آذرخش زنجیره‌ای (۳ هدف) را در ساخت‌وساز باز می‌کند"},
        "missile": {"name": "نقشهٔ برجک موشک‌انداز", "price": 380, "color": "#ff8a5a",
                "desc": "برجک انفجارِ محدوده‌ای را در ساخت‌وساز باز می‌کند"},
        "flame": {"name": "نقشهٔ برجک شعله‌افکن", "price": 270, "color": "#ffb347",
                "desc": "برجک شعله + آتش‌گیرندگی را در ساخت‌وساز باز می‌کند"},
}

# ---- تب‌های فروشگاه (منبع: خط ۱۹۹۶۵) — v0.2.4 بخش ۴:
# تب «دستفروش» حذف شد — کالاهای فروشندهٔ دوره‌گرد فقط در پنجرهٔ خودش دیده می‌شوند؛
# هیچ کالای خریداری‌نشده‌ای از پیشنهادهای فروشنده در فروشگاه اصلی ظاهر نمی‌شود.
const BP_TABS := [
        {"id": "up", "label": "ارتقاء"},
        {"id": "wpn", "label": "سلاح‌ها"},
        {"id": "tur", "label": "برجک‌ها"},
        {"id": "sur", "label": "بقا"},
]

const BUILD_DEFS := [
        {"tab": "up", "kind": "repair", "name": "تعمیر برج", "desc": "۵۰٪ جون برج را همان‌جا برمی‌گرداند"},
        {"tab": "up", "kind": "speed", "name": "سرعت شلیک", "desc": "نرخ شلیک همهٔ سلاح‌ها ۸٪ سریع‌تر در هر سطح (حداکثر ۶ سطح)"},
        {"tab": "up", "kind": "health", "name": "جون برج", "desc": "+۳۰ به حداکثر جون برج (و همین‌جا ترمیم می‌شود)"},
        {"tab": "up", "kind": "weapon", "name": "ارتقای اسلحه", "desc": "قدرت گلولهٔ همهٔ سلاح‌ها بالا می‌رود"},
        {"tab": "up", "kind": "trap", "name": "تله پایه", "desc": "خارهای برقی — آسیب خودکار به زامبی‌های نزدیک برج"},
        {"tab": "wpn", "kind": "pistol", "name": "کلت", "desc": "سلاح شروع — همیشه همراهت می‌ماند"},
        {"tab": "wpn", "kind": "shotgun", "name": "شاتگان", "desc": "۶ ساچمه با پراکندگی کشنده — بعد از خرید برای همیشه مالِ خودت"},
        {"tab": "wpn", "kind": "mg", "name": "مسلسل", "desc": "دکمه را نگه‌دار و ببار؛ نرخ شلیک خیلی بالا — بعد از خرید برای همیشه مالِ خودت"},
        {"tab": "tur", "kind": "gatling", "name": "برجک مسلسل", "desc": "رگبار پیوسته • دمیج ۲ • برد ۲۳۰"},
        {"tab": "tur", "kind": "sniper", "name": "تک‌تیرانداز", "desc": "تک‌ضرب کُشنده با شانس کریت • برد ۴۰۰"},
        {"tab": "tur", "kind": "frost", "name": "برجک یخ‌زن", "desc": "کند و یخ‌زده می‌کند • برد ۱۷۵"},
        {"tab": "tur", "kind": "tesla", "name": "برجک تسلا", "desc": "آذرخش زنجیره‌ای به ۳ هدف • دمیج ۹ • برد ۲۶۰ — ویژهٔ دستفروش"},
        {"tab": "tur", "kind": "missile", "name": "برجک موشک‌انداز", "desc": "موشک با انفجارِ محدوده‌ای • دمیج ۲۶ • برد ۵۲۰ — ویژهٔ دستفروش"},
        {"tab": "tur", "kind": "flame", "name": "برجک شعله‌افکن", "desc": "شعلهٔ پیوسته + آتش‌گیرندگی • برد ۱۵۰ — ویژهٔ دستفروش"},
        {"tab": "tur", "kind": "turretUp", "name": "ارتقای برجک‌ها", "desc": "+۲۲٪ دمیج و +۹٪ سرعت شلیک همهٔ برجک‌ها در هر سطح"},
        {"tab": "sur", "kind": "flashlight", "name": "چراغ‌قوه", "desc": "برای مه و قطع برق (فازهای بعد) — باتری مصرف می‌کند"},
        {"tab": "sur", "kind": "battery", "name": "باتری", "desc": "+۵۰٪ شارژ چراغ‌قوه — داخل کوله‌پشتی ذخیره می‌شود"},
        {"tab": "sur", "kind": "canned", "name": "کنسرو", "desc": "شفای تدریجی ۴۵ جون در ۱۲ ثانیه — با کلیک/کلید کوله مصرف می‌شود"},
        {"tab": "sur", "kind": "medkit", "name": "کیت کمک‌های اولیه", "desc": "۷۰ جون برج را فوراً برمی‌گرداند — با کلیک/کلید کوله مصرف می‌شود"},
]

# ---- کاشی‌های تصویری واقعی بازی (assets/images) — نگاشت مستند گزارش ShopArt ----
const TILE_TEX := {
        "repair": "res://assets/images/asset_006_703516.png",
        "speed": "res://assets/images/asset_007_708983.png",
        "health": "res://assets/images/asset_008_714443.png",
        "weapon": "res://assets/images/asset_009_720079.png",
        "trap": "res://assets/images/asset_010_725617.png",
        "pistol": "res://assets/images/asset_017_758581.png",
        "shotgun": "res://assets/images/asset_011_729442.png",
        "mg": "res://assets/images/asset_012_732306.png",
        "gatling": "res://assets/images/asset_013_738311.png",
        "sniper": "res://assets/images/asset_014_742915.png",
        "frost": "res://assets/images/asset_015_748934.png",
        "turretUp": "res://assets/images/asset_016_753808.png",
        "medkit": "res://assets/images/asset_023_1409291.png",
        "flashlight": "res://assets/images/asset_024_1415135.png",
        "goldAmmo": "res://assets/images/asset_019_1380479.png",
        "vest": "res://assets/images/asset_033_1476807.png",
        "adrenaline": "res://assets/images/asset_022_1401949.png",
        "airstrike": "res://assets/images/asset_028_1441189.png",
        "freezeBomb": "res://assets/images/asset_025_1420836.png",
        "helmet": "res://assets/images/asset_031_1461688.png",
        "backpack": "res://assets/images/asset_020_1387733.png",
}

# ---- فروشندهٔ دوره‌گرد (منبع: خط ۱۲۳۰۲ + تصمیم پروژه: ۴ ظاهر، بدون چهرهٔ پنجم) ----
const PED_CHANCE := 0.55                  # شانس آمدن در روز (بعد از یک روزِ خالی)
const PED_SCAM := 0.30                    # ۳۰٪ کالای تقلبی (سکه می‌سوزد)
const PED_LOOKS := [
        {"name": "شنل‌پوش", "dir": "res://assets/characters/فروشنده ی دوره گرد/فروشنده ی دوره گرد_۱",
                "card": "res://assets/characters/فروشنده ی دوره گرد/فروشنده ی دوره گرد_۱/کارت فروشنده ی دوره گرد_۱.png", "frames": 8},
        {"name": "کلاه‌لبه‌گرد", "dir": "res://assets/characters/فروشنده ی دوره گرد/فروشنده ی دوره گرد_۲",
                "card": "res://assets/characters/فروشنده ی دوره گرد/فروشنده ی دوره گرد_۲/کارت فروشنده ی دوره گرد_۲.png", "frames": 8},
        {"name": "ماسک‌دار", "dir": "res://assets/characters/فروشنده ی دوره گرد/فروشنده ی دوره گرد_۳",
                "card": "res://assets/characters/فروشنده ی دوره گرد/فروشنده ی دوره گرد_۳/کارت فروشنده ی دوره گرد_۳.png", "frames": 8},
        {"name": "بارانی‌زرد", "dir": "res://assets/characters/فروشنده ی دوره گرد/فروشنده ی دوره گرد_۴",
                "card": "res://assets/characters/فروشنده ی دوره گرد/فروشنده ی دوره گرد_۴/کارت فروشنده ی دوره گرد_۴.png", "frames": 16},
]
# خطوط گفتگوی فروشنده — هماهنگ با v43 (خط ۱۲۳۴۸)
const PED_LINES := [
        "کالای دست اول! ببین بخری.",
        "کالای کمیاب؟ تقلبی نیست؟",
        "تا غروب اینجام. زود انتخاب کن.",
]

# ---- فصل ۱: محلهٔ قدیمی (منبع: خط ۶۳۸۲) ----
const CHAPTER_1 := {
        "name": "پناهگاه سه‌طبقه", "sub": "شب‌های آجری",
        "mulHp": 1.10, "mulSpd": 1.00, "mulCount": 1.16,
        "unlockFast": 3, "unlockTank": 5,
        "sky": [["#05091a", "#41a8ef"], ["#0d1734", "#6fc8f8"], ["#182550", "#b8e8fd"], ["#233865", "#e2f4ff"]],
        "moon": {"x": 176.0, "y": 88.0, "r": 37.0},
        "ground": {
                "h1": ["#16244a", "#82c163"], "h1c": ["#2c4272", "#abd97e"],
                "h2": ["#101d3d", "#6fb556"], "h2c": ["#263a63", "#9ccf74"],
                "soil": ["#1e2815", "#568c3e"], "soilD": ["#0c110a", "#2a4a22"],
                "grass": ["#273418", "#68ac4c"], "blade": ["#33451f", "#7cc266"],
        },
        "lightningMin": 13.0, "lightningMax": 30.0,
}

# ---- پوستهٔ برج فصل ۱ (منبع: خط ۴۹۶۵) ----
const TOWER_SKIN_1 := {
        "floors": [
                {"light": "#82705a", "base": "#6e5a44", "dark": "#4d3f2f", "edge": "#453a2c"},
                {"light": "#b25a47", "base": "#a04b3a", "dark": "#7c3527", "edge": "#6e2f24"},
                {"light": "#4f83b5", "base": "#41729f", "dark": "#2f557c", "edge": "#2a4b6b"},
        ],
        "plinth": ["#3f362b", "#8c7f6a"],
        "batt": ["#33557e", "#5c8ac0"],
        "flag": "#d8453a", "flagMark": "#f7c948",
        "banner": ["#a12a20", "#c23a2c"], "bannerMark": "#7a1f18",
        "doorFrame": ["#8a7a5e", "#bfae8e"], "pole": ["#4a3b2a", "#7a6244"],
}

# ---- مسیر اسپرایت‌های آرش (فقط خواندن — فایل‌ها تغییر نمی‌کنند) ----
const ARASH_DIR := "res://assets/characters/شخصیت های بازی/آرش/راه رفتن"
const ARASH_FRAMES := 6                  # دقیقاً ۶ فریم Walk موجود کاربر
# v0.2.6 بند ۹ — شخصیت‌ها بیش از حد کوچک دیده می‌شدند؛ ارتفاع محتوا ~۵۹۲px → ~۴۸px.
# نسبت بدن و فایل‌ها دست‌نخورده؛ فقط مقیاس نمایش — لنگر کف پا با مقیاس خطی می‌ماند.
const ARASH_SCALE := 0.0820

# v0.2.2 — فروشنده باید از فاصلهٔ معمول قابل‌تشخیص باشد (درخواست کاربر)؛
# نسبت ۱٫۳۵× آرش — نسبت‌های بدن حفظ می‌شود (هیچ کشیدگی افقی/عمودی).
const PED_SCALE := 0.0820 * 1.35

# ---- ارشان (خطوط ۱۲۴۳۰..۱۲۵۶۰ مرجع) — همراه و دیده‌بان آرش روی بام ----
const ARSHAN_DIR := "res://assets/characters/شخصیت های بازی/ارشان/راه رفتن"
const ARSHAN_FRAMES := 8                 # دقیقاً ۸ فریم Walk موجود کاربر
const ARSHAN_ROOF_DX := 38.0             # TOWER.x + 38 — سمت راست پرچم (خط مرجع)
const ARSHAN_BARK_GAP := 13.0            # حداقل فاصلهٔ بارک‌ها (ثانیه)
const ARSHAN_MORNING_T := 4.2            # «خسته نباشی» صبح بعد از محو اعلان
# بارک‌های مرجع (خط ۱۲۳۸۹..۱۲۳۹۵) — متن و کلید صدای همان کلیپ‌های اصلی
const ARSHAN_BARKS := {
        "aw1": {"voice": "aw1", "title": "🧭 [ارشان]:", "text": "من همین‌جام! دیده‌بانی با من — تو فقط شلیک کن!"},
        "aw2": {"voice": "aw2", "title": "⚠️ [ارشان]:", "text": "حواست باشه! یه گروه بزرگ از اون طرف داره میاد!"},
        "aw3": {"voice": "aw3", "title": "🔥 [ارشان]:", "text": "دمت گرم! همین‌جوری بزن!"},
        "aw4": {"voice": "aw4", "title": "🔋 [ارشان]:", "text": "چراغ‌قوه‌ت داره خاموش می‌شه!"},
        "aw5": {"voice": "aw5", "title": "🧱 [ارشان]:", "text": "برج ترک خورده! من می‌رم پایین — تو فقط حواست جمع باشه!"},
        "aw6": {"voice": "aw6", "title": "🌤 [ارشان]:", "text": "خسته نباشی! موج بعدی رو من رصد می‌کنم."},
}

# ---- رادیو — معمای «کوک بی‌سیم» (خط ۱۶۳۳۶ مرجع، فصل ۱ / موج ≥۴) ----
const RADIO_FREQ_MIN := 88.0             # اسلایدر 880..1080 → 88.0..108.0
const RADIO_FREQ_MAX := 108.0
const RADIO_TARGET := 104.5              # ایستگاه شمال
const RADIO_LOCK_TOL := 0.6              # قفل موفق ≤ ۰٫۶
const RADIO_REWARD := 40                 # سکهٔ سرنخ «مسیر کانال»
const RADIO_HINT := "پیام ایستگاه شمال قطع شد. آرشان می‌گفت فرکانس نزدیکِ «صد و چهار» بود..."

# ---- زیرنویس تک‌خطی پایین صفحه (بخش ۳ درخواست v0.2.2) ----
const SUB_MAX_W := 820.0                 # حداکثر عرض کادر در فضای ۹۶۰
const SUB_BOTTOM := 12.0                 # فاصله از لبهٔ پایین
const SUB_MIN_FONT := 13.0               # حداقل فونت خوانا (موبایل)
const SUB_MAX_FONT := 17.5               # فونت پایهٔ مرجع (dlg متن ۱۷٫۵)
const SUB_MIN_DUR := 2.1                 # حداقل نمایش هر بخش
const SUB_CHAR_MS := 52.0                # زمان به‌ازای هر نویسه (تخمین مثل مرجع ۰٫۴۶/کلمه)

# قاعدهٔ صرفهٔ اقتصادی: قیمت ارتقا در سطح فعلی (خط ۱۶۴۴)
static func price_of(kind: String, lvl: int) -> int:
        var u: Dictionary = UPGRADES[kind]
        return int(round(float(u.base) * pow(float(u.growth), float(lvl)) / 5.0)) * 5
