extends Node
## پروب بصری v0.2.5 — شات‌های تمیز برای تصاویر Release
var world: World
var dir := "/tmp/v025_shots2"

func _shot(nm: String) -> void:
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        img.save_png("%s/%s.png" % [dir, nm])
        print("[probe] shot ", nm)

func _ready() -> void:
        DirAccess.make_dir_recursive_absolute(dir)
        var scene: PackedScene = load("res://scenes/main.tscn")
        world = scene.instantiate()
        add_child(world)
        await get_tree().process_frame
        await get_tree().process_frame
        await get_tree().create_timer(1.5).timeout
        await _shot("v025_menu_video_bg")
        Economy.delete_save()
        world.start_game()
        await get_tree().create_timer(2.5).timeout
        await _shot("v025_intro_video")
        world.video_player._finish_now(true)
        await get_tree().create_timer(1.2).timeout
        await _shot("v025_night1_after_skip")
        world.mode = "playing"
        world.dayness = 1.0
        world.day_target = 1.0
        var z1: Zombie = world.spawn_zombie("normal")
        z1.position = Vector2(250, TFTD.GROUND_Y)
        var z2: Zombie = world.spawn_zombie("fast")
        z2.position = Vector2(700, TFTD.GROUND_Y - 9)
        var z3: Zombie = world.spawn_zombie("tank")
        z3.position = Vector2(120, TFTD.GROUND_Y)
        await get_tree().create_timer(2.2).timeout
        await _shot("v025_roof_twin_defense")
        world.shop.open_panel("up")
        await get_tree().create_timer(0.7).timeout
        await _shot("v025_shop_compact")
        world.shop._on_close()
        world.bp_ui.open_panel()
        await get_tree().create_timer(0.7).timeout
        await _shot("v025_backpack_compact")
        world.bp_ui.close_panel()
        print("[probe] done")
        get_tree().quit(0)
