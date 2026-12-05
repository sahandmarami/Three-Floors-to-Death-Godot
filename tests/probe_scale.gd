extends Node
func _ready() -> void:
        var scene: PackedScene = load("res://scenes/main.tscn")
        var w: World = scene.instantiate()
        add_child(w)
        await get_tree().process_frame
        print("ARASH_SCALE=", TFTD.ARASH_SCALE)
        print("arshan.sprite.scale=", w.arshan.sprite.scale)
        print("player.sprite.scale=", w.player.sprite.scale)
        get_tree().quit(0)
