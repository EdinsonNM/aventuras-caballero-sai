extends Node
## Capturas de los jefes hablando al empezar la pelea.
##   godot --path . --resolution 1280x720 res://tools/tests/capture_boss_talk.tscn

const OUT := "res://docs/screenshots/"


func _ready() -> void:
	for lv in [1, 2]:
		GameManager.current_level = lv
		GameManager.checkpoint_position = null
		var level: Node2D = load(GameManager.LEVELS[lv].scene).instantiate()
		add_child(level)
		await get_tree().create_timer(0.5).timeout
		var arena: Node = null
		for n in level.get_children():
			if n.has_method("start_fight"):
				arena = n
		var sai: CharacterBody2D = level.get_node("sai")
		sai.global_position = arena.boss.global_position + Vector2(-95.0 if lv == 1 else -150.0, -14)
		await get_tree().create_timer(0.8).timeout
		arena.start_fight()
		await get_tree().create_timer(2.4).timeout
		var name := "dialogo_ent.png" if lv == 1 else "dialogo_golem.png"
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name))
		print("captura ", name)
		level.free()
		for d in get_tree().get_nodes_in_group("dialogo_jefe"):
			d.free()
	get_tree().quit()
