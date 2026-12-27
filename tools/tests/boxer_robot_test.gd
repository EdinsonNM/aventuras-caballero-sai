extends Node
## Robot peleador: solo está en el nivel 6; corre hacia Sai, avisa, da dos
## puñetazos y descansa; un golpe le corta el ataque; no se cae de su tejado y
## se le vence con tres golpes.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/boxer_robot_test.tscn
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes.

const LEVEL := "res://scenes/levels/level_06.tscn"
const ROBOT := "enemies/boxer_robot.tscn"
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
		_check(has == (l.scene in [LEVEL, "res://scenes/levels/level_07.tscn"]), "%s: %s" % [l.name, "tiene robots peleadores" if has else "sin robots peleadores"])
	await _attack()
	await _interrupt()
	await _roof()
	await _defeat()
	print("boxer_robot_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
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
	var bots := level.get_node("enemigos").get_children().filter(func(e): return e.name.begins_with("boxer"))
	_check(bots.size() == 4, "hay 4 robots peleadores")
	bot = bots[n]
	for e in level.get_node("enemigos").get_children():
		if e != bot:
			e.free()
	sai.global_position = bot.global_position + Vector2(-dist, -9)
	sai.facing = 1
	level.get_node("sai/Camera2D").reset_smoothing()


func _attack() -> void:
	_duel(0, 100)
	var x := bot.global_position.x
	var warned := 0
	for i in 400:
		await _frames(1)
		if bot.mode == bot.CHASE and i == 25:
			await _shot("1_corre")
		if bot.mode == bot.WINDUP:
			warned += 1
			if warned == 12:
				await _shot("2_avisa")
		if GameManager.health < GameManager.MAX_HEALTH:
			break
	await _shot("3_punetazo")
	_check(x - bot.global_position.x > 40.0, "corre hacia Sai")
	_check(warned >= 24, "avisa antes de pegar (%d cuadros)" % warned)
	_check(GameManager.health == GameManager.MAX_HEALTH - 1, "el puñetazo quita un corazón")
	await _frames(30)
	_check(bot.mode == bot.REST and GameManager.health == GameManager.MAX_HEALTH - 1, "después de los dos puñetazos descansa, y solo se pierde un corazón")


func _interrupt() -> void:
	_duel(0, 60)
	for i in 300:
		await _frames(1)
		if bot.mode == bot.WINDUP:
			break
	Input.action_press("attack")
	await _frames(2)
	Input.action_release("attack")
	await _frames(12)
	_check(bot.hp == 2 and bot.mode == bot.REST and GameManager.health == GameManager.MAX_HEALTH, "un espadazo le corta el golpe (vida %d, modo %d, corazones %d, distancia %d)" % [bot.hp, bot.mode, GameManager.health, bot.global_position.x - sai.global_position.x])


func _roof() -> void:
	_duel(2, 0)
	var y := bot.global_position.y
	# Sai en la calle, más allá del borde del tejado, y luego a su altura.
	for p in [Vector2(90, -9), Vector2(-90, 0)]:
		sai.set_physics_process(false)
		sai.global_position = bot.global_position + p
		await _frames(240)
	_check(absf(bot.global_position.y - y) < 4.0, "persigue sin caerse del tejado")


func _defeat() -> void:
	_duel(0, 90)
	sai.invuln = 99.0
	for i in 3:
		_check(not bot.dead, "aguanta %d golpes" % i)
		bot.take_damage(1, sai.global_position)
		await _frames(8 if i == 2 else 20)
		if i == 0:
			await _shot("4_golpeado")
	_check(bot.dead, "cae con tres golpes")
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
