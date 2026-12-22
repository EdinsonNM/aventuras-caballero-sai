extends Node
## Suelta a Sai un poco antes de cada checkpoint, poción y del fragmento,
## camina (saltando si hace falta) y comprueba que aterriza y los activa.
##   godot --headless --path . res://tools/tests/checkpoint_test.tscn

var fails := 0
var sai: CharacterBody2D


func _ready() -> void:
	var level: Node2D = load("res://scenes/levels/level_01.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	sai = level.get_node("sai")
	var targets := ["Checkpoint1", "Checkpoint2"]
	for p in level.get_node("Pociones").get_children():
		targets.append("Pociones/" + p.name)
	targets.append("Fragment")
	_check(targets.size() == 7, "4 pociones en el nivel")
	for n: String in targets:
		var target: Node2D = level.get_node(NodePath(n))
		var is_potion: bool = n.begins_with("Pociones")
		if is_potion:
			GameManager.reset_health()
			GameManager.damage(1)
		var landed := await _drop_near(target)
		var ok := await _reach(target, n)
		var extra := ""
		if is_potion:
			ok = ok and GameManager.health == GameManager.MAX_HEALTH
			extra = " corazones=%d" % GameManager.health
		_check(landed and ok, "%s en suelo alcanzable y se activa (%s)%s [aterriza=%s llega=%s sai=%s]" % [n, target.global_position, extra, landed, ok, sai.global_position])
	# Solo con el máximo de corazones extra la poción no se gasta.
	GameManager.reset_health()
	GameManager.heal(GameManager.HEALTH_CAP)
	var spare: Node2D = POTION.instantiate()
	level.add_child(spare)
	spare.global_position = sai.global_position
	await get_tree().create_timer(0.2).timeout
	_check(not spare.taken, "con %d corazones la poción se queda" % GameManager.HEALTH_CAP)
	print("RESULTADO: ", "OK" if fails == 0 else "%d fallos" % fails)
	get_tree().quit(fails)


const POTION := preload("res://scenes/health_potion.tscn")


func _drop_near(target: Node2D) -> bool:
	sai.velocity = Vector2.ZERO
	sai.global_position = target.global_position + Vector2(-48, -24)
	for i in 60:
		await get_tree().physics_frame
		if sai.is_on_floor():
			return absf(sai.global_position.y - target.global_position.y) < 40.0
	return false


func _reach(target: Node2D, n: String) -> bool:
	# Camina a la derecha; salta solo si se queda atascado contra un escalón.
	Input.action_press("move_right")
	var ok := false
	var last_x := sai.global_position.x
	for i in 300:
		if i % 10 == 0:
			Input.action_release("jump")
		elif i % 10 == 2:
			if sai.is_on_floor() and sai.global_position.x - last_x < 2.0 and i > 2:
				Input.action_press("jump")
			last_x = sai.global_position.x
		await get_tree().physics_frame
		ok = _done(target, n)
		if ok:
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	return ok


func _done(target: Node, n: String) -> bool:
	if not is_instance_valid(target):
		return true
	if n.begins_with("Checkpoint"):
		return target.active
	return target.taken


func _check(ok: bool, what: String) -> void:
	print(("OK    " if ok else "FALLO ") + what)
	if not ok:
		fails += 1
