extends Node
## Para probar: abre el nivel 7 justo antes del Dragón Mecánico.
##   godot --path . res://tools/play_dragon.tscn


func _ready() -> void:
	GameManager.current_level = GameManager.LEVELS.find_custom(func(l): return l.scene.ends_with("level_07.tscn"))
	GameManager.level_flags.clear()
	GameManager.checkpoint_position = Vector2(5378, -52)
	get_tree().change_scene_to_file.call_deferred(GameManager.LEVELS[GameManager.current_level].scene)
