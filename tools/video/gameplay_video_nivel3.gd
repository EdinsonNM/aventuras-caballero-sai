extends Node
## Video de jugabilidad del nivel 3 (Cuevas Púrpura): un bot juega trozos del
## nivel (mina, galerías, vagoneta, géiser, caverna oscura) y la pelea con el
## Gólem Guardián. Sai no pierde vidas (se rellenan los corazones).
##   godot --path . --resolution 1280x720 --fixed-fps 30 \
##     --write-movie docs/video/raw3.avi res://tools/video/gameplay_video_nivel3.tscn

const L3 := "res://scenes/levels/level_03.tscn"

var level: Node2D
var sai: CharacterBody2D
var fade: ColorRect
var fall_y := 1e9
var jump_hold := 0
var air_jumped := false
var best_x := 0.0
var best_frame := 0
var frame := 0
var attack_cd := 0
var dash_cd := 0
var charging := 0
var safe_y := 0.0  # altura del último suelo pisado
var rescues := 0


func _ready() -> void:
	if Engine.has_meta("gameplay_video3"):
		get_tree().quit(1)
		return
	Engine.set_meta("gameplay_video3", true)
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)
	GameManager.play_music()
	for a in ["double_jump", "dash", "high_jump", "charged_attack"]:
		GameManager.abilities[a] = true

	# [columna, fila, segundos]
	for seg in [[29, 0, 11.0], [112, -2, 13.0], [176, -9, 8.0], [252, -4, 14.0], [333, -4, 8.0], [376, -4, 13.0]]:
		await _load(L3, 2, Vector2(seg[0] * 16 + 8, seg[1] * 16 - 10))
		_put_on_ground(seg[0] * 16 + 8, seg[1])
		await _wait(0.4)
		await _fade_in()
		await _play(seg[2])
		await _fade_out()

	await _boss_scene()
	await _fade_out()
	get_tree().quit()


func _load(path: String, level_index: int, checkpoint, flags := {}) -> void:
	if level:
		level.free()
	GameManager.current_level = level_index
	GameManager.lives = GameManager.MAX_LIVES
	GameManager.level_flags.clear()
	GameManager.level_flags.merge(flags, true)
	GameManager.checkpoint_position = checkpoint
	GameManager.reset_health()
	level = load(path).instantiate()
	add_child(level)
	move_child(level, 0)
	sai = level.get_node("sai")
	var kill: Node2D = level.get_node_or_null("killZone")
	if kill:
		fall_y = (kill.get_node("CollisionShape2D") as Node2D).global_position.y - 30.0
		kill.queue_free()
	await get_tree().physics_frame
	best_x = sai.global_position.x
	best_frame = frame
	jump_hold = 0
	_release_all()


# --- Bot ---------------------------------------------------------------

func _play(t: float, stop_x := INF) -> void:
	var end := frame + int(t * 60.0)
	while frame < end:
		_bot_step()
		await get_tree().physics_frame
		frame += 1
		if sai.global_position.x > stop_x:
			break
	_release_all()


func _bot_step() -> void:
	GameManager.health = GameManager.MAX_HEALTH
	if sai.global_position.y > fall_y:
		_rescue_fall()
	var on_floor := sai.is_on_floor()
	if on_floor:
		safe_y = sai.global_position.y
	# Onda de luz cargándose (interruptores y gólems).
	if charging > 0:
		charging -= 1
		Input.action_release("move_right")
		Input.action_press("attack")
		if charging == 0:
			Input.action_release("attack")
		best_frame = frame
		return
	var target := _target_ahead()
	var sw := _switch_ahead()
	if on_floor and (sw or (target and target.has_method("take_light"))):
		_release_all()
		sai.facing = 1
		charging = 52
		return
	# Géiser bajo los pies o plataforma con ritmo apagada: esperar.
	var gz := _geyser_here()
	if on_floor and ((gz and not gz.erupting) or (_gap_ahead() and _rhythm_wait())):
		Input.action_release("move_right")
		best_frame = frame
		return
	var riding: bool = sai.cart != null and sai.cart.carrying(sai)
	if riding:
		Input.action_press("move_right")
		best_frame = frame
		if jump_hold > 0:
			jump_hold -= 1
			if jump_hold == 0:
				Input.action_release("jump")
		elif on_floor and _spike_ahead():
			Input.action_press("jump")
			jump_hold = 20
		return
	# Ataca lo que tenga delante (enemigos, cajas, barriles).
	if attack_cd > 0:
		attack_cd -= 1
		if attack_cd == 6:
			Input.action_release("attack")
	elif target:
		Input.action_press("attack")
		attack_cd = 12
	if target and absf(target.global_position.x - sai.global_position.x) < 22.0:
		Input.action_release("move_right")
	else:
		Input.action_press("move_right")
	var stalled := frame - best_frame > 14 and target == null
	var cart: Node2D = level.get_node("Rio/Vagoneta")
	var dc := cart.global_position.x - sai.global_position.x
	var cart_jump := on_floor and dc > -6.0 and dc < 26.0 and absf(cart.global_position.y - sai.global_position.y) < 20.0
	if jump_hold > 0:
		jump_hold -= 1
		if jump_hold == 0:
			Input.action_release("jump")
	elif on_floor and (stalled or _gap_ahead() or cart_jump):
		Input.action_press("jump")
		jump_hold = 22
		air_jumped = false
	elif not on_floor and not air_jumped and sai.velocity.y > -40.0 and (stalled or _gap_ahead()) and absf(dc) > 30.0:
		air_jumped = true
		Input.action_press("jump")
		jump_hold = 22
	if sai.global_position.x > best_x + 1.0:
		best_x = sai.global_position.x
		best_frame = frame


func _target_ahead() -> Node2D:
	for g in ["enemigos", "rompibles", "barriles"]:
		for e in get_tree().get_nodes_in_group(g):
			if not (e is Node2D) or not e.is_visible_in_tree():
				continue
			if "dead" in e and e.dead:
				continue
			if e is CollisionObject2D and e.collision_layer == 0:
				continue  # gusano escondido
			var d: Vector2 = (e as Node2D).global_position - sai.global_position
			var reach := 90.0 if e.has_method("take_light") else 40.0
			if d.x > -6.0 and d.x < reach and absf(d.y) < 26.0:
				return e
	return null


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


func _rhythm_wait() -> bool:
	var on_rhythm := false
	var best: Node2D = null
	for p in get_tree().get_nodes_in_group("plataformas_cristal"):
		if p.mode != "rhythm":
			continue
		var d: Vector2 = p.global_position - sai.global_position
		if absf(d.x) < p.tiles * 8.0 + 4.0 and d.y > 0.0 and d.y < 14.0:
			on_rhythm = true
		if d.x > p.tiles * 8.0 and d.x < 80.0 and absf(d.y) < 40.0:
			if best == null or p.global_position.x < best.global_position.x:
				best = p
	if best == null:
		return false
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


func _gap_ahead() -> bool:
	var space := sai.get_world_2d().direct_space_state
	var from := sai.global_position + Vector2(14, -4)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 64))
	q.collision_mask = 1
	if space.intersect_ray(q).is_empty():
		return true
	var pq := PhysicsPointQueryParameters2D.new()
	pq.position = sai.global_position + Vector2(22, 10)
	pq.collide_with_areas = true
	pq.collide_with_bodies = false
	for r in space.intersect_point(pq):
		if r.collider.is_in_group("veneno"):
			return true
	return false


func _put_on_ground(x: float, row: int) -> void:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, row * 16 - 40), Vector2(x, 400))
	q.collision_mask = 1
	var r := sai.get_world_2d().direct_space_state.intersect_ray(q)
	if r:
		sai.global_position = r.position + Vector2(0, -12)
		sai.velocity = Vector2.ZERO
		best_x = sai.global_position.x
		safe_y = sai.global_position.y


func _rescue_fall() -> void:
	rescues += 1
	print("rescate en columna %d" % int(best_x / 16))
	var space := sai.get_world_2d().direct_space_state
	for dx in range(48, 600, 16):
		var x := best_x + dx
		var q := PhysicsRayQueryParameters2D.create(Vector2(x, safe_y - 100), Vector2(x, fall_y))
		q.collision_mask = 1
		var r := space.intersect_ray(q)
		if r and not r.collider.is_in_group("veneno"):
			sai.global_position = r.position + Vector2(0, -12)
			sai.velocity = Vector2.ZERO
			return


func _release_all() -> void:
	for a in ["move_right", "move_left", "jump", "attack", "dash"]:
		Input.action_release(a)
	attack_cd = 0


# --- Jefe ----------------------------------------------------------------

func _boss_scene() -> void:
	await _load(L3, 2, Vector2(503 * 16, -4 * 16 - 10))
	await _fade_in()
	await _play(2.5, 512 * 16)
	var boss: Node2D = level.get_node("Santuario/GolemGuardian")
	var arena: Node = level.get_node("Santuario")
	if not arena.started:
		arena.start_fight()
	var t := 0
	var hold := 0
	while t < 60 * 32 and not boss.dead:
		GameManager.health = GameManager.MAX_HEALTH
		var dx: float = boss.global_position.x - sai.global_position.x
		hold += 1
		var firing := hold >= 44
		if firing or (dx > 70.0 and dx < 130.0):
			Input.action_release("move_left")
			if sai.facing < 0 or dx > 120.0:
				Input.action_press("move_right")
			else:
				Input.action_release("move_right")
		elif dx <= 70.0:
			Input.action_press("move_left")
			Input.action_release("move_right")
		else:
			Input.action_press("move_right")
			Input.action_release("move_left")
		if hold < 48:
			Input.action_press("attack")
		else:
			Input.action_release("attack")
			if hold > 52:
				hold = 0
		# Salta cuando el gólem embiste.
		if boss.mode == boss.CHARGE and absf(dx) < 70.0 and sai.is_on_floor():
			Input.action_press("jump")
		elif sai.velocity.y > 0.0:
			Input.action_release("jump")
		await get_tree().physics_frame
		frame += 1
		t += 1
	_release_all()
	if not boss.dead:
		boss.take_damage(99, sai.global_position)
	await _wait(3.0)
	var frag: Node2D = arena.get_node_or_null("Fragment")
	if frag:
		while absf(sai.global_position.x - frag.global_position.x) > 50.0:
			GameManager.health = GameManager.MAX_HEALTH
			if sai.global_position.x > frag.global_position.x:
				Input.action_press("move_left")
			else:
				Input.action_press("move_right")
			await get_tree().physics_frame
		_release_all()
	await _wait(2.5)


# --- Utilidades ----------------------------------------------------------

func _wait(t: float) -> void:
	var end := frame + int(t * 60.0)
	while frame < end:
		if is_instance_valid(sai):
			GameManager.health = GameManager.MAX_HEALTH
		await get_tree().physics_frame
		frame += 1


func _fade_in() -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, 0.35)
	await tw.finished


func _fade_out() -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.35)
	await tw.finished
