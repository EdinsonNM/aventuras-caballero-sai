extends Node
## Para probar: abre el nivel 6 justo antes del Tanque Gigante.
##   godot --path . res://tools/play_giant_tank.tscn


func _ready() -> void:
	GameManager.current_level = GameManager.LEVELS.find_custom(func(l): return l.scene.ends_with("level_06.tscn"))
	GameManager.level_flags.clear()
	GameManager.checkpoint_position = Vector2(409 * 16.0 + 8.0, -9.0)
	get_tree().change_scene_to_file.call_deferred(GameManager.LEVELS[GameManager.current_level].scene)
