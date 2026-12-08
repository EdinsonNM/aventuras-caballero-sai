extends Node
## Prueba rápida: carga el nivel 1, deja correr la física y comprueba que los
## enemigos siguen sobre el suelo, y que Sai puede golpear, hacer dash y
## recibir daño.  godot --headless --path . res://tools/tests/level_smoke_test.tscn

var level: Node
var start := {}
var fails := 0


func _ready() -> void:
	level = load("res://scenes/levels/level_01.tscn").instantiate()
	add_child(level)
	# Las casas atacadas despejan a los enemigos sueltos de su alrededor al
	# empezar: se cuentan los que quedan después de eso.
	await get_tree().process_frame
	await get_tree().physics_frame
	for e in get_tree().get_nodes_in_group("enemigos"):
		start[e] = e.global_position
	await get_tree().create_timer(4.0).timeout
	var fallen := 0
	for e in start:
		if not is_instance_valid(e):
			print("FALLO enemigo desaparecido")
			fallen += 1
			continue
		var d: Vector2 = e.global_position - start[e]
		if e.global_position.y > 480.0 or absf(d.y) > 40.0:
			print("FALLO %s se movió %s" % [e.name, d])
			fallen += 1
	_check(fallen == 0, "enemigos estables (%d)" % start.size())

	# Combate: poner a Sai junto a un slime verde y atacar.
	var sai: CharacterBody2D = level.get_node("sai")
	var target: Node2D = null
	for e in start:
		if is_instance_valid(e) and e.name.begins_with("slime_green"):
			target = e
			break
	sai.global_position = target.global_position + Vector2(-14, -2)
	sai.facing = 1
	target.set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_press("attack")
	await get_tree().physics_frame
	Input.action_release("attack")
	await get_tree().create_timer(0.4).timeout
	_check(not is_instance_valid(target) or target.dead, "ataque mata al slime")

	# Daño: Sai pierde un corazón, no la vida.
	var hp := GameManager.health
	sai.take_hit(1, sai.global_position + Vector2(10, 0))
	_check(GameManager.health == hp - 1 and GameManager.lives == 3, "daño quita 1 corazón")
	await get_tree().create_timer(0.5).timeout
	sai.take_hit(1, sai.global_position)
	_check(GameManager.health == hp - 1, "invencible tras el golpe")

	# Dash.
	await get_tree().create_timer(1.3).timeout
	var x0 := sai.global_position.x
	Input.action_press("dash")
	await get_tree().physics_frame
	Input.action_release("dash")
	await get_tree().create_timer(0.2).timeout
	_check(absf(sai.global_position.x - x0) > 20.0, "dash avanza (%d px)" % absf(sai.global_position.x - x0))
	print("RESULTADO: ", "OK" if fails == 0 else "%d fallos" % fails)
	get_tree().quit(fails)


func _check(ok: bool, what: String) -> void:
	print(("OK    " if ok else "FALLO ") + what)
	if not ok:
		fails += 1
