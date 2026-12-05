extends Node
## سنجش FPS واقعی رندر — منو، پخش ویدیو، شب اول
var world: World
var t := 0.0
var frames := 0
var phase := "menu"
var fps_menu := 0.0
var fps_video := 0.0
var fps_night := 0.0
var _phase_t0 := 0.0

func _ready() -> void:
        var scene: PackedScene = load("res://scenes/main.tscn")
        world = scene.instantiate()
        add_child(world)
        await get_tree().process_frame
        await get_tree().process_frame

func _process(dt: float) -> void:
        t += dt
        frames += 1
        if phase == "menu" and t > 4.0:
                fps_menu = frames / (t - _phase_t0)
                frames = 0; _phase_t0 = t; phase = "video"
                Economy.delete_save()
                world.start_game()
        elif phase == "video" and t > 10.0:
                fps_video = frames / (t - _phase_t0)
                frames = 0; _phase_t0 = t; phase = "night"
                world.video_player._finish_now(true)
        elif phase == "night" and t > 22.0:
                fps_night = frames / (t - _phase_t0)
                print("PERF: menu=%.1f fps | video=%.1f fps | night1=%.1f fps" % [fps_menu, fps_video, fps_night])
                print("PERF-DONE")
                get_tree().quit(0)
