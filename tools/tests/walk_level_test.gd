extends Node
## Bot que recorre el nivel 1 de izquierda a derecha solo con salto simple
## y dash (el doble salto se gana en el nivel 3) y comprueba que llega al Fragmento final.
## Si se atasca o cae, apunta el sitio y lo coloca más adelante para seguir.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/walk_level_test.tscn

const STUCK_FRAMES := 1500  # espera al ascensor
var level: Node2D
var sai: CharacterBody2D
var fall_y := 0.0
var problems := []


func _ready() -> void:
	GameManager.abilities["double_jump"] = OS.get_environment("DJ") != ""
	GameManager.abilities["high_jump"] = false
	level = load("res://scenes/levels/level_01.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	var kill: Node2D = level.get_node("killZone")
	fall_y = (kill.get_node("CollisionShape2D") as Node2D).global_position.y - 30.0
	kill.queue_free()
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.queue_free()
	sai = level.get_node("sai")
	var frag: Node2D = level.get_node("Fragment")
	var best_x := sai.global_position.x
	var best_frame := 0
	var best_y := sai.global_position.y
	var jump_hold := 0
	var air_jumped := false
	var frame := 0
	Input.action_press("move_right")
	var elevators := []
	for el in level.get_node("Ascensores").get_children():
		elevators.append({"node": el, "bottom": el.position.y, "top": el.position.y + el.travel.y})
	while frame < 60 * 600:
		frame += 1
		# Ascensor: súbete y quédate quieto hasta que llegue arriba.
		var riding := false
		for el in elevators:
			var n: Node2D = el.node
			if absf(sai.global_position.x - n.global_position.x) < 14.0 and n.riders > 0 and not n.at_top:
				riding = true
		if riding:
			Input.action_release("move_right")
			best_frame = frame
			await get_tree().physics_frame
			continue
		Input.action_press("move_right")
		# Salto: ante pared (sin avanzar) o al borde de un hueco.
		var on_floor := sai.is_on_floor()
		var tr0 := float(OS.get_environment("TRX0")) if OS.get_environment("TRX0") != "" else INF
		if sai.global_position.x > tr0 and sai.global_position.x < tr0 + 260.0 and frame % 3 == 0:
			print("tr col %.1f y %.1f vy %.0f floor %s ledge %s gap %s jh %d" % [(sai.global_position.x + 16) / 16.0, (sai.global_position.y - 8) / 16.0, sai.velocity.y, on_floor, _ledge_above_ahead(), _gap_ahead(), jump_hold])
		var stalled := frame - best_frame > 10
		if jump_hold > 0:
			jump_hold -= 1
			if jump_hold == 0:
				Input.action_release("jump")
		elif on_floor and (stalled or _gap_ahead() or _ledge_above_ahead()):
			Input.action_press("jump")
			jump_hold = 22
			air_jumped = false
		elif not on_floor and not air_jumped and sai.velocity.y > -40.0 and (stalled or _gap_ahead()):
			# Doble salto cerca del punto más alto.
			air_jumped = true
			Input.action_press("jump")
			jump_hold = 22
		# Dash en el aire si cae sin suelo debajo de lo que viene.
		if not on_floor and sai.velocity.y > 0.0 and _gap_ahead() and frame % 5 == 0:
			Input.action_press("dash")
		else:
			Input.action_release("dash")
		await get_tree().physics_frame
		if not is_instance_valid(frag) or frag.taken:
			break
		if sai.global_position.x > best_x + 1.0:
			best_x = sai.global_position.x
			best_y = sai.global_position.y
			best_frame = frame
		elif sai.global_position.y < best_y - 2.0:
			# Subir (por ejemplo en un ascensor) también es avanzar.
			best_y = sai.global_position.y
			best_frame = frame
		if sai.global_position.y > fall_y:
			_skip("cae en un hueco", best_x)
			best_frame = frame
			best_y = sai.global_position.y
		elif frame - best_frame > STUCK_FRAMES:
			_skip("no puede subir", best_x)
			best_frame = frame
			best_y = sai.global_position.y
	Input.action_release("move_right")
	var ok: bool = not is_instance_valid(frag) or frag.taken
	for p in problems:
		print("PROBLEMA ", p)
	print(("OK    " if ok else "FALLO ") + "llega al Fragmento (%d problemas, %.0f s de juego)" % [problems.size(), frame / 60.0])
	print("RESULTADO: ", "OK" if ok and problems.is_empty() else "FALLO")
	get_tree().quit(0 if ok and problems.is_empty() else 1)


## Repisa o escalón delante y algo más arriba (hasta 2 bloques): subirse.
func _ledge_above_ahead() -> bool:
	var space := sai.get_world_2d().direct_space_state
	var pq := PhysicsPointQueryParameters2D.new()
	pq.collision_mask = 1
	for dx in [22.0, 38.0]:
		for dy in [-6.0, -22.0]:
			pq.position = sai.global_position + Vector2(dx, dy)
			if space.intersect_point(pq).is_empty():
				continue
			pq.position.y -= 16.0
			var free_above := space.intersect_point(pq).is_empty()
			pq.position.x -= dx
			var free_here := space.intersect_point(pq).is_empty()
			if free_above and free_here:
				return true
	return false


func _gap_ahead() -> bool:
	var space := sai.get_world_2d().direct_space_state
	var from := sai.global_position + Vector2(14, -4)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 64))
	q.collision_mask = 1
	return space.intersect_ray(q).is_empty()


## Anota el problema y deja a Sai sobre el suelo más alto algo más adelante.
func _skip(what: String, x: float) -> void:
	problems.append("%s en x=%d y=%d" % [what, x, sai.global_position.y])
	var space := sai.get_world_2d().direct_space_state
	for dx in range(48, 600, 16):
		var q := PhysicsRayQueryParameters2D.create(Vector2(x + dx, -2000), Vector2(x + dx, fall_y))
		q.collision_mask = 1
		var r := space.intersect_ray(q)
		if r:
			sai.global_position = r.position + Vector2(0, -12)
			sai.velocity = Vector2.ZERO
			problems[-1] += " -> sigue en x=%d y=%d" % [r.position.x, r.position.y]
			return
