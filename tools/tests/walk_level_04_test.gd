extends Node
## Bot que recorre el Castillo de Morgrath de izquierda a derecha (sin
## enemigos, pero con todas las trampas): baja el puente levadizo con la
## palanca, salta los huecos de las murallas con dash, sube la torre con
## salto de pared, cruza las almenas con doble salto, pasa la lava sobre las
## plataformas que se derrumban y enciende las antorchas de la biblioteca con
## la onda de luz para abrir la puerta del salón del trono.
## Si se atasca o cae, lo apunta y lo coloca más adelante.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/walk_level_04_test.tscn

const STUCK_FRAMES := 600
const SHAFT := [219 * 16 + 16, 223 * 16]  # interior del pozo de la torre (x)
const TOWER_TOP_Y := -29 * 16
var level: Node2D
var sai: CharacterBody2D
var fall_y := 0.0
var problems := []
var hits := 0
var stats := {"ondas": 0, "saltos_pared": 0, "dobles": 0, "dash": 0, "palanca": 0}


func _ready() -> void:
	GameManager.current_level = 3
	GameManager.checkpoint_position = null
	GameManager.level_flags.clear()
	level = load("res://scenes/levels/level_04.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	var kill: Node2D = level.get_node("killZone")
	fall_y = (kill.get_node("CollisionShape2D") as Node2D).global_position.y - 30.0
	kill.queue_free()
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.queue_free()
	sai = level.get_node("sai")
	GameManager.health_changed.connect(func(v, _m): if v < GameManager.MAX_HEALTH: hits += 1)
	var arena: Node = level.get_node("SalonTrono")
	var lever: Node = level.get_node("Murallas/PalancaPuente")
	var best_x := sai.global_position.x
	var best_y := sai.global_position.y
	var best_frame := 0
	var jump_hold := 0
	var air_jumped := false
	var frame := 0
	var charging := 0
	var safe_y := sai.global_position.y
	var climb_dir := 1.0
	var was_locked := false
	while frame < 60 * 400:
		frame += 1
		if GameManager.health < GameManager.MAX_HEALTH:
			GameManager.reset_health()
		var on_floor := sai.is_on_floor()
		if on_floor:
			safe_y = sai.global_position.y
		# 1) Interruptor o antorcha apagada delante: cargar y soltar la onda.
		if charging > 0:
			charging -= 1
			_dir(0)
			Input.action_press("attack")
			if charging == 0:
				Input.action_release("attack")
				stats.ondas += 1
			await get_tree().physics_frame
			best_frame = frame
			continue
		if on_floor and _switch_ahead():
			_dir(0)
			Input.action_release("jump")
			sai.facing = 1
			charging = 52
			await get_tree().physics_frame
			continue
		# 2) Palanca del puente: un espadazo.
		var dl: float = lever.global_position.x - sai.global_position.x
		if not lever.get("used") and stats.palanca == 0 and dl > 0.0 and dl < 18.0:
			_dir(0)
			Input.action_press("attack")
			await get_tree().physics_frame
			Input.action_release("attack")
			stats.palanca += 1
			for i in 50:
				await get_tree().physics_frame
			frame += 50
			best_frame = frame
			continue
		# 3) Pozo de la torre: subir con saltos de pared.
		var x := sai.global_position.x
		if x > SHAFT[0] and x < SHAFT[1] and sai.global_position.y > TOWER_TOP_Y - 8:
			if OS.get_environment("TRACE") != "" and frame % 4 == 0:
				print("tr x %.1f y %.0f vx %.0f vy %.0f floor %s wall %s slide %s wd %s lock %.2f cd %s" % [x / 16.0, sai.global_position.y, sai.velocity.x, sai.velocity.y, on_floor, sai.is_on_wall(), sai.wall_slide, sai.wall_dir, sai.wall_lock, climb_dir])
			if on_floor:
				climb_dir = 1.0
				_dir(1)
				if jump_hold == 0:
					Input.action_press("jump")
					jump_hold = 14
			elif sai.wall_lock > 0.0:
				# Acaba de saltar de una pared: ir hacia la de enfrente.
				if not was_locked:
					stats.saltos_pared += 1
				climb_dir = signf(sai.velocity.x)
			elif sai.wall_slide and sai.global_position.y < -56.0:
				# Pegado a la pared: empujar hacia ella y pulsar salto.
				_dir(sai.wall_dir)
				if Input.is_action_pressed("jump"):
					Input.action_release("jump")
				else:
					Input.action_press("jump")
				jump_hold = 0
			else:
				_dir(climb_dir)
			was_locked = sai.wall_lock > 0.0
			if jump_hold > 0:
				jump_hold -= 1
				if jump_hold == 0:
					Input.action_release("jump")
			await get_tree().physics_frame
			if sai.global_position.y < best_y - 2.0:
				best_y = sai.global_position.y
				best_frame = frame
			if frame - best_frame > STUCK_FRAMES:
				_skip("no puede subir la torre", x, safe_y)
				best_frame = frame
			continue
		_dir(1)
		var stalled := frame - best_frame > 10
		if jump_hold > 0:
			jump_hold -= 1
			if jump_hold == 0:
				Input.action_release("jump")
		elif on_floor and (stalled or _gap_ahead()):
			Input.action_press("jump")
			jump_hold = 22
			air_jumped = false
		elif not on_floor and not air_jumped and sai.velocity.y > -40.0 and (stalled or _gap_ahead()) and not _landing_below():
			air_jumped = true
			stats.dobles += 1
			Input.action_press("jump")
			jump_hold = 22
		if not on_floor and sai.velocity.y > 0.0 and _gap_ahead() and not _landing_below() and frame % 5 == 0:
			Input.action_press("dash")
			stats.dash += 1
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
			_skip("cae en un hueco", best_x, safe_y)
			best_frame = frame
			best_y = sai.global_position.y
		elif frame - best_frame > STUCK_FRAMES:
			_skip("no puede seguir", best_x, safe_y)
			best_frame = frame
			best_y = sai.global_position.y
	for a in ["move_right", "move_left", "jump", "attack", "dash"]:
		Input.action_release(a)
	var ok: bool = arena.started
	var opened := 0
	for d in get_tree().get_nodes_in_group("puertas"):
		opened += 1 if d.open else 0
	var bridge_down := false
	for b in get_tree().get_nodes_in_group("puentes"):
		bridge_down = b.get("lowered") == true
	for p in problems:
		print("PROBLEMA ", p)
	print("info  golpes: %d, %s, puertas abiertas: %d, puente: %s" % [hits, stats, opened, bridge_down])
	print(("OK    " if ok else "FALLO ") + "llega al salón del trono (%d problemas, %.0f s de juego)" % [problems.size(), frame / 60.0])
	var all_ok: bool = ok and problems.is_empty() and stats.saltos_pared >= 4 and opened >= 1 and bridge_down
	print("RESULTADO: ", "OK" if all_ok else "FALLO")
	get_tree().quit(0 if all_ok else 1)


func _dir(d: float) -> void:
	if d > 0.0:
		Input.action_release("move_left")
		Input.action_press("move_right")
	elif d < 0.0:
		Input.action_release("move_right")
		Input.action_press("move_left")
	else:
		Input.action_release("move_right")
		Input.action_release("move_left")


func _switch_ahead() -> bool:
	for s in get_tree().get_nodes_in_group("interruptores"):
		var d: Vector2 = s.global_position - sai.global_position
		if not s.on and d.x > 20.0 and d.x < 100.0 and absf(d.y) < 30.0:
			return true
	return false


## Hay donde caer justo delante y debajo: no hace falta dash.
func _landing_below() -> bool:
	var space := sai.get_world_2d().direct_space_state
	var from := sai.global_position + Vector2(30, 0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 220))
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	return not hit.is_empty() and not _lava_at(hit.position)


func _lava_at(p: Vector2) -> bool:
	for w in get_tree().get_nodes_in_group("veneno"):
		if absf(p.x - w.global_position.x) < w.size.x / 2.0 and absf(p.y - w.global_position.y) < 40.0:
			return true
	return false


## Hueco o lava delante.
func _gap_ahead() -> bool:
	var space := sai.get_world_2d().direct_space_state
	var from := sai.global_position + Vector2(14, -4)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 64))
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return true
	for w in get_tree().get_nodes_in_group("veneno"):
		var dx: float = sai.global_position.x + 24.0 - w.global_position.x
		var dy: float = w.global_position.y - sai.global_position.y
		if absf(dx) < w.size.x / 2.0 and dy > -8.0 and dy < 40.0:
			return true
	return false


func _skip(what: String, x: float, y: float) -> void:
	problems.append("%s en x=%d (col %d) y=%d (desde y=%d)" % [what, x, int(x / 16), sai.global_position.y, y])
	var space := sai.get_world_2d().direct_space_state
	for dx in range(48, 600, 16):
		var q := PhysicsRayQueryParameters2D.create(Vector2(x + dx, y - 100), Vector2(x + dx, fall_y))
		q.collision_mask = 1
		var r := space.intersect_ray(q)
		if r and not _lava_at(r.position):
			sai.global_position = r.position + Vector2(0, -12)
			sai.velocity = Vector2.ZERO
			problems[-1] += " -> sigue en x=%d" % r.position.x
			return
