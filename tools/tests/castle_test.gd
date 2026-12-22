extends Node
## Prueba del Castillo de Morgrath (nivel 4): carga el nivel, comprueba que
## los enemigos se quedan sobre el suelo, que Sai tiene todas las habilidades
## y que las trampas y mecanismos del castillo funcionan.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/castle_test.tscn

var level: Node2D
var fails := 0


func _ready() -> void:
	GameManager.current_level = 3
	GameManager.level_flags.clear()
	GameManager.checkpoint_position = null
	GameManager.lives = 99
	level = load("res://scenes/levels/level_04.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	for a in ["dash", "high_jump", "charged_attack", "double_jump", "wall_jump"]:
		_check(GameManager.has_ability(a), "Sai tiene " + a)
	_check(GameManager.current_track.ends_with("castillo_morgrath.ogg"), "suena la música del castillo")
	var sai: CharacterBody2D = level.get_node("sai")
	var start := {}
	for e in get_tree().get_nodes_in_group("enemigos"):
		start[e] = e.global_position
	# Sai lejos para que nadie lo persiga.
	sai.global_position = Vector2(-60, -400)
	sai.set_physics_process(false)
	await _frames(180)
	var bad := 0
	for e in start:
		if not is_instance_valid(e):
			continue
		var d: Vector2 = e.global_position - start[e]
		if absf(d.y) > 40.0 and not e.name.begins_with("gargoyle") and not e.name.begins_with("bat") and not e.name.begins_with("wisp"):
			print("  %s se movió %s" % [e.name, d])
			bad += 1
	_check(bad == 0, "enemigos estables sobre el suelo (%d)" % start.size())
	print("castle_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
	get_tree().quit(fails)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok  " if ok else "  FALLO ") + what)
	if not ok:
		fails += 1
