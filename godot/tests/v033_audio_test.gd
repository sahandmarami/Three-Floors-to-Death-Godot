extends Node
## v0.3.3 — آزمون شنیداری الگو-محور: فقط AudioSys — هر تفنگ هر ۲ ثانیه یک شلیک تمیز
## زمان‌های دقیق شلیک روی خط فیلم: ۱٫۰ / ۳٫۰ / ۵٫۰ / ۷٫۰ / ۹٫۰ / ۱۱٫۰ ثانیه
## اجرا: godot --path . --write-movie /tmp/v033_audition.avi --fixed-fps 30 --resolution 320x180 res://tests/v033_audio_test.tscn

const ORDER := ["shootP", "shootS", "shootM", "shootA", "turShot", "sniperShot"]

var au: AudioSys
var t := 0.0
var fired := {}

func _ready() -> void:
        print("[V033AUD] audition start")
        au = AudioSys.new()
        add_child(au)

func _process(dt: float) -> void:
        t += dt
        for i in range(ORDER.size()):
                var when := 1.0 + 2.0 * i
                if t >= when and not fired.has(ORDER[i]):
                        fired[ORDER[i]] = t
                        au.play(ORDER[i], 1.0)
                        var st: AudioStream = au._sfx(ORDER[i])
                        print("[V033AUD] %s @%.2fs stream=%s" % [ORDER[i], t, st.get_class()
                                + ":" + st.resource_path.get_file() if st.resource_path != "" else st.get_class()])
        if t > 14.0:
                print("[V033AUD] done ✓ fired=", JSON.stringify(fired))
                get_tree().quit()
