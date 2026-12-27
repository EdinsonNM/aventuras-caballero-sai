extends Node
## Para probar: abre el nivel 5 con el Robot Gigante ya vencido, camino del
## pueblo.
##   godot --path . res://tools/play_town_gate.tscn


func _ready() -> void:
	GameManager.current_level = GameManager.LEVELS.find_custom(func(l): return l.scene.ends_with("level_05.tscn"))
	GameManager.level_flags.clear()
	GameManager.checkpoint_position = Vector2(366 * 16.0 + 8.0, -9 * 16.0 - 9.0)
	var level: Node = load(GameManager.LEVELS[GameManager.current_level].scene).instantiate()
	level.get_node("ArenaRobot").free()
	level.get_node("FinDelNivel").locked = false
	await get_tree().process_frame
	get_tree().root.add_child(level)
	get_tree().current_scene = level
	queue_free()
