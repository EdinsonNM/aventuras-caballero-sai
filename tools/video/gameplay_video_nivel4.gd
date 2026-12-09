extends Node
## Video de jugabilidad del nivel 4 (Castillo de Morgrath): un bot juega trozos
## del castillo (puente levadizo, murallas en tormenta, patio con cañones y
## jaulas, torre con salto de pared, mazmorras, biblioteca oscura) y la pelea
## con Morgrath en sus 3 fases; termina con la historia final y los créditos.
## Sai no pierde vidas (se rellenan los corazones).
##   godot --path . --resolution 1280x720 --fixed-fps 30 \
##     --write-movie docs/video/raw4.avi res://tools/video/gameplay_video_nivel4.tscn

const L4 := "res://scenes/levels/level_04.tscn"
const SHAFT := [219 * 16 + 16, 223 * 16]
const TOWER_TOP_Y := -29 * 16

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
var charging := 0
var safe_y := 0.0
var rescues := 0
var lever_done := false
var climb_dir := 1.0


func _ready() -> void:
	if Engine.has_meta("gameplay_video4"):
		get_tree().quit(1)
		return
	Engine.set_meta("gameplay_video4", true)
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)
	# [columna, fila, segundos]
	for seg in [[2, 0, 11.0], [72, -6, 9.0], [119, 0, 12.0], [214, 0, 12.0], [284, 2, 12.0], [420, 2, 10.0]]:
		await _load(L4, 3, Vector2(seg[0] * 16 + 8, seg[1] * 16 - 10))
		GameManager.play_music()
		_put_on_ground(seg[0] * 16 + 8, seg[1])
		await _wait(0.4)
		await _fade_in()
		await _play(seg[2])
		await _fade_out()
	await _boss_scene()
	await _fade_out()
	await _ending()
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
	lever_done = false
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
		await _bot_step()
		await get_tree().physics_frame
		frame += 1
		if sai.global_position.x > stop_x:
			break
	_release_all()


func _dir(d: float) -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")
	if d > 0.0:
		Input.action_press("move_right")
	elif d < 0.0:
		Input.action_press("move_left")


func _bot_step() -> void:
	GameManager.health = GameManager.MAX_HEALTH
	if sai.global_position.y > fall_y:
		_rescue_fall()
	var on_floor := sai.is_on_floor()
	if on_floor:
		safe_y = sai.global_position.y
	if charging > 0:
		charging -= 1
		_dir(0)
		Input.action_press("attack")
		if charging == 0:
			Input.action_release("attack")
		best_frame = frame
		return
	# Pozo de la torre: saltos de pared.
	var x := sai.global_position.x
	if x > SHAFT[0] and x < SHAFT[1] and sai.global_position.y > TOWER_TOP_Y - 8:
		if on_floor:
			climb_dir = 1.0
			_dir(1)
			if jump_hold == 0:
				Input.action_press("jump")
				jump_hold = 14
		elif sai.wall_lock > 0.0:
			climb_dir = signf(sai.velocity.x)
		elif sai.wall_slide and sai.global_position.y < -56.0:
			_dir(sai.wall_dir)
			if Input.is_action_pressed("jump"):
				Input.action_release("jump")
			else:
				Input.action_press("jump")
			jump_hold = 0
		else:
			_dir(climb_dir)
		if jump_hold > 0:
			jump_hold -= 1
			if jump_hold == 0:
				Input.action_release("jump")
		best_frame = frame
		return
	# Palanca del puente levadizo.
	var lever := level.get_node_or_null("Murallas/PalancaPuente")
	if lever and not lever_done:
		var dl: float = lever.global_position.x - x
		if dl > 0.0 and dl < 18.0:
			lever_done = true
			_dir(0)
			Input.action_press("attack")
			attack_cd = 12
			charging = 0
			for i in 70:
				GameManager.health = GameManager.MAX_HEALTH
				if i == 4:
					Input.action_release("attack")
				await get_tree().physics_frame
				frame += 1
			best_frame = frame
			return
	var target := _target_ahead()
	var strong: bool = target != null and (target.has_method("take_light") or target.name.begins_with("knight"))
	if on_floor and (_switch_ahead() or strong):
		_release_all()
		sai.facing = 1
		charging = 52
		return
	if attack_cd > 0:
		attack_cd -= 1
		if attack_cd == 6:
			Input.action_release("attack")
	elif target:
		Input.action_press("attack")
		attack_cd = 12
	if target and absf(target.global_position.x - x) < 22.0:
		_dir(0)
	else:
		_dir(1)
	var stalled := frame - best_frame > 14 and target == null
	if jump_hold > 0:
		jump_hold -= 1
		if jump_hold == 0:
			Input.action_release("jump")
	elif on_floor and (stalled or _gap_ahead()):
		Input.action_press("jump")
		jump_hold = 22
		air_jumped = false
	elif not on_floor and not air_jumped and sai.velocity.y > -40.0 and (stalled or _gap_ahead()):
		air_jumped = true
		Input.action_press("jump")
		jump_hold = 22
	if not on_floor and sai.velocity.y > 0.0 and _gap_ahead() and frame % 5 == 0:
		Input.action_press("dash")
	else:
		Input.action_release("dash")
	if x > best_x + 1.0:
		best_x = x
		best_frame = frame


func _target_ahead() -> Node2D:
	for g in ["enemigos", "rompibles", "barriles", "jaulas"]:
		for e in get_tree().get_nodes_in_group(g):
			if not (e is Node2D) or not e.is_visible_in_tree():
				continue
			if "dead" in e and e.dead:
				continue
			if "broken" in e and e.broken:
				continue
			var d: Vector2 = (e as Node2D).global_position - sai.global_position
			var reach := 90.0 if e.has_method("take_light") or e.name.begins_with("knight") else 40.0
			if d.x > -6.0 and d.x < reach and absf(d.y) < 26.0:
				return e
	return null


func _switch_ahead() -> Node2D:
	for s in get_tree().get_nodes_in_group("interruptores"):
		var d: Vector2 = s.global_position - sai.global_position
		if not s.on and d.x > 20.0 and d.x < 100.0 and absf(d.y) < 30.0:
			return s
	return null


func _lava_at(p: Vector2) -> bool:
	for w in get_tree().get_nodes_in_group("veneno"):
		if absf(p.x - w.global_position.x) < w.size.x / 2.0 and absf(p.y - w.global_position.y) < 40.0:
			return true
	return false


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
		if r and not _lava_at(r.position):
			sai.global_position = r.position + Vector2(0, -12)
			sai.velocity = Vector2.ZERO
			return


func _release_all() -> void:
	for a in ["move_right", "move_left", "jump", "attack", "dash"]:
		Input.action_release(a)
	attack_cd = 0


# --- Jefe ----------------------------------------------------------------

## Pelea "dirigida": Sai ataca de cerca y se aparta; en cada fase se fuerza
## el ataque más vistoso y se baja la vida para que el video no dure demasiado.
func _boss_scene() -> void:
	await _load(L4, 3, Vector2(470 * 16 + 8, 2 * 16 - 10))
	GameManager.play_music()
	level.get_node("Biblioteca/PuertaSalon").set_active(true)
	_put_on_ground(479 * 16 + 8, 2)
	await _fade_in()
	await _play(1.5, 484 * 16)
	var arena: Node = level.get_node("SalonTrono")
	var boss: Node2D = arena.get_node("Morgrath")
	if not arena.started:
		arena.start_fight()
	await _wait(3.2)
	# Fase 1: orbes, esqueletos y espadazos.
	await _fight(boss, 7.0)
	boss.take_damage(boss.max_hp / 3 + 1, sai.global_position)
	await _wait(2.6)
	# Fase 2: subirse a una plataforma durante la inundación.
	boss.mode = boss.IDLE
	boss.timer = 99.0
	boss._choose_named("flood")
	var plat: Node2D = boss.platforms[0]
	await _go_to(plat.global_position.x)
	Input.action_press("jump")
	await _wait(0.12)
	await _wait(0.25)
	Input.action_release("jump")
	await _wait(0.05)
	Input.action_press("jump")
	_dir(signf(plat.global_position.x - sai.global_position.x))
	await _wait(0.3)
	_release_all()
	await _wait(3.6)
	await _fight(boss, 4.0)
	boss.mode = boss.IDLE
	boss.timer = 0.1
	if boss.phase == 2:
		boss.take_damage(maxi(1, boss.hp - boss.max_hp / 3), sai.global_position)
	await _wait(3.8)
	# Fase 3: devolverle los orbes con la onda de luz.
	for k in 3:
		if boss.dead:
			break
		boss.mode = boss.IDLE
		boss.timer = 99.0
		boss.global_position.x = boss.arena_right - 70.0
		await _go_to(boss.global_position.x - 80.0)
		sai.facing = 1
		boss.facing = -1
		boss._choose_named("orbs")
		Input.action_press("attack")
		await _wait(0.85)
		Input.action_release("attack")
		await _wait(1.2)
		if not boss.shielded and not boss.dead:
			await _fight(boss, 2.4)
	_release_all()
	if not boss.dead:
		boss.mode = boss.IDLE
		boss.shielded = false
		boss.take_damage(99, sai.global_position)
	await _wait(3.6)
	var frag: Node2D = arena.get_node_or_null("Fragment")
	if frag:
		await _go_to(frag.global_position.x - 40.0)
	await _wait(1.5)


func _fight(boss: Node2D, t: float) -> void:
	var end := frame + int(t * 60.0)
	var hold := 0
	while frame < end and not boss.dead:
		GameManager.health = GameManager.MAX_HEALTH
		var dx: float = boss.global_position.x - sai.global_position.x
		hold += 1
		if absf(dx) > 26.0:
			_dir(signf(dx))
		elif absf(dx) < 14.0:
			_dir(-signf(dx))
		else:
			_dir(0)
			sai.facing = int(signf(dx)) if dx != 0.0 else 1
		if hold % 14 < 4:
			Input.action_press("attack")
		else:
			Input.action_release("attack")
		await get_tree().physics_frame
		frame += 1
	_release_all()


func _go_to(target_x: float) -> void:
	var end := frame + 240
	while absf(sai.global_position.x - target_x) > 6.0 and frame < end:
		GameManager.health = GameManager.MAX_HEALTH
		_dir(signf(target_x - sai.global_position.x))
		await get_tree().physics_frame
		frame += 1
	_release_all()


func _ending() -> void:
	if level:
		level.free()
		level = null
	GameManager._story_key = "after_level_04"
	GameManager._after_story = GameManager.CREDITS_SCENE
	var pages: Array = GameManager.STORIES["after_level_04"]
	for i in pages.size() - 1:
		var story: Node = load("res://scenes/ui/story.tscn").instantiate()
		add_child(story)
		move_child(story, 0)
		if i > 0:
			story.set("index", i)
			story._show_page()
		if i == 0:
			await _fade_in()
		await _wait(2.6)
		story.free()
	var cred: Node = load(GameManager.CREDITS_SCENE).instantiate()
	add_child(cred)
	move_child(cred, 0)
	await _wait(3.5)
	cred.scroll.position.y = -cred.scroll.size.y * 0.5
	await _wait(2.5)
	cred.scroll.position.y = -cred.scroll.size.y - 10
	await _wait(3.5)
	await _fade_out()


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
