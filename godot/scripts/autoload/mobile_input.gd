extends Node
## فاز صفر — آماده‌سازی ورودی لمسی موبایل.
## فقط تشخیص ضربه (tap) به‌صورت سیگنال؛ هیچ اکشن گیم‌پلی تعریف/متصل نمی‌شود.
## توجه: emulate_touch_from_mouse در project.godot فعال است؛ بنابراین همین
## سیگنال در تست دسکتاپ هم با کلیک ماوس صادر می‌شود.

signal touch_tap(position: Vector2)

const MAX_TAP_DRAG := 24.0  # حداکثر جابه‌جایی مجاز برای اینکه ضربه حساب شود (پیکسل)

var _pressed := false
var _press_pos := Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_pressed = true
			_press_pos = event.position
		else:
			_pressed = false
			if event.position.distance_to(_press_pos) <= MAX_TAP_DRAG:
				touch_tap.emit(event.position)
