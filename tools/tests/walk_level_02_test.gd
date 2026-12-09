extends Node
## Bot que recorre el Bosque Marchito de izquierda a derecha (sin enemigos)
## con salto, salto alto, dash y lianas (sin doble salto), hasta entrar al claro
## del jefe. Si se atasca o cae, lo apunta y lo coloca más adelante.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/walk_level_02_test.tscn

const STUCK_FRAMES := 600
var level: Node2D
var sai: CharacterBody2D
var fall_y := 0.0
var problems := []
var hits := 0


func _ready() -> void:
	GameManager.abilities["double_jump"] = false
	GameManager.abilities["wall_jump"] = false
	GameManager.current_level = 1
	GameManager.checkpoint_position = null
	GameManager.level_flags.clear()
	level = load("res://scenes/levels/level_02.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	var kill: Node2D = level.get_node("killZone")
	fall_y = (kill.get_node("CollisionShape2D") as Node2D).global_position.y - 30.0
	kill.queue_free()
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.queue_free()
	for h in level.get_node("Casas").get_children():
		h.queue_free()
	sai = level.get_node("sai")
	GameManager.health_changed.connect(func(v, _m): if v < GameManager.MAX_HEALTH: hits += 1)
	var arena: Node = level.get_node("Claro")
	var best_x := sai.global_position.x
	var best_y := sai.global_position.y
	var best_frame := 0
	var jump_hold := 0
	var air_jumped := false
	var frame := 0
	var swings := 0
	Input.action_press("move_right")
	while frame < 60 * 400:
		frame += 1
		# Que no muera por el veneno o las raíces: solo se cuentan los golpes.
		if GameManager.health < GameManager.MAX_HEALTH:
			GameManager.reset_health()
		if sai.state == sai.State.SWING:
			# En la liana: impulso a la derecha y suelta al ir hacia delante.
			Input.action_press("move_right")
			if jump_hold > 0:
				jump_hold -= 1
				if jump_hold == 0:
					Input.action_release("jump")
			elif sai.swing_angle < -0.55 and sai.swing_vel < 0.2 and sai.swing_vel > -0.6:
				pass
			elif sai.swing_angle > 0.45 and sai.swing_vel > 0.0:
				Input.action_press("jump")
				jump_hold = 8
				swings += 1
				air_jumped = false
			await get_tree().physics_frame
			best_frame = frame
			continue
		Input.action_press("move_right")
		var on_floor := sai.is_on_floor()
		var stalled := frame - best_frame > 10
		if jump_hold > 0:
			jump_hold -= 1
			if jump_hold == 0:
				Input.action_release("jump")
		elif on_floor and (stalled or _gap_ahead()):
			Input.action_press("jump")
			jump_hold = 22
			air_jumped = false
		elif not on_floor and not air_jumped and sai.velocity.y > -40.0 and (stalled or _gap_ahead()) and not _vine_near():
			air_jumped = true
			Input.action_press("jump")
			jump_hold = 22
		if not on_floor and sai.velocity.y > 0.0 and _gap_ahead() and not _vine_near() and not _landing_below() and frame % 5 == 0:
			Input.action_press("dash")
		else:
			Input.action_release("dash")
		await get_tree().physics_frame
		if arena.started:
			break
		if sai.global_position.x > best_x + 1.0:
			best_x = sai.global_position.x
			best_y = sai.global_position.y
			best_frame = frame
		elif sai.global_position.y < best_y - 2.0:
			best_y = sai.global_position.y
			best_frame = frame
		if sai.global_position.y > fall_y:
			_skip("cae en un hueco", best_x)
			best_frame = frame
			best_y = sai.global_position.y
		elif frame - best_frame > STUCK_FRAMES:
			_skip("no puede seguir", best_x)
			best_frame = frame
			best_y = sai.global_position.y
	Input.action_release("move_right")
	Input.action_release("jump")
	var ok: bool = arena.started
	for p in problems:
		print("PROBLEMA ", p)
	print("info  golpes de veneno/raíces: %d, lianas usadas: %d" % [hits, swings])
	print(("OK    " if ok else "FALLO ") + "llega al claro del jefe (%d problemas, %.0f s de juego)" % [problems.size(), frame / 60.0])
	print("RESULTADO: ", "OK" if ok and problems.is_empty() else "FALLO")
	get_tree().quit(0 if ok and problems.is_empty() else 1)


func _vine_near() -> bool:
	for v in get_tree().get_nodes_in_group("lianas"):
		var d: Vector2 = sai.global_position - v.global_position
		if d.x > -70.0 and d.x < 10.0 and d.y > 0.0 and d.y < v.length + 40.0:
			return true
	return false


## Hay donde caer justo delante y debajo (p. ej. un tronco): no hace falta dash.
func _landing_below() -> bool:
	var space := sai.get_world_2d().direct_space_state
	var from := sai.global_position + Vector2(30, 0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 220))
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	return not hit.is_empty() and not hit.collider.is_in_group("veneno")


## Hueco o charca venenosa delante.
func _gap_ahead() -> bool:
	var space := sai.get_world_2d().direct_space_state
	var from := sai.global_position + Vector2(14, -4)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 64))
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return true
	var pq := PhysicsPointQueryParameters2D.new()
	pq.position = sai.global_position + Vector2(22, 10)
	pq.collide_with_areas = true
	pq.collide_with_bodies = false
	pq.collision_mask = 0xFFFFFFFF
	for r in space.intersect_point(pq):
		if r.collider.is_in_group("veneno"):
			return true
	return false


func _skip(what: String, x: float) -> void:
	problems.append("%s en x=%d (col %d) y=%d" % [what, x, int(x / 16), sai.global_position.y])
	if sai.state == sai.State.SWING:
		sai.release_vine()
	var space := sai.get_world_2d().direct_space_state
	for dx in range(48, 600, 16):
		var q := PhysicsRayQueryParameters2D.create(Vector2(x + dx, -2000), Vector2(x + dx, fall_y))
		q.collision_mask = 1
		var r := space.intersect_ray(q)
		if r:
			sai.global_position = r.position + Vector2(0, -12)
			sai.velocity = Vector2.ZERO
			problems[-1] += " -> sigue en x=%d" % r.position.x
			return
