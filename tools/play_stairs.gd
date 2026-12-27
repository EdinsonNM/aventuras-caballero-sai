extends Node
## Para probar: abre el nivel 6 con el Tanque Gigante ya vencido, junto a las
## escaleras que suben al nivel 7.
##   godot --path . res://tools/play_stairs.tscn


func _ready() -> void:
	GameManager.current_level = GameManager.LEVELS.find_custom(func(l): return l.scene.ends_with("level_06.tscn"))
	GameManager.level_flags.clear()
	GameManager.checkpoint_position = Vector2(436 * 16.0 + 8.0, -9.0)
	var level: Node = load(GameManager.LEVELS[GameManager.current_level].scene).instantiate()
	level.get_node("ArenaTanque").free()
	level.get_node("FinDelNivel").locked = false
	await get_tree().process_frame
	get_tree().root.add_child(level)
	get_tree().current_scene = level
	queue_free()
