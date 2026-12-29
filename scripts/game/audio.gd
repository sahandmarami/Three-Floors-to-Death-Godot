class_name AudioSys
extends Node
## موتور صوتی فاز ۰٫۲٫۲ — بازسازی وفادار Snd + SFX + MUSIC + VOICE نسخهٔ HTML (v43).
## همهٔ جلوه‌ها و قطعه‌ها «رویه‌ای» همان‌طور که مرجع در مرورگر می‌سازد؛ اینجا در حافظه
## رندر می‌شوند (AudioStreamWAV). v0.3.0 — بند ۱۷ دستور فصل ۱: صداهای واقعیِ قابل
## تفکیک از دو ویدیوی ضبط‌شدهٔ اجرای بازی استخراج شده بودند؛ v0.3.3 — به فرمان کاربر
## («از یه جا چند تا صدای جذاب شلیک متفاوت بگرد و برای هر تفنگ صداگذاری کن»)
## صدای شلیک «هر تفنگ» جدا و واقعی شد: کتابخانهٔ CC0 «The Free Firearm Sound Library»
## (Prepared SFX Library — Ben Jaszczak و همکاران؛ CC0 بدون نیاز به ارجاع) — برش و
## نرمال‌سازی با اسکریپت پروژه؛ فایل‌های قبلیِ حاصل از ویدیوی اجرا حذف شدند تا هیچ
## صدای شلیکِ مشتق از ضبط ویدیو باقی نماند. هر کلید در GUN_SFX نبود/باز نشد →
## رندر برنامه‌ایِ همان جلوه خودکار جایگزین می‌شود (بدون سکوت).
## صداهای غیرقابل تفکیک از موسیقی پس‌زمینه (برخورد/مرگ/سکه/...) رندر برنامه‌ای قبلی‌اند
## و در گزارش نسخه مستند شده‌اند؛ هیچ موسیقی/افکت تازه‌ای بدون اجازهٔ کاربر ساخته نشده.
## گفتار: کلیپ‌های اصلی MP3 پروژه (VOICES23 مرجع) + بلیپ جایگزین شخصیت‌محور.
## مسیر همهٔ خروجی‌ها به باس‌های SFX/Music/Voice → دکمهٔ قطع صدا (Master) همه را قطع می‌کند.

const SR := 32000                    # نرخ نمونه‌برداری رندر داخلی

# ---------- کلیپ‌های گفتار (کاتالوگ VOICES23 مرجع → فایل‌های MP3 اصلی پروژه) ----------
const VOICE_CLIPS := {
        "in1p": "res://assets/audio/asset_035_1669336.mp3",
        "in2a": "res://assets/audio/asset_036_1696191.mp3",
        "in3p": "res://assets/audio/asset_037_1724070.mp3",
        "in4a": "res://assets/audio/asset_038_1738893.mp3",
        "in7p": "res://assets/audio/asset_039_1767668.mp3",
        "in8a": "res://assets/audio/asset_040_1781211.mp3",
        "in9p": "res://assets/audio/asset_041_1806274.mp3",
        "in10a": "res://assets/audio/asset_042_1825066.mp3",
        "in13p": "res://assets/audio/asset_043_1856018.mp3",
        "in14a": "res://assets/audio/asset_044_1867898.mp3",
        "in17a": "res://assets/audio/asset_045_1893218.mp3",
        "in18p": "res://assets/audio/asset_046_1922506.mp3",
        "aw1": "res://assets/audio/asset_151_3996691.mp3",
        "aw2": "res://assets/audio/asset_152_4017785.mp3",
        "aw3": "res://assets/audio/asset_153_4035806.mp3",
        "aw4": "res://assets/audio/asset_154_4051652.mp3",
        "aw5": "res://assets/audio/asset_155_4065578.mp3",
        "aw6": "res://assets/audio/asset_156_4080400.mp3",
        "pd1a1": "res://assets/audio/asset_170_4359223.mp3",
        "pd1i1": "res://assets/audio/asset_167_4292735.mp3",
        "c1er": "res://assets/audio/asset_208_5130514.mp3",
        # ---------- صدای اینترو سینمایی v30 (asset_248..280 — همان کلیپ‌های اصلی) ----------
        "n30a": "res://assets/audio/asset_250_6175126.mp3",
        "n30b": "res://assets/audio/asset_251_6219773.mp3",
        "s30a": "res://assets/audio/asset_277_6961629.mp3",
        "s30p": "res://assets/audio/asset_280_7074962.mp3",
        "s30b": "res://assets/audio/asset_278_6985540.mp3",
        "s30n": "res://assets/audio/asset_279_7022507.mp3",
        "k30a": "res://assets/audio/asset_248_6131273.mp3",
        "k30p": "res://assets/audio/asset_249_6151600.mp3",
        "r30r": "res://assets/audio/asset_276_6902006.mp3",
        "r30a": "res://assets/audio/asset_273_6795072.mp3",
        "r30p": "res://assets/audio/asset_275_6872334.mp3",
        "r30n": "res://assets/audio/asset_274_6818600.mp3",
        "t30a1": "res://assets/audio/asset_285_7182997.mp3",
        "t30a2": "res://assets/audio/asset_286_7202173.mp3",
        "t30n1": "res://assets/audio/asset_290_7316637.mp3",
        # ---------- صدای رویدادهای شب ۱..۶ فصل ۱ (مهاجرت از VOICES44_DATA مرجع) ----------
        "w44n1a": "res://assets/audio/asset_w44_w44n1a_3070000_c3a1427.mp3",
        "w44n1b": "res://assets/audio/asset_w44_w44n1b_4440000_c114507.mp3",
        "w44n2a": "res://assets/audio/asset_w44_w44n2a_6480000_cd4f592.mp3",
        "w44n2b": "res://assets/audio/asset_w44_w44n2b_6050000_36aa120.mp3",
        "w44n2c": "res://assets/audio/asset_w44_w44n2c_6700000_8e9792a.mp3",
        "w44n3a": "res://assets/audio/asset_w44_w44n3a_5420000_1a51a7a.mp3",
        "w44n3b": "res://assets/audio/asset_w44_w44n3b_5380000_298d762.mp3",
        "w44n3c": "res://assets/audio/asset_w44_w44n3c_6530000_23b75dc.mp3",
        "w44n3d": "res://assets/audio/asset_w44_w44n3d_6840000_72c85b4.mp3",
        "w44n3e": "res://assets/audio/asset_w44_w44n3e_5690000_3279c2b.mp3",
        "w44n4r": "res://assets/audio/asset_w44_w44n4r_6860000_4f3da01.mp3",
        "w44n4a": "res://assets/audio/asset_w44_w44n4a_5570000_ce66b44.mp3",
        "w44n4b": "res://assets/audio/asset_w44_w44n4b_7900000_a6088f1.mp3",
        "w44n5a": "res://assets/audio/asset_w44_w44n5a_5540000_d254793.mp3",
        "w44n5b": "res://assets/audio/asset_w44_w44n5b_6170000_d6aeedf.mp3",
        "w44n5c": "res://assets/audio/asset_w44_w44n5c_1490000_35567d5.mp3",
        "w44n5d": "res://assets/audio/asset_w44_w44n5d_5540000_9d661dc.mp3",
        "w44n6a": "res://assets/audio/asset_w44_w44n6a_5690000_9af6e3e.mp3",
        "w44n6b": "res://assets/audio/asset_w44_w44n6b_5740000_5b76713.mp3",
        "w44m1a": "res://assets/audio/asset_w44_w44m1a_6910000_88eed9a.mp3",
        "w44m1b": "res://assets/audio/asset_w44_w44m1b_4100000_fc5c1d7.mp3",
        "w44m1c": "res://assets/audio/asset_w44_w44m1c_7250000_389855b.mp3",
}

# پروفایل صوتی شخصیت‌ها (خط ۸۷۳۹ مرجع): f=فرکانس بلیپ، w=موج، r=سرعت‌مبنای مدت
const WHO_PROFILE := {
        "n": {"f": 262.0, "w": "sine", "r": 0.95, "g": 1.0},
        "a": {"f": 415.0, "w": "triangle", "r": 1.12, "g": 1.0},
        "p": {"f": 330.0, "w": "triangle", "r": 1.0, "g": 1.0},
        "r": {"f": 208.0, "w": "square", "r": 1.05, "g": 1.1},
        "b": {"f": 131.0, "w": "sawtooth", "r": 0.78, "g": 1.2},
        "d": {"f": 294.0, "w": "triangle", "r": 1.06, "g": 1.0},
        "d1": {"f": 288.0, "w": "triangle", "r": 1.04, "g": 1.05},
}

var _pool: Array = []                # استخر AudioStreamPlayer برای SFX
var _voice_p: AudioStreamPlayer      # پخش کلیپ گفتار (اینترنو/بلیپ‌های قدیمی)
# v0.4.4 §2 — تنها پلیر گفتارِ دیالوگ داستانی (۱۰۲ خط)؛ تمام خط‌های داستانی از همین
# یک پلیر پخش می‌شوند تا هیچ‌وقت دو صدای دیالوگ هم‌زمان نشود؛ صف ترتیبی در StorySys
var dialogue_voice_player: AudioStreamPlayer
var _voice_key := ""
var _dlg_cache := {}                 # مسیر کلیپ دیالوگ → AudioStream (کش)
var _music_a: AudioStreamPlayer      # قطعهٔ فعلی
var _music_b: AudioStreamPlayer      # قطعهٔ در حال کراس‌فید
var _music_track := ""
var _music_tweens: Array = []
var _sfx_cache := {}                 # نام جلوه → AudioStreamWAV
var _track_cache := {}               # نام قطعه → AudioStreamWAV (لوپ کامل)
var _radio_noise: AudioStreamPlayer  # نویز زندهٔ رادیو
var _blip_gate := 0.0
var _duck_tw: Tween

func _ready() -> void:
        var sfx_bus := "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
        var mus_bus := "Music" if AudioServer.get_bus_index("Music") != -1 else "Master"
        var voc_bus := "Voice" if AudioServer.get_bus_index("Voice") != -1 else sfx_bus
        for i in range(10):
                var p := AudioStreamPlayer.new()
                p.bus = sfx_bus
                add_child(p)
                _pool.append(p)
        _voice_p = AudioStreamPlayer.new()
        _voice_p.bus = voc_bus
        add_child(_voice_p)
        _voice_p.finished.connect(_on_voice_finished)
        # v0.4.4 §2 — پلیر اختصاصی دیالوگ داستانی (جدا از _voice_p اینترنو)
        dialogue_voice_player = AudioStreamPlayer.new()
        dialogue_voice_player.name = "DialogueVoicePlayer"
        dialogue_voice_player.bus = voc_bus
        add_child(dialogue_voice_player)
        dialogue_voice_player.finished.connect(_on_dlg_finished)
        _music_a = AudioStreamPlayer.new()
        _music_a.bus = mus_bus
        add_child(_music_a)
        _music_b = AudioStreamPlayer.new()
        _music_b.bus = mus_bus
        add_child(_music_b)
        _radio_noise = AudioStreamPlayer.new()
        _radio_noise.bus = sfx_bus
        add_child(_radio_noise)

# ============================================================ سنتز پایه
## نگاشت نُت MIDI به فرکانس (nf مرجع)
static func midi_hz(m: float) -> float:
        return 440.0 * pow(2.0, (m - 69.0) / 12.0)

static func _wav_from(samples: PackedFloat32Array) -> AudioStreamWAV:
        var w := AudioStreamWAV.new()
        w.format = AudioStreamWAV.FORMAT_16_BITS
        w.mix_rate = SR
        w.stereo = false
        var bytes := PackedByteArray()
        bytes.resize(samples.size() * 2)
        for i in range(samples.size()):
                var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
                bytes.encode_s16(i * 2, v)
        w.data = bytes
        return w

## پوش گین نمایی مثل WebAudio: expRamp(0.0001→vol در att) سپس expRamp(vol→0.0001 در dur)
static func _env(t: float, vol: float, dur: float, att: float) -> float:
        att = maxf(att, 0.002)
        if t <= 0.0:
                return 0.0001
        if t < att:
                return maxf(0.0001, 0.0001 * pow(vol / 0.0001, t / att))
        var k := clampf((t - att) / maxf(0.001, dur - att), 0.0, 1.0)
        return maxf(0.0001, vol * pow(0.0001 / maxf(vol, 0.0002), k))

## فیلتر بیکواد RBJ — رویه‌ای روی PackedFloat32Array
static func _biquad(samples: PackedFloat32Array, ftype: String, fc: float, q: float) -> PackedFloat32Array:
        var w0 := TAU * fc / float(SR)
        var cw := cos(w0)
        var sn := sin(w0)
        var alpha := sn / (2.0 * maxf(q, 0.05))
        var b0 := 0.0
        var b1 := 0.0
        var b2 := 0.0
        var a0 := 1.0 + alpha
        var a1 := -2.0 * cw
        var a2 := 1.0 - alpha
        match ftype:
                "highpass":
                        b0 = (1.0 + cw) / 2.0
                        b1 = -(1.0 + cw)
                        b2 = b0
                "bandpass":
                        b0 = alpha
                        b1 = 0.0
                        b2 = -alpha
                _:
                        b0 = (1.0 - cw) / 2.0
                        b1 = 1.0 - cw
                        b2 = b0
        var out := PackedFloat32Array()
        out.resize(samples.size())
        var x1 := 0.0
        var x2 := 0.0
        var y1 := 0.0
        var y2 := 0.0
        for i in range(samples.size()):
                var x := samples[i]
                var y := (b0 / a0) * x + (b1 / a0) * x1 + (b2 / a0) * x2 - (a1 / a0) * y1 - (a2 / a0) * y2
                x2 = x1
                x1 = x
                y2 = y1
                y1 = y
                out[i] = y
        return out

## یک اسیلاتور با پوش نمایی → PackedFloat32Array (osc مرجع، خط ۸۹۹۰)
static func _render_osc(type: String, f0: float, f1: float, dur: float, vol: float,
                cut := 0.0, att := 0.012, delay := 0.0) -> PackedFloat32Array:
        var pad := int(delay * SR)
        var n := int(dur * SR)
        var out := PackedFloat32Array()
        out.resize(pad + n + int(0.02 * SR))
        var phase := 0.0
        var ratio := f1 / maxf(f0, 1.0) if f1 > 0.0 else 1.0
        for i in range(n):
                var t := float(i) / SR
                var f := maxf(1.0, f0 * pow(ratio, t / maxf(dur, 0.001)))
                phase += TAU * f / SR
                var s := 0.0
                match type:
                        "square":
                                s = 1.0 if fmod(phase, TAU) < PI else -1.0
                        "sawtooth":
                                s = (fmod(phase / TAU, 1.0) * 2.0 - 1.0)
                        "triangle":
                                s = 2.0 * absf(2.0 * fmod(phase / TAU, 1.0) - 1.0) - 1.0
                        _:
                                s = sin(phase)
                out[pad + i] = s * _env(t, vol, dur, att)
        if cut > 0.0:
                var seg := out.slice(pad, pad + n)
                seg = _biquad(seg, "lowpass", cut, 0.8)
                for i in range(n):
                        out[pad + i] = seg[i]
        return out

## نویز فیلترشدهٔ کوتاه (noise مرجع، خط ۹۰۰۹)
static func _render_noise(dur: float, vol: float, ftype := "lowpass", freq := 1000.0,
                q := 0.8, att := 0.005, delay := 0.0) -> PackedFloat32Array:
        var pad := int(delay * SR)
        var n := int(dur * SR)
        var raw := PackedFloat32Array()
        raw.resize(n)
        for i in range(n):
                raw[i] = randf_range(-1.0, 1.0)
        var seg := _biquad(raw, ftype, freq, q)
        var out := PackedFloat32Array()
        out.resize(pad + n + int(0.02 * SR))
        for i in range(n):
                out[pad + i] = seg[i] * _env(float(i) / SR, vol, dur, att)
        return out

## جمع کردن چند لایه با به‌روزرسانی طول
static func _mix(layers: Array) -> PackedFloat32Array:
        var total := 0
        for l in layers:
                total = maxi(total, l.size())
        var out := PackedFloat32Array()
        out.resize(total)
        for l in layers:
                for i in range(l.size()):
                        out[i] += l[i]
        return out

# ============================================================ SFX کتابخانه
# v0.3.3 — صدای شلیک واقعی و «متفاوت» برای هر تفنگ (CC0 — Prepared SFX Library):
# هر تفنگ سلاح/کالیبر خودش را دارد؛ کلید = نام جلوه، مقدار = مسیر OGG داخل پروژه.
# غیبت فایل یا خطای بازکردن → رندر برنامه‌ای همان جلوه (بدون سکوت).
## v0.3.4 — هر جلوه «فهرست فایل» است: واریانت دوم هم‌سلاح (فاصلهٔ متوسط از همان
## کتابخانهٔ CC0) + پخش تصادفی بین واریانت‌ها + لغزش pitch در play() = «تنوع کنترل‌شده»
## بدون تکرار آزاردهنده. نبود همهٔ واریانت‌ها → اولین موجود؛ نبود همه → رندر برنامه‌ای.
const GUN_SFX := {
        # v0.3.6 §6 — صدای کلت: دو برشِ تک‌گلولهٔ «خشک» از همان کتابخانهٔ CC0
        # (Free Firearm Sound Library — Prepared SFX؛ A_42P=1911 .45 / X_31P=PPQ 9mm)
        # جای برش‌های قبلیِ پر از اکو و مصنوعی؛ برش/فید/نرمال‌سازی با اسکریپت پروژه.
        "shootP": ["res://assets/audio/guns/gun_pistol.ogg", "res://assets/audio/guns/gun_pistol_b.ogg"],
        "shootS": ["res://assets/audio/guns/gun_shotgun.ogg", "res://assets/audio/guns/gun_shotgun_b.ogg"],    # شاتگان آرش — Winchester Model 12 پمپی
        "shootM": ["res://assets/audio/guns/gun_mg.ogg", "res://assets/audio/guns/gun_mg_b.ogg"],              # مسلسل آرش — AK-47 (تک‌گلوله × rate خودکار)
        "shootA": ["res://assets/audio/guns/gun_arshan.ogg", "res://assets/audio/guns/gun_arshan_b.ogg"],      # اهرمی آرشان — S&W 642 .38 (سبک‌تر از کلت آرش)
        "turShot": ["res://assets/audio/guns/gun_gatling.ogg", "res://assets/audio/guns/gun_gatling_b.ogg"],    # برجک مسلسل — PPSh-41 (رگبار مکانیکی)
        "sniperShot": ["res://assets/audio/guns/gun_sniper.ogg", "res://assets/audio/guns/gun_sniper_b.ogg"],  # برجک تک‌تیرانداز — Mosin Nagant + اکو
}
## v0.3.4 — صداهای واقعی تجهیزات (Kenney «Sci-Fi Sounds» — CC0): یخ‌زن/تسلا/موشک/شعله + مین/تیغ
const FX_SFX := {
        "frostShot": ["res://assets/audio/fx/fx_frost_shot.ogg", "res://assets/audio/fx/fx_frost_shot_b.ogg"],   # برجک یخ‌زن — شات انرژی الکترونیکی
        "zap": ["res://assets/audio/fx/fx_tesla_zap.ogg", "res://assets/audio/fx/fx_tesla_zap_b.ogg"],           # برجک تسلا — آذرخش
        "missileShot": ["res://assets/audio/fx/fx_missile_shot.ogg"],                                            # برجک موشک — پرتاب
        "missileBoom": ["res://assets/audio/fx/fx_missile_boom.ogg"],                                            # انفجار موشک
        "flameShot": ["res://assets/audio/fx/fx_flame_shot.ogg"],                                                # برجک شعله‌افکن
        "mineBoom": ["res://assets/audio/fx/fx_mine_boom.ogg"],                                                  # مین — انفجار بم
        "bladeHit": ["res://assets/audio/fx/fx_blade_hit.ogg"],                                                  # تیغ خاردار — اصابت فلزی
}
# گین پخش هر جلوه — قانون: صدای آرشان همیشه ضعیف‌تر از آرش (دستور دائمی کاربر)
# v0.3.4 — متعادل‌سازی: برجک‌های پس‌زمینه‌ای ≤ ۰٫۸؛ انفجار بم مین کمی بلندتر برای بازخورد
const GUN_GAIN := {
        "shootP": 1.0, "shootS": 1.0, "shootM": 0.9,
        "shootA": 0.7,            # آرشان — همیشه کم‌صداتر از آرش
        "turShot": 0.75,          # برجک پس‌زمینه‌ای — نباید از سلاح بازیکن بلندتر باشد
        "sniperShot": 0.95,
        "frostShot": 0.8, "zap": 0.75, "missileShot": 0.85,
        "missileBoom": 0.9, "flameShot": 0.6,
        "mineBoom": 1.0, "bladeHit": 0.7,
}
var _file_sfx_cache := {}            # مسیر فایل → AudioStream (کش مشترک)

## رندر/کش هر جلوه — اولویت: فایل واقعی (GUN_SFX/FX_SFX — واریانت تصادفی)؛ نبود → رندر برنامه‌ای (AudioStreamWAV)
func _sfx(name: String) -> AudioStream:
        if _sfx_cache.has(name):
                return _sfx_cache[name]
        var table: Array = []
        if GUN_SFX.has(name):
                table = GUN_SFX[name]
        elif FX_SFX.has(name):
                table = FX_SFX[name]
        if not table.is_empty():
                # واریانت‌های موجود — انتخاب تصادفی (تنوع کنترل‌شده)
                var avail: Array = []
                for xp0 in table:
                        if ResourceLoader.exists(xp0) or FileAccess.file_exists(xp0):
                                avail.append(xp0)
                if not avail.is_empty():
                        var xp: String = avail[randi() % avail.size()]
                        if _file_sfx_cache.has(xp):
                                _sfx_cache[name] = _file_sfx_cache[xp]
                                return _sfx_cache[name]
                        var xs: AudioStream = load(xp)
                        if xs != null:
                                _file_sfx_cache[xp] = xs
                                _sfx_cache[name] = xs
                                return xs
                        push_warning("[AudioSys] فایل شلیک باز نشد — رندر برنامه‌ای: " + xp)
        var layers: Array = []
        match name:
                "click":
                        layers.append(_render_osc("square", 1300, 850, 0.05, 0.07))
                "shootP":
                        layers.append(_render_noise(0.09, 0.20, "highpass", 700))
                        layers.append(_render_osc("square", 230, 70, 0.08, 0.11))
                "shootS":
                        layers.append(_render_noise(0.22, 0.32, "lowpass", 1300))
                        layers.append(_render_osc("sine", 105, 36, 0.24, 0.28))
                "shootM":
                        layers.append(_render_noise(0.05, 0.13, "bandpass", 1700, 1.1))
                        layers.append(_render_osc("square", 300, 110, 0.05, 0.06))
                "hit":
                        layers.append(_render_osc("square", 165, 90, 0.06, 0.09))
                "crit":
                        layers.append(_render_osc("triangle", 1500, 2050, 0.07, 0.10))
                        layers.append(_render_osc("triangle", 2050, 2650, 0.09, 0.08, 0.0, 0.012, 0.05))
                "death":
                        layers.append(_render_osc("sawtooth", 180, 42, 0.30, 0.14))
                        layers.append(_render_noise(0.22, 0.12, "lowpass", 650))
                "coin":
                        layers.append(_render_osc("sine", 920, 0, 0.07, 0.12))
                        layers.append(_render_osc("sine", 1360, 0, 0.15, 0.12, 0.0, 0.012, 0.07))
                "towerHit":
                        layers.append(_render_osc("sine", 78, 40, 0.20, 0.32))
                        layers.append(_render_noise(0.16, 0.20, "lowpass", 260))
                "buy":
                        layers.append(_render_osc("triangle", 520, 760, 0.09, 0.15))
                        layers.append(_render_osc("triangle", 760, 1140, 0.14, 0.15, 0.0, 0.012, 0.09))
                "deny":
                        layers.append(_render_osc("square", 130, 0, 0.09, 0.11))
                        layers.append(_render_osc("square", 96, 0, 0.15, 0.11, 0.0, 0.012, 0.10))
                "wave":
                        layers.append(_render_osc("sawtooth", 196, 0, 0.15, 0.11))
                        layers.append(_render_osc("sawtooth", 262, 0, 0.20, 0.11, 0.0, 0.012, 0.16))
                "clear":
                        for i in range(3):
                                layers.append(_render_osc("triangle", [440.0, 554.0, 659.0][i], 0, 0.16, 0.11, 0.0, 0.012, i * 0.09))
                "gameover":
                        for i in range(4):
                                layers.append(_render_osc("triangle", [330.0, 262.0, 196.0, 131.0][i], 0, 0.34, 0.15, 0.0, 0.012, i * 0.22))
                "victory":
                        var vf := [523.0, 659.0, 784.0, 1047.0, 784.0, 1047.0]
                        for i in range(6):
                                layers.append(_render_osc("triangle", vf[i], 0, 0.20, 0.14, 0.0, 0.012, i * 0.13))
                "trap":
                        layers.append(_render_osc("square", 420, 110, 0.06, 0.07))
                "roar":
                        layers.append(_render_osc("sawtooth", 72, 30, 0.90, 0.26))
                        layers.append(_render_noise(0.80, 0.18, "lowpass", 300))
                "bossDie":
                        layers.append(_render_osc("sawtooth", 160, 24, 1.10, 0.24))
                "thunder":
                        layers.append(_render_noise(1.8, 0.24, "lowpass", 110, 0.4, 0.12))
                        layers.append(_render_osc("sine", 52, 30, 1.6, 0.18, 0.0, 0.05))
                "power":
                        var pf := [620.0, 830.0, 1240.0]
                        for i in range(3):
                                layers.append(_render_osc("triangle", pf[i], 0, 0.12, 0.12, 0.0, 0.012, i * 0.06))
                "freeze":
                        layers.append(_render_noise(0.5, 0.10, "highpass", 4000))
                        layers.append(_render_osc("sine", 1800, 600, 0.5, 0.08))
                "heartbeat":
                        layers.append(_render_osc("sine", 64, 40, 0.12, 0.22))
                        layers.append(_render_osc("sine", 58, 36, 0.14, 0.18, 0.0, 0.012, 0.18))
                "slowmo":
                        layers.append(_render_osc("sawtooth", 400, 60, 0.5, 0.10))
                "morning":
                        var mf := [1500.0, 1820.0, 1500.0, 2050.0]
                        for i in range(4):
                                layers.append(_render_osc("sine", mf[i], mf[i] * 1.18, 0.13, 0.09, 0.0, 0.012, i * 0.15))
                "dusk":
                        layers.append(_render_osc("sawtooth", 160, 55, 0.9, 0.12))
                        layers.append(_render_osc("sine", 240, 115, 1.0, 0.07, 0.0, 0.012, 0.12))
                "turShot":
                        layers.append(_render_noise(0.06, 0.10, "bandpass", 1500, 1.0))
                        layers.append(_render_osc("square", 210, 90, 0.05, 0.05))
                "sniperShot":
                        layers.append(_render_noise(0.30, 0.26, "lowpass", 900))
                        layers.append(_render_osc("sine", 150, 40, 0.32, 0.24))
                        layers.append(_render_osc("triangle", 620, 190, 0.30, 0.06, 0.0, 0.012, 0.14))
                "frostShot":
                        layers.append(_render_osc("sine", 1600, 520, 0.22, 0.07))
                        layers.append(_render_noise(0.14, 0.05, "highpass", 5000))
                "zap":
                        layers.append(_render_osc("sawtooth", 2400, 300, 0.10, 0.09))
                        layers.append(_render_noise(0.10, 0.06, "highpass", 3000))
                "missileShot":
                        layers.append(_render_noise(0.4, 0.16, "lowpass", 700))
                        layers.append(_render_osc("sawtooth", 320, 640, 0.35, 0.07))
                "missileBoom":
                        layers.append(_render_noise(0.5, 0.24, "lowpass", 200))
                        layers.append(_render_osc("sine", 90, 34, 0.5, 0.22))
                "flameShot":
                        layers.append(_render_noise(0.12, 0.06, "bandpass", 900, 0.8))
                "placeT":
                        layers.append(_render_osc("sine", 130, 55, 0.14, 0.22))
                        layers.append(_render_noise(0.12, 0.14, "lowpass", 320))
                "peddler":
                        # ورود فروشنده — چرخ زنجیر + بِل خفیف (هم‌روح مرجع SFX.peddler)
                        layers.append(_render_osc("triangle", 320, 500, 0.16, 0.10))
                        layers.append(_render_osc("triangle", 500, 380, 0.20, 0.09, 0.0, 0.012, 0.14))
                "scam":
                        layers.append(_render_osc("sawtooth", 220, 90, 0.35, 0.16))
                        layers.append(_render_noise(0.3, 0.10, "bandpass", 500, 1.2))
                "csRumble":
                        layers.append(_render_noise(1.4, 0.30, "lowpass", 90, 0.35, 0.10))
                        layers.append(_render_osc("sine", 44, 28, 1.3, 0.22, 0.0, 0.08))
                "csCrack":
                        layers.append(_render_noise(0.35, 0.30, "lowpass", 800, 0.5, 0.008))
                        layers.append(_render_osc("sine", 120, 45, 0.3, 0.2))
                "csBoom":
                        layers.append(_render_noise(0.6, 0.34, "lowpass", 150, 0.4, 0.01))
                        layers.append(_render_osc("sine", 62, 24, 0.6, 0.3))
                "csLand":
                        layers.append(_render_osc("sine", 70, 30, 0.5, 0.34))
                        layers.append(_render_noise(0.5, 0.30, "lowpass", 180, 0.6, 0.01))
                "csWhoosh":
                        layers.append(_render_noise(0.5, 0.16, "bandpass", 900, 0.7, 0.15))
                "csGift":
                        layers.append(_render_osc("triangle", 660, 990, 0.12, 0.13))
                        layers.append(_render_osc("triangle", 990, 1320, 0.16, 0.12, 0.0, 0.012, 0.1))
                "alarm":
                        layers.append(_render_osc("square", 720, 720, 0.28, 0.10))
                        layers.append(_render_osc("square", 880, 880, 0.28, 0.10, 0.0, 0.012, 0.3))
                "defeatSting":
                        layers.append(_render_noise(1.6, 0.34, "lowpass", 95, 0.35))
                        var df := [392.0, 311.0, 262.0, 196.0, 147.0]
                        for i in range(5):
                                layers.append(_render_osc("triangle", df[i], 0, 0.5, 0.16, 0.0, 0.012, i * 0.22))
                        layers.append(_render_osc("sine", 72, 36, 1.5, 0.22, 0.0, 0.012, 0.9))
                _:
                        layers.append(_render_osc("sine", 880, 0, 0.05, 0.05))
        var w := _wav_from(_mix(layers))
        _sfx_cache[name] = w
        return w

## پخش یک جلوه از استخر (۱۰ صدا هم‌زمان) — گین تفنگ‌محور × ولوم صدازننده
func play(name: String, vol := 1.0) -> void:
        if _pool.is_empty():
                return
        vol *= float(GUN_GAIN.get(name, 1.0))
        for p in _pool:
                if not p.playing:
                        p.stream = _sfx(name)
                        p.volume_db = linear_to_db(maxf(0.05, vol))
                        p.pitch_scale = randf_range(0.97, 1.03)
                        p.play()
                        return
        var p0: AudioStreamPlayer = _pool[0]
        p0.stream = _sfx(name)
        p0.play()

# ---------- دروازه‌های گیت مرجع (sfxGate) ----------
var _gates := {}

func gated(name: String, ms: int, vol := 1.0) -> void:
        var now := Time.get_ticks_msec()
        if int(_gates.get(name, -999999)) + ms > now:
                return
        _gates[name] = now
        play(name, vol)

# ---------- میانبرهای مرجع ----------
func click() -> void: play("click")
func shoot_pistol() -> void: play("shootP")
func shoot_shotgun() -> void: play("shootS")
func shoot_mg() -> void: play("shootM")
func shoot_arshan() -> void: play("shootA")   # v0.3.3 — صدای اختصاصی اهرمی آرشان
func hit() -> void: gated("hit", 60)
func crit() -> void: gated("crit", 60)
func death() -> void: gated("death", 70)
func coin() -> void: gated("coin", 70)
func tower_hit() -> void: gated("towerHit", 90)
func buy() -> void: play("buy")
func deny() -> void: play("deny")
func wave_start() -> void: play("wave")
func clear_wave() -> void: play("clear")
func gameover() -> void: play("gameover")
func victory() -> void: play("victory")
func trap() -> void: gated("trap", 200)
func roar() -> void: play("roar")
func thunder() -> void: gated("thunder", 800)
func power() -> void: play("power")
func freeze() -> void: play("freeze")
func heartbeat() -> void: play("heartbeat")
func slowmo() -> void: play("slowmo")
func morning() -> void: play("morning")
func dusk() -> void: play("dusk")
func tur_shot() -> void: gated("turShot", 110)
func sniper_shot() -> void: gated("sniperShot", 300)
func frost_shot() -> void: gated("frostShot", 150)
func zap() -> void: gated("zap", 120)
func missile_shot() -> void: gated("missileShot", 250)
func missile_boom() -> void: gated("missileBoom", 90)
func flame_shot() -> void: gated("flameShot", 70)
func place_t() -> void: play("placeT")
func peddler() -> void: play("peddler")
func mine_boom() -> void: play("mineBoom")       # v0.3.4 — مین
func blade_hit() -> void: gated("bladeHit", 120)  # v0.3.4 — تیغ خاردار

## کمبو صعودی — SFX.combo(n) مرجع: f = 420 × ۱٫۱۴^min(n,18)
func combo(n: int) -> void:
        var m := mini(n, 18)
        var key := "combo_%d" % m
        if not _sfx_cache.has(key):
                var f := 420.0 * pow(1.14, float(m))
                _sfx_cache[key] = _wav_from(_mix([
                        _render_osc("triangle", f, 0, 0.09, 0.12),
                        _render_osc("triangle", f * 1.5, 0, 0.14, 0.10, 0.0, 0.012, 0.07)]))
        play(key)

func scam() -> void: play("scam")
func alarm() -> void: play("alarm")
func cs_rumble() -> void: play("csRumble")
func cs_crack() -> void: play("csCrack")
func cs_land() -> void: play("csLand")
func cs_whoosh() -> void: play("csWhoosh")
func cs_gift() -> void: play("csGift")
func defeat_sting() -> void: play("defeatSting")

# ============================================================ موسیقی (MUSIC مرجع)
## قطعهٔ ۶۴گامی → رندر کامل حلقه به‌صورت AudioStreamWAV لوپ‌دار
const TRACKS := {
        "menu": {
                "bpm": 72.0, "vol": 0.9,
                "chords": [[57, 60, 64], [53, 57, 60], [60, 64, 67], [55, 59, 62]],
                "roots": [45, 41, 48, 43],
                "bassPat": [[0, 0, 6], [8, 0, 4], [12, 7, 3]],
                "drums": {"kick": [0, 8], "hat": [4, 12], "snare": []},
                "mel": [[0, 0, 69, 4, 0.10], [0, 6, 72, 3, 0.09], [0, 12, 71, 4, 0.08],
                        [1, 0, 72, 4, 0.10], [1, 4, 69, 3, 0.09], [1, 10, 65, 5, 0.08],
                        [2, 0, 67, 4, 0.10], [2, 4, 64, 3, 0.09], [2, 10, 72, 5, 0.08],
                        [3, 0, 71, 4, 0.10], [3, 6, 67, 3, 0.08], [3, 12, 62, 4, 0.07]],
                "padVol": 0.035, "arp": [],
        },
        "day": {
                "bpm": 96.0, "vol": 1.0,
                "chords": [[60, 64, 67], [55, 59, 62], [57, 60, 64], [53, 57, 60]],
                "roots": [48, 43, 45, 41],
                "bassPat": [[0, 0, 4], [6, 0, 2], [8, 7, 4], [14, 12, 2]],
                "drums": {"kick": [0], "hat": [2, 6, 10, 14], "snare": []},
                "mel": [[0, 0, 72, 3, 0.08], [0, 4, 76, 3, 0.07], [0, 8, 79, 4, 0.08],
                        [1, 2, 74, 3, 0.07], [1, 8, 71, 4, 0.08],
                        [2, 0, 72, 3, 0.08], [2, 6, 69, 3, 0.07], [2, 10, 76, 4, 0.08],
                        [3, 0, 77, 4, 0.09], [3, 8, 72, 6, 0.07]],
                "padVol": 0.028, "arp": [0, 2, 4, 6, 8, 10, 12, 14],
        },
        "night": {
                "bpm": 128.0, "vol": 1.0,
                "chords": [[62, 65, 69], [58, 62, 65], [57, 60, 65], [60, 64, 67]],
                "roots": [38, 34, 41, 36],
                "bassPat": [[0, 0, 2], [2, 12, 1], [4, 0, 2], [6, 12, 1], [8, 0, 2], [10, 7, 1], [12, 0, 2], [14, 12, 2]],
                "drums": {"kick": [0, 4, 8, 12], "hat": [2, 6, 10, 14], "snare": [4, 12]},
                "mel": [[2, 0, 74, 3, 0.09], [2, 3, 72, 2, 0.08], [2, 6, 70, 2, 0.08], [2, 10, 69, 4, 0.09],
                        [3, 0, 67, 3, 0.08], [3, 4, 72, 3, 0.08], [3, 10, 74, 4, 0.09]],
                "padVol": 0.03, "arp": [0, 2, 4, 6, 8, 10, 12, 14],
        },
        "victory": {
                "bpm": 110.0, "vol": 1.0,
                "chords": [[60, 64, 67], [65, 69, 72], [55, 59, 62], [60, 64, 67]],
                "roots": [48, 53, 43, 48],
                "bassPat": [[0, 0, 4], [4, 7, 2], [8, 0, 4], [12, 12, 4]],
                "drums": {"kick": [0, 8], "hat": [2, 6, 10, 14], "snare": [4, 12]},
                "mel": [[0, 0, 72, 4, 0.11], [0, 4, 76, 3, 0.10], [0, 8, 79, 6, 0.11],
                        [1, 0, 77, 4, 0.10], [1, 6, 81, 4, 0.10],
                        [2, 0, 79, 4, 0.10], [2, 4, 74, 3, 0.09], [2, 8, 71, 4, 0.09],
                        [3, 0, 72, 8, 0.12]],
                "padVol": 0.04, "arp": [0, 2, 4, 6, 8, 10, 12, 14],
        },
}

func _render_track(tname: String) -> AudioStreamWAV:
        if _track_cache.has(tname):
                return _track_cache[tname]
        var T: Dictionary = TRACKS[tname]
        var bpm := float(T.bpm)
        var spb := 60.0 / bpm / 4.0                       # طول یک گام ۱۶م
        var loop_len := spb * 64.0
        var layers: Array = []
        # پد + بیس + درام + آرپژ + ملودی مثل _tick مرجع
        for bar in range(4):
                var t0 := bar * 16 * spb
                var chord: Array = T.chords[bar]
                # پد ابتدای میزان (سازِ دوسویهٔ detuned + lowpass)
                for m in chord:
                        layers.append(_render_osc("sawtooth", midi_hz(float(m) - 0.05), 0, spb * 16 * 0.98, float(T.padVol), 850.0, spb * 16 * 0.3, t0))
                        layers.append(_render_osc("sawtooth", midi_hz(float(m) + 0.05), 0, spb * 16 * 0.98, float(T.padVol) * 0.8, 900.0, spb * 16 * 0.32, t0))
                for bp in T.bassPat:
                        var gs := int(bp[0])
                        if gs >= 16:
                                continue
                        var tt := t0 + gs * spb
                        var mm := float(T.roots[bar]) + float(bp[1])
                        var ln := spb * float(bp[2]) * 0.95
                        layers.append(_render_osc("sawtooth", midi_hz(mm), 0, ln, 0.16, 300.0, 0.008, tt))
                        layers.append(_render_osc("sine", midi_hz(mm), 0, ln, 0.096, 0.0, 0.008, tt))
                var drums: Dictionary = T.drums
                for st in range(16):
                        var ts := t0 + st * spb
                        if drums.kick.has(st):
                                layers.append(_kick(ts, 0.5))
                        if drums.snare.has(st):
                                layers.append(_render_noise(0.13, 0.2, "highpass", 1500.0, 0.8, 0.005, ts))
                                layers.append(_render_osc("triangle", 190, 0, 0.07, 0.1, 0.0, 0.005, ts))
                        if drums.hat.has(st):
                                var hv := 0.05 if st % 4 != 0 else 0.08
                                layers.append(_render_noise(0.03, hv, "highpass", 8000.0, 0.8, 0.003, ts))
                        var arp: Array = T.arp
                        if not arp.is_empty() and arp.has(st):
                                var an: int = chord[int((st / 2.0 + bar)) % chord.size()] + 12
                                layers.append(_render_osc("square", midi_hz(float(an)), 0, spb * 1.8, 0.045, 3200.0, 0.008, ts))
                for mel in T.mel:
                        if int(mel[0]) == bar:
                                var mt := t0 + int(mel[1]) * spb
                                var mlen := spb * float(mel[3])
                                var mvol := float(mel[4])
                                var note := float(mel[2])
                                layers.append(_render_osc("triangle", midi_hz(note), 0, mlen, mvol, 2600.0, 0.006, mt))
                                layers.append(_render_osc("sine", midi_hz(note) * 2.0, 0, mlen * 0.6, mvol * 0.3, 4000.0, 0.006, mt))
        # حلقهٔ کامل: انتقال انتهای هر لایه به ابتدا برای بدون‌درز شدن
        var out := PackedFloat32Array()
        out.resize(int(loop_len * SR) + SR)
        for l in layers:
                var lay: PackedFloat32Array = l
                var n: int = lay.size()
                for i in range(n):
                        out[i] += lay[i]
        for i in range(out.size()):
                out[i] = clampf(out[i] * 0.9, -0.98, 0.98)
        var w := _wav_from(out)
        w.loop_mode = AudioStreamWAV.LOOP_FORWARD
        w.loop_begin = 0
        w.loop_end = int(loop_len * SR)
        _track_cache[tname] = w
        return w

func _kick(t: float, v: float) -> PackedFloat32Array:
        var n := int(0.25 * SR)
        var out := PackedFloat32Array()
        out.resize(n + int(t * SR))
        var phase := 0.0
        for i in range(n):
                var ts := float(i) / SR
                var f := maxf(40.0, 165.0 * pow(40.0 / 165.0, ts / 0.12))
                phase += TAU * f / SR
                out[int(t * SR) + i] = sin(phase) * maxf(0.0001, v * pow(0.0001 / maxf(v, 0.0002), ts / 0.22))
        return out

## تغییر قطعه با کراس‌فید نرم (set مرجع)
func music_set(name: String) -> void:
        if _music_track == name:
                return
        _music_track = name
        for tw in _music_tweens:
                if tw != null and tw.is_valid():
                        tw.kill()
        _music_tweens = []
        if name == "" or not TRACKS.has(name):
                _music_b.stop()
                var twf := create_tween()
                twf.tween_property(_music_a, "volume_db", -40.0, 1.1)
                twf.tween_callback(_music_a.stop)
                _music_tweens.append(twf)
                return
        var stream := _render_track(name)
        # Player فعلی را fade-out و Player دیگر را fade-in
        var from := _music_a if _music_b.stream == null or not _music_b.playing else _music_b
        var to := _music_b if from == _music_a else _music_a
        if from.playing:
                var t1 := create_tween()
                t1.tween_property(from, "volume_db", -40.0, 1.0)
                t1.tween_callback(from.stop)
                _music_tweens.append(t1)
        to.stream = stream
        to.volume_db = -40.0
        to.play()
        var t2 := create_tween()
        t2.tween_property(to, "volume_db", linear_to_db(0.9 * float(TRACKS[name].vol)), 1.5)
        _music_tweens.append(t2)

func music_stop() -> void:
        music_set("")

## موسیقی حین گفتار آرام شود (duck مرجع)
func music_duck(level := 0.35) -> void:
        if _duck_tw != null and _duck_tw.is_valid():
                _duck_tw.kill()
        _duck_tw = create_tween().set_parallel(true)
        _duck_tw.tween_property(_music_a, "volume_db", linear_to_db(0.9 * level), 0.3)
        _duck_tw.tween_property(_music_b, "volume_db", linear_to_db(0.9 * level), 0.3)

func music_unduck() -> void:
        if _duck_tw != null and _duck_tw.is_valid():
                _duck_tw.kill()
        var target := 0.9
        if _music_track != "" and TRACKS.has(_music_track):
                target = 0.9 * float(TRACKS[_music_track].vol)
        _duck_tw = create_tween().set_parallel(true)
        _duck_tw.tween_property(_music_a, "volume_db", linear_to_db(target), 0.5)
        _duck_tw.tween_property(_music_b, "volume_db", linear_to_db(target), 0.5)

func music_current() -> String:
        return _music_track

# ============================================================ گفتار دیالوگ داستانی (v0.4.4)
## پخش یک خط دیالوگ روی تنها پلیر اختصاصی — قبلی کامل قطع و تازه پخش می‌شود.
## بازگشت: مدت واقعی کلیپ (ثانیه)؛ فایل نبود → ۰٫۰ (صف از تخمین متن استفاده می‌کند)
func dialogue_play(path: String, gain := 1.0) -> float:
        dialogue_stop()
        if path == "":
                return 0.0
        var st: AudioStream = null
        if _dlg_cache.has(path):
                st = _dlg_cache[path]
        elif ResourceLoader.exists(path) or FileAccess.file_exists(path):
                st = load(path)
                if st != null:
                        _dlg_cache[path] = st
        if st == null:
                push_warning("[AudioSys] کلیپ دیالوگ نبود: " + path)
                return 0.0
        dialogue_voice_player.stream = st
        dialogue_voice_player.volume_db = linear_to_db(maxf(0.05, 0.6 * gain))
        dialogue_voice_player.play()
        music_duck(0.35)
        return st.get_length()

## قطع کامل صدای دیالوگ جاری (دکمهٔ بعدی/رد کردن — هیچ پس‌صدی باقی نمی‌ماند)
func dialogue_stop() -> void:
        if dialogue_voice_player != null and dialogue_voice_player.playing:
                dialogue_voice_player.stop()
        dialogue_voice_player.stream = null
        music_unduck()

func dialogue_playing() -> bool:
        return dialogue_voice_player != null and dialogue_voice_player.playing

func _on_dlg_finished() -> void:
        music_unduck()

# ============================================================ گفتار (VOICE مرجع)
## پخش یک خط: کلیپ اصلی اگر موجود، وگرنه بلیپ. خروجی: مدت (ثانیه)
func speak(text: String, who: String, key := "") -> float:
        voice_stop()
        if text.is_empty():
                return 0.0
        var muted: bool = not AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")) and false
        var pr: Dictionary = WHO_PROFILE.get(who, {"f": 320.0, "w": "triangle", "r": 1.0, "g": 1.0})
        if key != "" and VOICE_CLIPS.has(key):
                var path: String = VOICE_CLIPS[key]
                if ResourceLoader.exists(path):
                        var st: AudioStream = load(path)
                        if st != null:
                                _voice_key = key
                                _voice_p.stream = st
                                _voice_p.volume_db = linear_to_db(0.55 * float(pr.get("g", 1.0)))
                                _voice_p.play()
                                music_duck(0.35)
                                return st.get_length()
        # جایگزین بلیپ — مدت مثل مرجع: 0.65 + words*0.46/r
        var words := text.strip_edges().split(" ").size()
        return clampf(0.65 + words * (0.46 / float(pr.get("r", 1.0))), 1.1, 7.5)

func voice_playing() -> bool:
        return _voice_p != null and _voice_p.playing

func _on_voice_finished() -> void:
        _voice_key = ""
        music_unduck()

func voice_stop() -> void:
        if _voice_p != null and _voice_p.playing:
                _voice_p.stop()
        _voice_key = ""
        music_unduck()

## بلیپ یک هجا — با هر حرف تازهٔ زیرنویس صدا زده می‌شود (max ۱۵ در ثانیه)
func blip(who: String) -> void:
        var now := Time.get_ticks_msec()
        if now - _blip_gate < 64:
                return
        _blip_gate = now
        var pr: Dictionary = WHO_PROFILE.get(who, {"f": 320.0, "w": "triangle"})
        var f := float(pr.get("f", 320.0)) * randf_range(0.9, 1.14)
        var key := "blip_" + str(pr.get("w", "triangle"))
        if not _sfx_cache.has(key):
                _sfx_cache[key] = _wav_from(_render_osc(str(pr.get("w", "triangle")), f, f * 0.82, 0.05, 0.06))
        play(key)

# ============================================================ نویز زندهٔ رادیو
func radio_noise_set(openness: float) -> void:
        if _radio_noise.stream == null:
                var raw := PackedFloat32Array()
                raw.resize(SR * 2)
                for i in range(raw.size()):
                        raw[i] = randf_range(-1.0, 1.0)
                var f := _biquad(raw, "bandpass", 1400.0, 1.1)
                var w := _wav_from(f)
                w.loop_mode = AudioStreamWAV.LOOP_FORWARD
                w.loop_begin = 0
                w.loop_end = raw.size()
                _radio_noise.stream = w
        if not _radio_noise.playing:
                _radio_noise.volume_db = -60.0
                _radio_noise.play()
        var g := 0.05 + clampf(openness, 0.0, 1.0) * 0.11
        _radio_noise.volume_db = linear_to_db(g)

func radio_noise_stop() -> void:
        _radio_noise.stop()
