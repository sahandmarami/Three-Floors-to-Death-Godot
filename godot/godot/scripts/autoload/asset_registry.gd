extends Node
## فاز صفر — آماده‌سازی مدیریت منابع: فقط شمارش و بررسی وجود فایل‌ها.
## هیچ دارایی‌ای در این فاز در گیم‌پلی بارگذاری یا استفاده نمی‌شود.

## اسکن‌ها در _ready انجام می‌شوند و نتایج فقط شمارش/مسیر است.
var images: PackedStringArray = PackedStringArray()
var audio: PackedStringArray = PackedStringArray()
var fonts_woff2: PackedStringArray = PackedStringArray()
var fonts_ttf: PackedStringArray = PackedStringArray()
var character_files: PackedStringArray = PackedStringArray()


func _ready() -> void:
	images = _scan(GameConfig.DIR_IMAGES, ["png"])
	audio = _scan(GameConfig.DIR_AUDIO, ["mp3"])
	fonts_woff2 = _scan(GameConfig.DIR_FONTS, ["woff2"])
	fonts_ttf = _scan(GameConfig.DIR_FONTS_TTF, ["ttf"])
	character_files = _scan(GameConfig.DIR_CHARACTERS, ["png"])
	print("[AssetRegistry] images=%d audio=%d woff2=%d ttf=%d character_sprites=%d" % [
		images.size(), audio.size(), fonts_woff2.size(), fonts_ttf.size(), character_files.size()
	])


func _scan(dir_path: String, exts: Array) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir_path)
	if d == null:
		push_warning("[AssetRegistry] پوشه پیدا نشد: %s" % dir_path)
		return out
	_walk(d, dir_path, exts, out)
	return out


func _walk(d: DirAccess, base: String, exts: Array, out: PackedStringArray) -> void:
	d.list_dir_begin()
	var n := d.get_next()
	while n != "":
		if n.begins_with("."):
			n = d.get_next()
			continue
		var full := base.path_join(n)
		if d.current_is_dir():
			var sub := DirAccess.open(full)
			if sub != null:
				_walk(sub, full, exts, out)
		elif n.get_extension().to_lower() in exts:
			out.append(full)
		n = d.get_next()
	d.list_dir_end()
