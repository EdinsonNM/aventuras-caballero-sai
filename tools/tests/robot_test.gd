extends Node
## Robots de la Pradera Dorada: solo están en el nivel 5, avisan, disparan
## dos bolas rojas que dañan a Sai, se rompen con la espada y la onda de luz
## las devuelve, y el robot cae con dos golpes.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/robot_test.tscn
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes.

const LEVEL := "res://scenes/levels/level_05.tscn"
const ROBOT := "res://scenes/enemies/robot.tscn"
var level: Node2D
var sai: CharacterBody2D
var robot: CharacterBody2D
var fails := 0
var shots := OS.get_environment("CAPTURAS")


func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	_only_here()
	await _in_place()
	await _shooting()
	await _sword()
	await _reflect()
	await _defeat()
	print("robot_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
	get_tree().quit(fails)


func _only_here() -> void:
	for l in GameManager.LEVELS:
		var has: bool = Array(ResourceLoader.get_dependencies(l.scene)).any(func(d): return d.ends_with(ROBOT))
		_check(has == (l.scene == LEVEL), "%s: %s robots" % [l.name, "tiene" if has else "sin"])


func _open() -> void:
	if level:
		level.free()
	GameManager.checkpoint_position = null
	GameManager.level_flags.clear()
	GameManager.reset_health()
	level = load(LEVEL).instantiate()
	add_child(level)
	sai = level.get_node("sai")


## Solo el robot de la columna 84, con Sai a dist px a su izquierda.
func _duel(dist: float) -> void:
	_open()
	robot = null
	for e in level.get_node("enemigos").get_children():
		if robot == null and e.name.begins_with("robot"):
			robot = e
		else:
			e.free()
	sai.global_position = robot.global_position + Vector2(-dist, -9)
	sai.facing = 1
	level.get_node("sai/Camera2D").reset_smoothing()


func _in_place() -> void:
	_open()
	await _frames(1)
	var bots := level.get_node("enemigos").get_children().filter(func(e): return e.name.begins_with("robot"))
	var start := {}
	for b in bots:
		start[b] = b.global_position
	await _frames(600)
	_check(bots.size() == 7, "hay 7 robots")
	for b in bots:
		var ok: bool = is_instance_valid(b)
		if ok:
			var d: Vector2 = b.global_position - start[b]
			ok = absf(d.y) < 4.0 and absf(d.x) < 60.0
		_check(ok, "el robot de la columna %d sigue en su sitio" % int(start[b].x / 16))


func _shooting() -> void:
	_duel(110)
	var charged := 0
	var balls := {}
	for i in 240:
		await _frames(1)
		if robot.sprite.animation == "charge" and balls.is_empty():
			charged += 1
			if charged == 30:
				await _shot("1_carga")
		for o in get_tree().get_nodes_in_group("orbes"):
			if not balls.has(o.get_instance_id()):
				balls[o.get_instance_id()] = o.color
		if balls.size() == 1 and i % 20 == 0:
			await _shot("2_dispara")
		if GameManager.health < GameManager.MAX_HEALTH:
			break
	_check(charged >= 30, "avisa medio segundo antes de disparar (%d cuadros)" % charged)
	_check(balls.size() > 0 and balls.values().all(func(c): return c.r > 0.9 and c.g < 0.3), "dispara bolas rojas")
	_check(GameManager.health == GameManager.MAX_HEALTH - 1, "la bola quita un corazón")
	# Sin moverse, una ráfaga son dos bolas.
	_duel(110)
	sai.invuln = 99.0
	balls.clear()
	for i in 150:
		await _frames(1)
		for o in get_tree().get_nodes_in_group("orbes"):
			balls[o.get_instance_id()] = true
	_check(balls.size() == 2, "cada ráfaga son dos bolas (%d)" % balls.size())


func _ball_near(dist: float) -> Node2D:
	for i in 300:
		await _frames(1)
		for o in get_tree().get_nodes_in_group("orbes"):
			if not o.reflected and absf(o.global_position.x - sai.global_position.x) < dist:
				return o
	return null


func _sword() -> void:
	_duel(110)
	var ball := await _ball_near(34.0)
	Input.action_press("attack")
	await _frames(2)
	Input.action_release("attack")
	await _frames(12)
	_check(not is_instance_valid(ball) and GameManager.health == GameManager.MAX_HEALTH, "un espadazo rompe la bola")


func _reflect() -> void:
	_duel(110)
	var ball := await _ball_near(60.0)
	ball.reflect(Vector2(1, 0))
	await _shot("3_devuelta")
	for i in 90:
		await _frames(1)
		if not is_instance_valid(robot) or robot.dead:
			break
	_check(not is_instance_valid(robot) or robot.dead, "la bola devuelta por la luz destruye al robot")


func _defeat() -> void:
	_duel(30)
	robot.take_damage(1, sai.global_position)
	_check(not robot.dead and robot.charge_t < 0.0, "aguanta un golpe y deja de cargar")
	await _frames(30)
	robot.take_damage(1, sai.global_position)
	_check(robot.dead, "cae con dos golpes")
	await _shot("4_roto")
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
