extends Node
## Robot espadachín: solo está en el nivel 6; corre hacia Sai, levanta la
## espada, se lanza con un tajo y descansa; se esquiva saltando; no se cae de su
## tejado y se le vence con dos golpes.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/sword_robot_test.tscn
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes.

const LEVEL := "res://scenes/levels/level_06.tscn"
const ROBOT := "enemies/sword_robot.tscn"
var level: Node2D
var sai: CharacterBody2D
var bot: CharacterBody2D
var fails := 0
var shots := OS.get_environment("CAPTURAS")


func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	for l in GameManager.LEVELS:
		var has: bool = Array(ResourceLoader.get_dependencies(l.scene)).any(func(d): return d.ends_with(ROBOT))
		_check(has == (l.scene in [LEVEL, "res://scenes/levels/level_07.tscn", "res://scenes/levels/descent.tscn"]), "%s: %s" % [l.name, "tiene robots espadachines" if has else "sin robots espadachines"])
	await _attack()
	await _dodge()
	await _roof()
	await _defeat()
	print("sword_robot_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
	get_tree().quit(fails)


## Solo el robot número n, con Sai a dist px a su izquierda.
func _duel(n: int, dist: float) -> void:
	if level:
		level.free()
	GameManager.checkpoint_position = null
	GameManager.level_flags.clear()
	GameManager.reset_health()
	level = load(LEVEL).instantiate()
	add_child(level)
	sai = level.get_node("sai")
	var bots := level.get_node("enemigos").get_children().filter(func(e): return e.name.begins_with("sword"))
	_check(bots.size() == 4, "hay 4 robots espadachines")
	bot = bots[n]
	for e in level.get_node("enemigos").get_children():
		if e != bot:
			e.free()
	sai.global_position = bot.global_position + Vector2(-dist, -9)
	sai.facing = 1
	level.get_node("sai/Camera2D").reset_smoothing()


func _attack() -> void:
	_duel(0, 110)
	var x := bot.global_position.x
	var warned := 0
	for i in 400:
		await _frames(1)
		if bot.mode == bot.CHASE and i == 25:
			await _shot("1_corre")
		if bot.mode == bot.WINDUP:
			warned += 1
			if warned == 12:
				await _shot("2_levanta_la_espada")
		if GameManager.health < GameManager.MAX_HEALTH:
			break
	await _shot("3_tajo")
	_check(x - bot.global_position.x > 40.0, "corre hacia Sai")
	_check(warned >= 22, "avisa antes del tajo (%d cuadros)" % warned)
	_check(GameManager.health == GameManager.MAX_HEALTH - 1, "el tajo quita un corazón")
	await _frames(20)
	_check(bot.mode == bot.REST, "después del tajo descansa")


## Si Sai salta cuando se lanza, no le da; y al caer puede devolver el golpe.
func _dodge() -> void:
	_duel(0, 90)
	for i in 300:
		await _frames(1)
		if bot.mode == bot.WINDUP and bot.t > 0.25:
			break
	Input.action_press("jump")
	for i in 40:
		await _frames(1)
		if bot.mode == bot.REST:
			break
	Input.action_release("jump")
	_check(GameManager.health == GameManager.MAX_HEALTH and bot.mode == bot.REST, "saltando se esquiva el tajo (modo %d, corazones %d)" % [bot.mode, GameManager.health])
	sai.invuln = 99.0
	sai.global_position = bot.global_position + Vector2(-19, -9)
	sai.facing = 1
	Input.action_press("attack")
	await _frames(2)
	Input.action_release("attack")
	await _frames(12)
	_check(bot.hp == 1, "y mientras descansa la espada de Sai le da")


func _roof() -> void:
	_duel(1, 0)
	var y := bot.global_position.y
	for p in [Vector2(90, -9), Vector2(-90, 0)]:
		sai.set_physics_process(false)
		sai.global_position = bot.global_position + p
		await _frames(240)
	_check(absf(bot.global_position.y - y) < 4.0, "persigue sin caerse del tejado")


func _defeat() -> void:
	_duel(0, 90)
	sai.invuln = 99.0
	for i in 2:
		_check(not bot.dead, "aguanta %d golpes" % i)
		bot.take_damage(1, sai.global_position)
		await _frames(8 if i == 1 else 20)
		if i == 0:
			await _shot("4_golpeado")
	_check(bot.dead, "cae con dos golpes")
	await _shot("5_roto")
	await _frames(90)
	_check(not is_instance_valid(bot), "desaparece al romperse")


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
