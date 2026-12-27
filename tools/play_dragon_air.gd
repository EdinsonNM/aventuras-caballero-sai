extends Node
## Para probar: abre el nivel 7 y salta a la pelea en el aire del Dragón
## Mecánico en cuanto Sai entra en su azotea.
##   godot --path . res://tools/play_dragon_air.tscn


func _ready() -> void:
	GameManager.current_level = GameManager.LEVELS.find_custom(func(l): return l.scene.ends_with("level_07.tscn"))
	GameManager.level_flags.clear()
	GameManager.checkpoint_position = Vector2(5378, -52)
	var tree := get_tree()
	tree.change_scene_to_file.call_deferred(GameManager.LEVELS[GameManager.current_level].scene)
	# Sigue vivo fuera de la escena, también si Sai pierde y se vuelve a abrir.
	var watch := Timer.new()
	watch.wait_time = 0.2
	watch.autostart = true
	watch.timeout.connect(func():
		var scene := tree.current_scene
		var boss := scene.get_node_or_null("ArenaDragon/Dragon") if scene else null
		if boss and boss.form == 1 and boss.mode == boss.HOVER:
			boss.position = Vector2(boss._side_x(1), boss.STAND_Y)
			boss.form = 2
			for w in boss.wings:
				w.hide()
			boss.hit_head(999, Vector2.ZERO))
	tree.root.add_child.call_deferred(watch)
