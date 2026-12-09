extends Node
## Bot que recorre las Cuevas Púrpura de izquierda a derecha (sin enemigos):
## salta (sin doble salto: se gana al vencer al Gólem), usa salto alto y dash, enciende los interruptores con la onda de
## luz, espera a las plataformas con ritmo, sube por los géiseres y cruza el
## río de ácido en la vagoneta, hasta entrar al santuario del jefe.
## Si se atasca o cae, lo apunta y lo coloca más adelante.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/walk_level_03_test.tscn

const STUCK_FRAMES := 600
var level: Node2D
var sai: CharacterBody2D
var fall_y := 0.0
var problems := []
var hits := 0
var stats := {"ondas": 0, "geiseres": 0, "vagoneta": 0, "esperas": 0}


func _ready() -> void:
	GameManager.current_level = 2
	GameManager.checkpoint_position = null
	GameManager.level_flags.clear()
	level = load("res://scenes/levels/level_03.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	var kill: Node2D = level.get_node("killZone")
	fall_y = (kill.get_node("CollisionShape2D") as Node2D).global_position.y - 30.0
	kill.queue_free()
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.queue_free()
	sai = level.get_node("sai")
	GameManager.health_changed.connect(func(v, _m): if v < GameManager.MAX_HEALTH: hits += 1)
	var arena: Node = level.get_node("Santuario")
	var best_x := sai.global_position.x
	var best_y := sai.global_position.y
	var best_frame := 0
	var jump_hold := 0
	var air_jumped := false
	var frame := 0
	var charging := 0
	var rode := false
	var launched_by := {}
	var safe_y := sai.global_position.y
	GameManager.abilities["double_jump"] = false
	GameManager.abilities["wall_jump"] = false
	while frame < 60 * 400:
		frame += 1
		if GameManager.health < GameManager.MAX_HEALTH:
			GameManager.reset_health()
		var on_floor := sai.is_on_floor()
		if OS.get_environment("TRACE") != "" and sai.global_position.x > 335*16 and sai.global_position.x < 360*16 and frame % 6 == 0:
			print("tr col %.1f y %.0f vy %.0f floor %s gap %s jh %d" % [sai.global_position.x / 16.0, sai.global_position.y / 16.0, sai.velocity.y, on_floor, _gap_ahead(), jump_hold])
		if on_floor:
			safe_y = sai.global_position.y
		var riding: bool = sai.cart != null and sai.cart.carrying(sai)
		if riding and not rode:
			rode = true
			stats.vagoneta += 1
		# 1) Interruptor apagado delante: parar, cargar y soltar la onda.
		if charging > 0:
			charging -= 1
			Input.action_release("move_right")
			Input.action_press("attack")
			if charging == 0:
				Input.action_release("attack")
				stats.ondas += 1
			await get_tree().physics_frame
			best_frame = frame
			continue
		var sw := _switch_ahead()
		if sw and on_floor:
			Input.action_release("move_right")
			Input.action_release("jump")
			sai.facing = 1
			charging = 52
			await get_tree().physics_frame
			continue
		# 2) Géiser bajo los pies: esperar a que sople.
		var gz := _geyser_here()
		var waiting := false
		if gz and not gz.erupting and on_floor:
			waiting = true
		var gl := _geyser_near()
		if gl and gl.erupting and sai.velocity.y < -450.0 and not launched_by.has(gl):
			launched_by[gl] = true
			stats.geiseres += 1
		elif gz and gz.erupting and not launched_by.has(gz):
			launched_by[gz] = true
			stats.geiseres += 1
		# 3) Plataforma con ritmo delante apagada (o a punto de apagarse).
		if on_floor and not riding and _gap_ahead() and _rhythm_wait():
			waiting = true
		# 4) Vagoneta delante: subirse de un salto.
		var cart_jump := false
		var cart: Node2D = level.get_node("Rio/Vagoneta")
		var dc := cart.global_position.x - sai.global_position.x
		if not riding and on_floor and dc > -6.0 and dc < 26.0 and absf(cart.global_position.y - sai.global_position.y) < 20.0:
			cart_jump = true
		if waiting:
			stats.esperas += 1
			Input.action_release("move_right")
			await get_tree().physics_frame
			best_frame = frame
			continue
		Input.action_press("move_right")
		var stalled := frame - best_frame > 10
		if jump_hold > 0:
			jump_hold -= 1
			if jump_hold == 0:
				Input.action_release("jump")
		elif riding:
			# En la vagoneta: saltar solo los pinchos de cristal.
			if on_floor and _spike_ahead():
				Input.action_press("jump")
				jump_hold = 20
		elif on_floor and (stalled or _gap_ahead() or cart_jump):
			Input.action_press("jump")
			jump_hold = 22
			air_jumped = false
		elif not on_floor and not air_jumped and sai.velocity.y > -40.0 and (stalled or _gap_ahead()) and not _over_cart():
			air_jumped = true
			Input.action_press("jump")
			jump_hold = 22
		if not riding and not on_floor and sai.velocity.y > 0.0 and _gap_ahead() and not _landing_below() and not _over_cart() and frame % 5 == 0:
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
		elif riding:
			best_frame = frame
		if sai.global_position.y > fall_y:
			_skip("cae en un hueco", best_x, safe_y)
			best_frame = frame
			best_y = sai.global_position.y
		elif frame - best_frame > STUCK_FRAMES:
			_skip("no puede seguir", best_x, safe_y)
			best_frame = frame
			best_y = sai.global_position.y
	Input.action_release("move_right")
	Input.action_release("jump")
	Input.action_release("attack")
	var ok: bool = arena.started
	var opened := 0
	for d in get_tree().get_nodes_in_group("puertas"):
		opened += 1 if d.open else 0
	for p in problems:
		print("PROBLEMA ", p)
	print("info  golpes: %d, ondas: %d, géiseres: %d, vagoneta: %d, esperas: %d frames, puertas abiertas: %d" % [hits, stats.ondas, stats.geiseres, stats.vagoneta, stats.esperas, opened])
	print(("OK    " if ok else "FALLO ") + "llega al santuario del jefe (%d problemas, %.0f s de juego)" % [problems.size(), frame / 60.0])
	var all_ok: bool = ok and problems.is_empty() and stats.vagoneta > 0 and stats.geiseres >= 2 and opened >= 2
	print("RESULTADO: ", "OK" if all_ok else "FALLO")
	get_tree().quit(0 if all_ok else 1)


func _switch_ahead() -> Node2D:
	for s in get_tree().get_nodes_in_group("interruptores"):
		var d: Vector2 = s.global_position - sai.global_position
		if not s.on and d.x > 20.0 and d.x < 100.0 and absf(d.y) < 30.0:
			return s
	return null


func _geyser_here() -> Node2D:
	for g in get_tree().get_nodes_in_group("geiseres"):
		var d: Vector2 = g.global_position - sai.global_position
		if absf(d.x) < 7.0 and d.y > -40.0 and d.y < 20.0:
			return g
	return null


func _geyser_near() -> Node2D:
	for g in get_tree().get_nodes_in_group("geiseres"):
		var d: Vector2 = g.global_position - sai.global_position
		if absf(d.x) < 16.0 and d.y > -0.0 and d.y < 200.0:
			return g
	return null


func _rhythm_wait() -> bool:
	var on_rhythm := false
	for p in get_tree().get_nodes_in_group("plataformas_cristal"):
		var d0: Vector2 = p.global_position - sai.global_position
		if p.mode == "rhythm" and absf(d0.x) < p.tiles * 8.0 + 4.0 and d0.y > 0.0 and d0.y < 14.0:
			on_rhythm = true
	var best: Node2D = null
	for p in get_tree().get_nodes_in_group("plataformas_cristal"):
		if p.mode != "rhythm":
			continue
		var d: Vector2 = p.global_position - sai.global_position
		if d.x > p.tiles * 8.0 and d.x < 80.0 and absf(d.y) < 40.0:
			if best == null or p.global_position.x < best.global_position.x:
				best = p
	if best == null:
		return false
	# Esperar a que acabe de aparecer (para tener tiempo de cruzar).
	if on_rhythm:
		return not best.solid
	return not best.solid or best.t > 0.5


func _spike_ahead() -> bool:
	for s in get_tree().get_nodes_in_group("estalactitas"):
		if not s.upward:
			continue
		var d: float = s.global_position.x - sai.global_position.x
		if d > 8.0 and d < 34.0:
			return true
	return false


func _over_cart() -> bool:
	var cart: Node2D = level.get_node("Rio/Vagoneta")
	return absf(cart.global_position.x - sai.global_position.x) < 30.0 and cart.global_position.y > sai.global_position.y


## Hay donde caer justo delante y debajo: no hace falta dash.
func _landing_below() -> bool:
	var space := sai.get_world_2d().direct_space_state
	var from := sai.global_position + Vector2(30, 0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 220))
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	return not hit.is_empty() and not hit.collider.is_in_group("veneno")


## Hueco o ácido delante.
func _gap_ahead() -> bool:
	var space := sai.get_world_2d().direct_space_state
	var from := sai.global_position + Vector2(14, -4)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 64))
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return true
	# Ácido (sus áreas no tienen capa: se mira su rectángulo).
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
		if r and not r.collider.is_in_group("veneno"):
			sai.global_position = r.position + Vector2(0, -12)
			sai.velocity = Vector2.ZERO
			problems[-1] += " -> sigue en x=%d" % r.position.x
			return
