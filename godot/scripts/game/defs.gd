class_name TFTD
## ثابت‌ها و جداول گیم‌پلی — کپی وفادار از کد مرجع (HTML v43 — main_v25.js)
## منبع: خطوط ۳۲..۱۴۵ و ۶۳۳۸..۶۵۰۶ از main_v25.js
## فاز ۱: فقط فصل ۱ (محلهٔ قدیمی) + کلت + برجک مسلسل. باس/فصل‌های ۲-۴ هنوز وارد بازی نمی‌شوند.

const W := 960.0
const H := 560.0
const GROUND_Y := 492.0

const TOWER_X := 480.0                    # برج وسط (W/2)
const TOWER_BASE_HALF := 68.0
const TOWER_FLOOR_H := 66.0
const TOWER_FLOORS := 3
const TOWER_TOP_Y := GROUND_Y - TOWER_FLOOR_H * TOWER_FLOORS   # 294 = بام برج

const FINAL_WAVE := 36                    # کل بازی (۶+۸+۱۰+۱۲) — فاز ۱ فقط فصل ۱ را بازی می‌کند
const WAVES_CH := [6, 8, 10, 12]
const INTERMISSION_FIRST := 3.0           # شمارش معکوس قبل از موج اول
const PARTS_MAX := 900
const COMBO_WINDOW := 2.2
const POWER_LIFE := 9.5
const MAX_TURRETS := 6

# ---- چهار نوع دشمن (منبع: خط ۵۳) — boss در فاز ۱ تولید نمی‌شود ولی جدول کامل می‌ماند ----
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

# ---- سلاح‌ها (منبع: خط ۸۰) — فاز ۱ فقط کلت مالِ بازیکن است ----
const WEAPONS := {
	"pistol": {"name": "کلت", "dmg": 3, "rate": 0.30, "spd": 720.0, "pellets": 1, "spread": 0.02, "ttl": 2.0,
		"barrel": 18.0, "flash": 5.0, "knock": 5.0},
}

# ---- برجک‌ها (منبع: خط ۱۰۶) — فاز ۱ فقط مسلسل ----
const TURRETS := {
	"gatling": {"name": "برجک مسلسل", "price": 65, "dmg": 1.6, "rate": 0.34, "range": 230.0, "spd": 640.0,
		"len": 17.0, "h": 16.0, "knock": 1.2},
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
const ARASH_SCALE := 0.0642              # ارتفاع محتوا ~۵۹۲px → ~۳۸px (هم‌اندازهٔ پیکرِ بازیکن در مرجع)
