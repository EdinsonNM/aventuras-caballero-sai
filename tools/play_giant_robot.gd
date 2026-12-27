extends Node
## Para probar: abre el nivel 5 justo antes del Robot Gigante.
##   godot --path . res://tools/play_giant_robot.tscn


func _ready() -> void:
	GameManager.current_level = GameManager.LEVELS.find_custom(func(l): return l.scene.ends_with("level_05.tscn"))
	GameManager.level_flags.clear()
	GameManager.checkpoint_position = Vector2(337 * 16.0 + 8.0, -9 * 16.0 - 9.0)
	get_tree().change_scene_to_file.call_deferred(GameManager.LEVELS[GameManager.current_level].scene)
