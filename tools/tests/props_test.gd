extends Node
## Cajas, piedras y barriles: el ataque rompe una caja y suelta monedas, el
## pisotón rompe una caja, y un barril explota, daña a un enemigo, rompe un
## bloque cercano y enciende otro barril.
##   godot --headless --path . res://tools/tests/props_test.tscn

var fails := 0
var level: Node2D
var sai: CharacterBody2D


func _ready() -> void:
	level = load("res://scenes/levels/level_01.tscn").instantiate()
	add_child(level)
	level.get_node("killZone").queue_free()
	await get_tree().physics_frame
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	sai = level.get_node("sai")
	var objs := level.get_node("Objetos")
	_check(objs.get_child_count() > 20, "hay objetos en el nivel (%d)" % objs.get_child_count())
	_check(get_tree().get_nodes_in_group("barriles").size() >= 4, "hay barriles")

	# 1. Ataque a una caja con monedas.
	var crate: Node2D = null
	for c in objs.get_children():
		if c.name.begins_with("crate") and c.drop == "coins":
			crate = c
			break
	var coins_before := _count_coins()
	sai.global_position = crate.global_position + Vector2(-18, -2)
	sai.velocity = Vector2.ZERO
	sai.facing = 1
	for i in 20:
		await get_tree().physics_frame
	Input.action_press("attack")
	await get_tree().physics_frame
	Input.action_release("attack")
	await get_tree().create_timer(0.6).timeout
	_check(not is_instance_valid(crate), "el ataque rompe la caja")
	_check(_count_coins() >= coins_before + 3, "la caja suelta 3 monedas")

	# 2. Pisotón sobre otra caja.
	var crate2: Node2D = null
	for c in objs.get_children():
		if c.name.begins_with("crate") and is_instance_valid(c):
			crate2 = c
			break
	sai.global_position = crate2.global_position + Vector2(0, -70)
	sai.velocity = Vector2.ZERO
	await get_tree().create_timer(0.8).timeout
	_check(not is_instance_valid(crate2), "el pisotón rompe la caja")

	# 3. Barril con enemigo, bloque de piedra y otro barril cerca.
	var barrel: Node2D = get_tree().get_nodes_in_group("barriles")[0]
	var p := barrel.global_position
	var enemy: Node2D = preload("res://scenes/enemies/skeleton.tscn").instantiate()
	level.add_child(enemy)
	enemy.global_position = p + Vector2(30, -2)
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	var stone: Node2D = preload("res://scenes/props/stone_block.tscn").instantiate()
	level.add_child(stone)
	stone.global_position = p + Vector2(-30, 0)
	var b2: Node2D = preload("res://scenes/props/barrel.tscn").instantiate()
	level.add_child(b2)
	b2.global_position = p + Vector2(0, -40)
	sai.global_position = p + Vector2(-200, -10)
	await get_tree().physics_frame
	var hp_before: int = enemy.hp
	var health_before := GameManager.health
	barrel.take_damage(1, sai.global_position)
	await get_tree().create_timer(1.6).timeout
	_check(not is_instance_valid(barrel), "el barril explota")
	_check(enemy.dead or enemy.hp < hp_before, "la explosión daña al enemigo")
	_check(not is_instance_valid(stone), "la explosión rompe el bloque de piedra")
	_check(not is_instance_valid(b2), "la explosión enciende el otro barril")
	_check(GameManager.health == health_before, "Sai lejos no recibe daño")

	# 4. Sai pegado a un barril sí recibe daño.
	var b3: Node2D = preload("res://scenes/props/barrel.tscn").instantiate()
	level.add_child(b3)
	b3.global_position = sai.global_position + Vector2(20, 0)
	b3.ignite(0.05)
	await get_tree().create_timer(0.4).timeout
	_check(GameManager.health < health_before, "Sai cerca de la explosión recibe daño")

	print("RESULTADO: ", "OK" if fails == 0 else "%d fallos" % fails)
	get_tree().quit(fails)


func _count_coins() -> int:
	var n := 0
	for c in _all(level):
		if c.scene_file_path.ends_with("coin.tscn"):
			n += 1
	return n


func _all(n: Node) -> Array:
	var out := [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out


func _check(ok: bool, what: String) -> void:
	print(("  ok  " if ok else "  FALLA ") + what)
	if not ok:
		fails += 1
