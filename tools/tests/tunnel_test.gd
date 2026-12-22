extends Node
## Túnel secreto: la palanca desata la cadena de explosiones; huyendo hacia
## la entrada (correr + dash) Sai sale vivo, la entrada queda sellada y hay
## recompensa fuera; al reaparecer el túnel sigue colapsado; y si Sai se
## queda quieto, las explosiones le hacen daño y el derrumbe lo atrapa.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/tunnel_test.tscn

var fails := 0
var level: Node2D
var sai: CharacterBody2D
var tunnel: Node2D


func _ready() -> void:
	GameManager.level_flags.clear()
	GameManager.checkpoint_position = null
	await _load()
	var stones := _stones()
	_check(stones == 3, "la entrada está tapada por 3 piedras agrietadas")
	_check(_solid_at(tunnel.col_x(tunnel.wall_col), tunnel.inner_center()), "pared al fondo del túnel")
	_check(not _solid_at(tunnel.col_x(tunnel.entrance_col + 5), tunnel.inner_center()), "el túnel está hueco")

	# Romper la entrada a espadazos.
	sai.global_position = Vector2(tunnel.col_x(tunnel.entrance_col) - 16, tunnel.floor_y() - 2)
	sai.facing = 1
	for i in 10:
		await get_tree().physics_frame
	for i in 6:
		await _press("attack")
		await get_tree().create_timer(0.45).timeout
	_check(_stones() < stones, "la espada rompe la entrada (%d piedras quedan)" % _stones())
	for s in tunnel.get_node("Entrada").get_children():
		s.queue_free()

	# Activar la palanca y huir.
	var lever: Node2D = tunnel.get_node("Contenido/Palanca")
	sai.global_position = lever.global_position + Vector2(-14, -2)
	sai.facing = 1
	for i in 10:
		await get_tree().physics_frame
	await _press("attack")
	await get_tree().create_timer(0.1).timeout
	_check(lever.used, "la espada activa la palanca")
	var health := GameManager.health
	Input.action_press("move_left")
	var t := 0.0
	var result := {}
	tunnel.finished.connect(func(ok): result["ok"] = ok)
	while not result.has("ok") and t < 15.0:
		await get_tree().create_timer(0.5).timeout
		t += 0.5
		if fmod(t, 1.0) == 0.0:
			await _press("dash")
	Input.action_release("move_left")
	print("    sai x=%.0f entrada x=%.0f" % [sai.global_position.x, tunnel.col_x(tunnel.entrance_col)])
	_check(result.get("ok", false) == true, "Sai escapa del derrumbe (%.1f s, vida %d -> %d)" % [t, health, GameManager.health])
	_check(sai.state != 4, "Sai sigue vivo")
	_check(_solid_at(tunnel.col_x(tunnel.entrance_col), tunnel.inner_center()), "la entrada queda sellada")
	_check(_solid_at(tunnel.col_x(tunnel.entrance_col + 10), tunnel.inner_center()), "el túnel queda colapsado")
	_check(tunnel.get_node_or_null("Recompensa") != null and tunnel.get_node("Recompensa").get_child_count() >= 8, "hay recompensa fuera")
	_check(GameManager.level_flags.get("tunel_secreto", false), "queda guardado que se activó")

	# Reaparecer: sigue colapsado, sin palanca ni piedras, con recompensa.
	level.queue_free()
	await get_tree().process_frame
	await _load()
	_check(_solid_at(tunnel.col_x(tunnel.entrance_col + 10), tunnel.inner_center()), "al reaparecer el túnel sigue colapsado")
	_check(tunnel.get_node_or_null("Contenido/Palanca") == null or tunnel.get_node("Contenido/Palanca").is_queued_for_deletion(), "sin palanca")
	_check(tunnel.get_node_or_null("Recompensa") != null, "recompensa también al reaparecer")

	# Quedarse quieto junto a la palanca.
	GameManager.level_flags.clear()
	level.queue_free()
	await get_tree().process_frame
	await _load()
	GameManager.reset_health()
	for s in tunnel.get_node("Entrada").get_children():
		s.queue_free()
	lever = tunnel.get_node("Contenido/Palanca")
	sai.global_position = lever.global_position + Vector2(-14, -2)
	for i in 10:
		await get_tree().physics_frame
	lever.activate()
	var hurt := false
	t = 0.0
	while sai.state != 4 and t < 12.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
		hurt = hurt or GameManager.health < GameManager.MAX_HEALTH
	_check(hurt, "quieto: las explosiones le hacen daño")
	_check(sai.state == 4, "quieto: el derrumbe lo atrapa")
	print("RESULTADO: ", "OK" if fails == 0 else "%d fallos" % fails)
	get_tree().quit(fails)


func _load() -> void:
	level = load("res://scenes/levels/level_01.tscn").instantiate()
	add_child(level)
	level.get_node("killZone").queue_free()
	await get_tree().physics_frame
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.queue_free()
	sai = level.get_node("sai")
	tunnel = level.get_node("TunelSecreto")
	await get_tree().physics_frame


func _stones() -> int:
	var n := 0
	for s in tunnel.get_node("Entrada").get_children():
		if s.name.begins_with("Piedra") and not s.is_queued_for_deletion():
			n += 1
	return n


func _press(action: String) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	Input.action_release(action)
	await get_tree().physics_frame


func _solid_at(x: float, y: float) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = Vector2(x, y)
	q.collision_mask = 1
	return not level.get_world_2d().direct_space_state.intersect_point(q).is_empty()


func _check(ok: bool, what: String) -> void:
	print(("  ok  " if ok else "  FALLA ") + what)
	if not ok:
		fails += 1
