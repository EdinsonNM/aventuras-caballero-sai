extends Node
## Robot de una rueda de la Pradera Dorada: solo está en el nivel 5 (donde ya
## no hay lobos), persigue a Sai, avisa, estira los brazos, se puede esquivar
## y cae con tres golpes.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/wheel_robot_test.tscn
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes.

const LEVEL := "res://scenes/levels/level_05.tscn"
var level: Node2D
var sai: CharacterBody2D
var robot: CharacterBody2D
var fails := 0
var shots := OS.get_environment("CAPTURAS")


func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	for l in GameManager.LEVELS:
		var deps := Array(ResourceLoader.get_dependencies(l.scene))
		var has: bool = deps.any(func(d): return d.ends_with("enemies/wheel_robot.tscn"))
		_check(has == (l.scene == LEVEL), "%s: %s" % [l.name, "tiene robots con rueda" if has else "sin robots con rueda"])
	await _in_place()
	await _attack()
	await _dodge()
	await _edges()
	await _defeat()
	print("wheel_robot_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
	get_tree().quit(fails)


func _open() -> void:
	if level:
		level.free()
	GameManager.checkpoint_position = null
	GameManager.level_flags.clear()
	GameManager.reset_health()
	level = load(LEVEL).instantiate()
	add_child(level)
	sai = level.get_node("sai")


## Un solo robot, en suelo llano (columna 129), con Sai a su izquierda.
func _duel(dist: float) -> void:
	_open()
	robot = null
	for e in level.get_node("enemigos").get_children():
		if robot == null and e.name.begins_with("wheel"):
			robot = e
		else:
			e.free()
	robot.global_position = Vector2(129 * 16.0, 0)
	sai.global_position = robot.global_position + Vector2(-dist, -9)
	sai.facing = 1
	level.get_node("sai/Camera2D").reset_smoothing()


func _in_place() -> void:
	_open()
	await _frames(1)
	var wolves := get_tree().get_nodes_in_group("enemigos").filter(func(e): return e.scene_file_path.ends_with("wolf.tscn"))
	_check(wolves.is_empty(), "no queda ningún lobo en el nivel 5")
	var bots := level.get_node("enemigos").get_children().filter(func(e): return e.name.begins_with("wheel"))
	var home := get_tree().get_nodes_in_group("enemigos").filter(func(e): return e.scene_file_path.ends_with("wheel_robot.tscn")).size() - bots.size()
	_check(bots.size() == 6 and home > 0, "hay 6 robots con rueda, y %d más en la aldea" % home)
	var y := {}
	for b in bots:
		y[b] = b.global_position.y
	await _frames(600)
	for b in bots:
		_check(is_instance_valid(b) and absf(b.global_position.y - y[b]) < 40.0, "sigue en el nivel el de la altura %d" % int(y[b]))


func _attack() -> void:
	_duel(140)
	var start := robot.global_position.x
	var warned := 0
	var longest := 0.0
	for i in 300:
		await _frames(1)
		if robot.wind_t >= 0.0:
			warned += 1
			if warned == 20:
				await _shot("1_aviso")
		longest = maxf(longest, robot.length * robot.stretch(0))
		if robot.stretch(0) > 0.7 and warned < 900:
			warned += 1000
			await _shot("2_estira")
		if GameManager.health < GameManager.MAX_HEALTH:
			break
	_check(start - robot.global_position.x > 40.0, "rueda hacia Sai")
	_check(warned % 1000 >= 30, "avisa antes de golpear (%d cuadros)" % (warned % 1000))
	_check(longest > 40.0, "estira los brazos (%d px)" % longest)
	_check(GameManager.health == GameManager.MAX_HEALTH - 1, "el puño quita un corazón")


## Tres formas de esquivar: saltar, alejarse y golpear antes.
func _dodge() -> void:
	for how in ["saltando", "alejándose"]:
		_duel(100)
		for i in 300:
			await _frames(1)
			if robot.wind_t >= 0.0:
				if how == "alejándose":
					Input.action_press("move_left")
				elif robot.wind_t < 0.02:
					Input.action_press("jump")
			if robot.punch_t < 0.0 and robot.cd > 0.9 and i > 60:
				break
		Input.action_release("jump")
		Input.action_release("move_left")
		_check(GameManager.health == GameManager.MAX_HEALTH, "se esquiva " + how)
	_duel(100)
	for i in 300:
		await _frames(1)
		if robot.wind_t >= 0.0:
			break
	robot.take_damage(1, sai.global_position)
	await _frames(20)
	_check(robot.wind_t < 0.0 and robot.punch_t < 0.0 and not robot.dead, "un golpe le corta el ataque")


## Persiguiendo a Sai no se tira por el barranco.
func _edges() -> void:
	_duel(100)
	robot.global_position = Vector2(94 * 16.0, 0)
	sai.global_position = Vector2(99 * 16.0, -20)
	for i in 180:
		sai.global_position = Vector2(100 * 16.0, -20)
		sai.velocity = Vector2.ZERO
		sai.invuln = 9.0
		await _frames(1)
	_check(robot.global_position.y < 4.0, "no se cae por el borde")


func _defeat() -> void:
	_duel(60)
	for k in 3:
		_check(not robot.dead, "aguanta %d golpes" % k)
		robot.take_damage(1, sai.global_position)
		await _frames(25 if k < 2 else 4)
	_check(robot.dead, "cae con tres golpes")
	await _shot("3_roto")
	await _frames(90)
	_check(not is_instance_valid(robot), "desaparece al romperse")


func _shot(n: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(n + ".png"))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok  " if ok else "  FALLO  ") + what)
	if not ok:
		fails += 1
