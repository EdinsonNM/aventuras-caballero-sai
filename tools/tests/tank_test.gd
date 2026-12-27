extends Node
## Tanque manejado por un robot: solo está en el nivel 6, el tanque aguanta
## todos los golpes, dispara balas que ruedan, Sai se puede subir encima y solo
## cae al vencer al piloto, que se esconde tras cada golpe.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/tank_test.tscn
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes.

const LEVEL := "res://scenes/levels/level_06.tscn"
const TANK := "enemies/tank.tscn"
var level: Node2D
var sai: CharacterBody2D
var tank: CharacterBody2D
var fails := 0
var shots := OS.get_environment("CAPTURAS")


func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	for l in GameManager.LEVELS:
		var has: bool = Array(ResourceLoader.get_dependencies(l.scene)).any(func(d): return d.ends_with(TANK))
		_check(has == (l.scene == LEVEL), "%s: %s" % [l.name, "tiene tanques" if has else "sin tanques"])
	await _in_place()
	await _shoots()
	await _armor()
	await _ride()
	await _sword()
	await _arrow()
	await _stomp()
	await _explodes()
	print("tank_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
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


## Solo el tanque del mercado, con Sai a dist px a su izquierda.
func _duel(dist: float) -> void:
	_open()
	tank = null
	for e in level.get_node("enemigos").get_children():
		if tank == null and e.name.begins_with("tank"):
			tank = e
		else:
			e.free()
	sai.global_position = tank.global_position + Vector2(-dist, -9)
	sai.facing = 1
	level.get_node("sai/Camera2D").reset_smoothing()


func _in_place() -> void:
	_open()
	await _frames(2)
	var tanks := level.get_node("enemigos").get_children().filter(func(e): return e.name.begins_with("tank"))
	var start := {}
	for t in tanks:
		start[t] = t.global_position
	_check(tanks.size() == 3, "hay 3 tanques")
	var moved := {}
	for i in 600:
		await _frames(1)
		for t in tanks:
			if is_instance_valid(t):
				moved[t] = maxf(moved.get(t, 0.0), absf(t.global_position.x - start[t].x))
	for t in tanks:
		var ok: bool = is_instance_valid(t) and absf(t.global_position.y - start[t].y) < 4.0
		_check(ok and moved[t] > 15.0 and moved[t] < 56.0, "el tanque de la columna %d patrulla en su sitio (%d px)" % [int(start[t].x / 16), moved.get(t, 0)])


func _shoots() -> void:
	_duel(130)
	var aimed := 0
	var balls := 0
	for i in 400:
		await _frames(1)
		if tank.aim_t >= 0.0 and balls == 0:
			aimed += 1
			if aimed == 40:
				await _shot("1_apunta")
		balls = maxi(balls, get_tree().get_nodes_in_group("balas").size())
		if balls == 1 and aimed > 0 and aimed < 1000:
			aimed += 1000
			await _frames(12)
			await _shot("2_dispara")
		if GameManager.health < GameManager.MAX_HEALTH:
			break
	_check(aimed % 1000 >= 40, "avisa antes de disparar (%d cuadros)" % (aimed % 1000))
	_check(GameManager.health == GameManager.MAX_HEALTH - 1, "la bala de cañón quita un corazón")


func _armor() -> void:
	_duel(48)
	sai.invuln = 99.0
	for i in 4:
		tank.take_damage(5, sai.global_position)
		await _frames(3)
	_check(not tank.dead and tank.driver.hp == 3, "el tanque no se rompe a golpes")
	# Un espadazo desde el suelo da en la chapa y no llega al piloto.
	await _swing()
	_check(tank.driver.hp == 3, "desde el suelo la espada no alcanza al piloto")


func _ride() -> void:
	_duel(80)
	sai.global_position = tank.global_position + Vector2(18, -60)
	sai.velocity = Vector2.ZERO
	await _frames(40)
	var x := sai.global_position.x - tank.global_position.x
	_check(sai.is_on_floor() and absf(sai.global_position.y + 8.25 - (tank.global_position.y - tank.ROOF)) < 2.0, "Sai se sube encima del tanque")
	var from := tank.global_position.x
	tank.set_physics_process(false)
	for i in 60:
		await _frames(1)
		tank.velocity.x = -20.0
		tank.move_and_slide()
	_check(absf(tank.global_position.x - from) > 10.0 and absf(sai.global_position.x - tank.global_position.x - x) < 6.0, "el tanque lo lleva encima")
	_check(GameManager.health == GameManager.MAX_HEALTH, "encima no se hace daño")


func _sword() -> void:
	_duel(80)
	tank.set_direction(-1)
	# Encima del tanque, mirando al piloto.
	sai.global_position = tank.driver.global_position + Vector2(-20, -9)
	sai.velocity = Vector2.ZERO
	await _frames(12)
	sai.facing = 1
	await _shot("3_encima")
	await _swing()
	_check(tank.driver.hp == 2 and tank.driver.is_hidden(), "un espadazo golpea al piloto y se esconde")
	await _frames(15)
	await _shot("4_escondido")
	tank.driver.take_damage(1, sai.global_position)
	_check(tank.driver.hp == 2, "escondido no recibe daño")
	await _frames(90)
	_check(not tank.driver.is_hidden(), "vuelve a asomarse")


func _arrow() -> void:
	_duel(70)
	tank.set_physics_process(false)
	var a := Area2D.new()
	a.set_script(preload("res://scripts/arrow.gd"))
	a.dir = 1
	level.add_child(a)
	a.global_position = tank.driver.global_position + Vector2(-60, -12)
	await _frames(30)
	_check(tank.driver.hp == 2, "una flecha alta también le da")


func _stomp() -> void:
	_duel(70)
	sai.global_position = tank.driver.global_position + Vector2(0, -48)
	sai.velocity = Vector2.ZERO
	for i in 60:
		await _frames(1)
		if tank.driver.hp < 3:
			break
	_check(tank.driver.hp == 2 and sai.velocity.y < 0.0, "caerle encima lo golpea y Sai rebota")


func _explodes() -> void:
	_duel(100)
	sai.invuln = 99.0
	for i in 3:
		tank.driver.take_damage(1, sai.global_position)
		if i < 2:
			await _frames(100)
	_check(tank.driver.dead and tank.dead, "con tres golpes al piloto el tanque queda sin control")
	await _frames(20)
	await _shot("5_vencido")
	await _frames(45)
	await _shot("6_explota")
	var coins := level.get_node("enemigos").get_children().filter(func(c): return "coin_id" in c).size()
	_check(not is_instance_valid(tank) and coins == 8, "explota y suelta 8 monedas (%d)" % coins)


func _swing() -> void:
	Input.action_press("attack")
	await _frames(2)
	Input.action_release("attack")
	await _frames(14)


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
