extends SceneTree
## پروب عرض RichTextLabel برای یافتن باگ مرکزچینی زیرنویس

func _init() -> void:
        var font: FontFile = load("res://assets/fonts/ttf/Vazirmatn-Bold.ttf")
        var rtl := RichTextLabel.new()
        rtl.bbcode_enabled = true
        rtl.scroll_active = false
        rtl.autowrap_mode = TextServer.AUTOWRAP_OFF
        rtl.fit_content = true
        rtl.text_direction = Control.TEXT_DIRECTION_RTL
        rtl.custom_minimum_size = Vector2(0, 24)
        rtl.add_theme_font_override("normal_font", font)
        rtl.add_theme_font_override("bold_font", font)
        rtl.add_theme_font_size_override("normal_font_size", 17)
        rtl.add_theme_font_size_override("bold_font_size", 17)
        root.add_child(rtl)
        var txt := "دیگه عادی نیست. ببین... اونا دیگه آدم نیستن."
        rtl.text = ""
        rtl.append_text("[color=#ffc98a]ارشان: [/color][color=#fdf7e3]" + txt + "[/color]")
        await process_frame
        await process_frame
        print("size.x=", rtl.size.x, " content_w=", rtl.get_content_width(), " content_h=", rtl.get_content_height())
        print("plain measure at 17: ", font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x)
        rtl.size.x = 776
        await process_frame
        print("after size set: content_w=", rtl.get_content_width())
        quit()
