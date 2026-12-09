extends Node
## Video corto de jugabilidad: un bot juega trozos del nivel 1 y del 2 y la
## pelea con el Ent. Sai no pierde vidas (se rellenan los corazones).
##   godot --path . --resolution 1280x720 --fixed-fps 30 \
##     --write-movie docs/video/raw.avi res://tools/video/gameplay_video.tscn

const L1 := "res://scenes/levels/level_01.tscn"
const L2 := "res://scenes/levels/level_02.tscn"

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


func _ready() -> void:
	# Si algo recarga la escena, no empezar otra vez.
	if Engine.has_meta("gameplay_video"):
		get_tree().quit(1)
		return
	Engine.set_meta("gameplay_video", true)
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)
	GameManager.play_music()

	# Título (breve).
	var title: Node = load("res://scenes/ui/title.tscn").instantiate()
	add_child(title)
	await _fade_in()
	await _wait(2.0)
	await _fade_out()
	title.free()

	# Nivel 2 por zonas: entrada (lobos y casa atacada), liana, arañas y
	# troncos, raíces, pantano venenoso y subida vertical.
	for seg in [[2, 13.0], [150, 9.0], [228, 11.0], [272, 7.0], [318, 13.0], [436, 10.0]]:
		await _load(L2, 1, Vector2(seg[0] * 16 + 8, -20))
		_put_on_ground(seg[0] * 16 + 8)
		await _wait(0.4)
		await _fade_in()
		await _play(seg[1])
		await _fade_out()

	# El Ent en sus dos fases con el ataque cargado, hasta el fragmento.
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

## Juega durante t segundos de juego hacia la derecha.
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
	if sai.state == sai.State.SWING:
		Input.action_press("move_right")
		if jump_hold > 0:
			jump_hold -= 1
			if jump_hold == 0:
				Input.action_release("jump")
		elif sai.swing_angle > 0.45 and sai.swing_vel > 0.0:
			Input.action_press("jump")
			jump_hold = 8
			air_jumped = false
		best_frame = frame
		return
	var target := _target_ahead()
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
	var on_floor := sai.is_on_floor()
	var stalled := frame - best_frame > 14 and target == null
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
	# Dash de vez en cuando en terreno llano para lucirlo.
	if dash_cd > 0:
		dash_cd -= 1
		if dash_cd == 170:
			Input.action_release("dash")
	elif on_floor and target == null and not _gap_ahead() and _flat_ahead():
		Input.action_press("dash")
		dash_cd = 180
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
			var d: Vector2 = (e as Node2D).global_position - sai.global_position
			if d.x > -6.0 and d.x < 40.0 and absf(d.y) < 26.0:
				return e
	return null


func _flat_ahead() -> bool:
	var space := sai.get_world_2d().direct_space_state
	for dx in [40.0, 80.0, 110.0]:
		var from: Vector2 = sai.global_position + Vector2(dx, -4)
		var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 20))
		q.collision_mask = 1
		if space.intersect_ray(q).is_empty():
			return false
		var w := PhysicsRayQueryParameters2D.create(sai.global_position + Vector2(0, -8), from + Vector2(0, -8))
		w.collision_mask = 1
		if not space.intersect_ray(w).is_empty():
			return false
	return true


func _vine_near() -> bool:
	for v in get_tree().get_nodes_in_group("lianas"):
		var d: Vector2 = sai.global_position - v.global_position
		if d.x > -70.0 and d.x < 10.0 and d.y > 0.0 and d.y < v.length + 40.0:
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


func _put_on_ground(x: float) -> void:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, -800), Vector2(x, 400))
	q.collision_mask = 1
	var r := sai.get_world_2d().direct_space_state.intersect_ray(q)
	if r:
		sai.global_position = r.position + Vector2(0, -12)
		sai.velocity = Vector2.ZERO
		best_x = sai.global_position.x


func _rescue_fall() -> void:
	var space := sai.get_world_2d().direct_space_state
	for dx in range(48, 600, 16):
		var x := best_x + dx
		var q := PhysicsRayQueryParameters2D.create(Vector2(x, -2000), Vector2(x, fall_y))
		q.collision_mask = 1
		var r := space.intersect_ray(q)
		if r:
			sai.global_position = r.position + Vector2(0, -12)
			sai.velocity = Vector2.ZERO
			return


func _release_all() -> void:
	for a in ["move_right", "move_left", "jump", "attack", "dash"]:
		Input.action_release(a)
	attack_cd = 0


# --- Escenas especiales --------------------------------------------------

func _house_scene() -> void:
	var probe: Node2D = load(L1).instantiate()
	var spot: Vector2 = probe.get_node("Casas").spots[3]
	probe.free()
	await _load(L1, 0, spot + Vector2(-400, -6), {"casas_elegidas": [3, 5], "casa_tipo_3": "familia"})
	var house: Node2D = level.get_node("Casas/Casa3")
	sai.global_position = spot + Vector2(-110, -20)
	best_x = sai.global_position.x
	await _wait(0.3)
	await _fade_in()
	var t := 0
	# Pelea hasta que no quede ninguno (con un límite) y espera a los aldeanos.
	while t < 60 * 9 and not house.saved:
		_bot_step()
		if sai.global_position.x > house.global_position.x + 40.0:
			Input.action_release("move_right")
		await get_tree().physics_frame
		frame += 1
		t += 1
	_release_all()
	if not house.saved:
		for e in house._alive():
			e.take_damage(99, sai.global_position)
	await _wait(4.5)
	await _fade_out()


func _tunnel_scene() -> void:
	await _load(L1, 0, Vector2(5370, -420))
	var tunnel: Node2D = level.get_node("TunelSecreto")
	for s in tunnel.get_node("Entrada").get_children():
		s.queue_free()
	var lever: Node2D = tunnel.get_node("Contenido/Palanca")
	sai.global_position = lever.global_position + Vector2(-14, -2)
	await _wait(0.4)
	await _fade_in()
	await _wait(0.6)
	lever.activate()
	Input.action_press("move_left")
	for i in 60 * 4:
		GameManager.health = GameManager.MAX_HEALTH
		if i % 40 == 0 and sai.is_on_floor():
			Input.action_press("jump")
		elif i % 40 == 12:
			Input.action_release("jump")
		await get_tree().physics_frame
		frame += 1
	_release_all()
	await _fade_out()


func _boss_scene() -> void:
	GameManager.abilities["charged_attack"] = true
	await _load(L2, 1, Vector2(508 * 16, -22 * 16 - 6))
	await _fade_in()
	# Entra al claro.
	await _play(2.0, 540 * 16)
	var ent: Node2D = level.get_node("Claro/Ent")
	var arena: Node = level.get_node("Claro")
	var t := 0
	var hold := 0
	while t < 60 * 50 and ent.mode != ent.DEAD:
		GameManager.health = GameManager.MAX_HEALTH
		var dx := ent.global_position.x - sai.global_position.x
		hold += 1
		var firing := hold >= 44
		# Mantiene distancia y, justo antes de soltar, mira al Ent.
		if firing or (dx > 60.0 and dx < 115.0):
			Input.action_release("move_left")
			if sai.facing < 0 or dx > 100.0:
				Input.action_press("move_right")
			else:
				Input.action_release("move_right")
		elif dx <= 60.0:
			Input.action_press("move_left")
			Input.action_release("move_right")
		else:
			Input.action_press("move_right")
			Input.action_release("move_left")
		# Carga la espada y suelta la onda de luz.
		if hold < 48:
			Input.action_press("attack")
		else:
			Input.action_release("attack")
			if hold > 52:
				hold = 0
		# Salta las raíces que salen bajo sus pies.
		var root_near := false
		for r in get_tree().get_nodes_in_group("raices"):
			if absf((r as Node2D).global_position.x - sai.global_position.x) < 22.0:
				root_near = true
		if root_near and sai.is_on_floor():
			Input.action_press("jump")
		elif sai.velocity.y > 0.0:
			Input.action_release("jump")
		await get_tree().physics_frame
		frame += 1
		t += 1
	_release_all()
	if not ent.mode == ent.DEAD:
		ent.take_damage(99, sai.global_position)
	if not arena.started:
		arena.start_fight()
	await _wait(2.0)
	# Se acerca al fragmento sin tocarlo.
	var frag: Node2D = arena.get_node_or_null("Fragment")
	if frag:
		while sai.global_position.x > frag.global_position.x + 50.0:
			Input.action_press("move_left")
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
