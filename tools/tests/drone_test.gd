extends Node
## Dron con brazo robótico de la Pradera Dorada: está en los
## niveles 5 y 6 (donde ya no hay murciélagos), avisa, atrapa a Sai, se puede escapar y
## esquivar, y cae con dos golpes.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/drone_test.tscn
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes.

const LEVEL := "res://scenes/levels/level_05.tscn"
var level: Node2D
var sai: CharacterBody2D
var drone: CharacterBody2D
var fails := 0
var shots := OS.get_environment("CAPTURAS")


func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	for l in GameManager.LEVELS:
		var deps := Array(ResourceLoader.get_dependencies(l.scene))
		var has: bool = deps.any(func(d): return d.ends_with("enemies/drone.tscn"))
		_check(has == (l.scene in [LEVEL, "res://scenes/levels/level_06.tscn", "res://scenes/levels/level_07.tscn"]), "%s: %s" % [l.name, "tiene drones" if has else "sin drones"])
	await _in_place()
	await _catch()
	await _sides()
	await _runner()
	await _escape()
	await _dodge()
	await _freed()
	await _chasm()
	await _defeat()
	print("drone_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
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


## Un solo dron, sobre suelo llano (columna 129), con Sai a su izquierda.
func _duel(dist: float, column := 129.0) -> void:
	_open()
	drone = null
	for e in level.get_node("enemigos").get_children():
		if drone == null and e.name.begins_with("drone"):
			drone = e
		else:
			e.free()
	drone.global_position = Vector2(column * 16.0, -66)
	drone.home = drone.global_position
	drone.ground_y = 0.0
	sai.global_position = Vector2(column * 16.0 - dist, -9)
	sai.facing = 1
	level.get_node("sai/Camera2D").reset_smoothing()


## Espera a que el dron entre en un modo; false si no llega.
func _until(mode: int, frames := 400) -> bool:
	for i in frames:
		if drone.mode == mode:
			return true
		await _frames(1)
	return false


func _press(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(4)


func _in_place() -> void:
	_open()
	await _frames(1)
	var all := get_tree().get_nodes_in_group("enemigos")
	_check(all.filter(func(e): return e.scene_file_path.ends_with("bat.tscn")).is_empty(), "no queda ningún murciélago en el nivel 5")
	var drones := all.filter(func(e): return e.scene_file_path.ends_with("drone.tscn"))
	_check(drones.size() == 5, "hay 5 drones (%d)" % drones.size())
	await _frames(600)
	for d in drones:
		_check(is_instance_valid(d) and d.global_position.distance_to(d.home) < 70.0, "sigue volando en su sitio (columna %d)" % int(d.home.x / 16.0))


func _catch() -> void:
	_duel(90)
	_check(await _until(drone.Mode.AIM), "se acerca volando y avisa")
	await _frames(25)
	await _shot("1_aviso")
	var warned := 25
	while drone.mode == drone.Mode.AIM:
		await _frames(1)
		warned += 1
	_check(warned >= 35, "avisa antes de lanzar la garra (%d cuadros)" % warned)
	await _frames(5)
	await _shot("2_lanza")
	_check(await _until(drone.Mode.HOLD, 40), "atrapa a Sai")
	var y := sai.global_position.y
	_check(sai.state == sai.State.HELD, "Sai queda atrapado")
	await _frames(45)
	await _shot("3_atrapado")
	_check(y - sai.global_position.y > 20.0, "lo levanta del suelo (%d px)" % (y - sai.global_position.y))
	_check(GameManager.health == GameManager.MAX_HEALTH, "atraparlo aún no quita vida")
	await _until(drone.Mode.BACK, 200)
	_check(GameManager.health == GameManager.MAX_HEALTH - 1, "si no se suelta, aprieta y quita un corazón")
	await _frames(60)
	_check(sai.state == sai.State.NORMAL and sai.is_on_floor(), "después lo suelta")


## Quieto a un lado, sin ponerse debajo: la garra va hacia ese lado.
func _sides() -> void:
	for side in [-1, 1]:
		var name_: String = "izquierda" if side < 0 else "derecha"
		_duel(-side * 84.0)
		drone.offset = 82.0
		drone.cd = 0.2
		await _until(drone.Mode.SHOOT)
		await _frames(9)
		await _shot("5_" + name_)
		var tilt: float = rad_to_deg(PI / 2.0 - drone.arm_angle) * side
		_check(tilt > 40.0, "lanza la garra a la %s (inclinada %d grados)" % [name_, tilt])
		_check(await _until(drone.Mode.HOLD, 40), "y atrapa a Sai a la " + name_)
		await _frames(50)
		_check(absf(sai.global_position.x - drone.global_position.x) < 6.0, "lo cuelga debajo del dron")


## Correr siempre recto no basta; dar la vuelta o saltar hacia atrás, sí.
func _runner() -> void:
	for how in ["corriendo recto", "dando la vuelta", "saltando hacia atrás"]:
		var hits := 0
		for start in [60, 40, 20]:
			_duel(start, 120.0)
			if how != "saltando hacia atrás":
				Input.action_press("move_right")
			_check(await _until(drone.Mode.AIM, 200), "apunta a Sai " + how)
			while drone.mode == drone.Mode.AIM and drone.mode_t < drone.AIM_TIME - drone.AIM_LOCK + 0.05:
				await _frames(1)
			if how == "dando la vuelta":
				Input.action_release("move_right")
				Input.action_press("move_left")
			elif how == "saltando hacia atrás":
				await _frames(6)
				Input.action_press("jump")
				Input.action_press("move_left")
			for i in 45:
				await _frames(1)
				if drone.mode == drone.Mode.HOLD:
					hits += 1
					break
			for a in ["move_left", "move_right", "jump"]:
				Input.action_release(a)
		if how == "corriendo recto":
			_check(hits >= 2, "corriendo recto lo atrapa (%d de 3)" % hits)
		else:
			_check(hits == 0, "se esquiva %s (%d de 3 atrapado)" % [how, hits])


func _escape() -> void:
	for action in ["jump", "attack"]:
		_duel(60)
		await _until(drone.Mode.HOLD)
		var presses := 0
		while sai.state == sai.State.HELD and presses < 10:
			await _press(action)
			presses += 1
		_check(presses == sai.ESCAPE_PRESSES and drone.mode != drone.Mode.HOLD, "se suelta pulsando %s %d veces" % [action, presses])
		await _frames(50)
		_check(GameManager.health == GameManager.MAX_HEALTH and sai.state != sai.State.HELD, "escapar no cuesta vida")


func _dodge() -> void:
	_duel(60)
	await _until(drone.Mode.AIM)
	while drone.mode == drone.Mode.AIM and drone.mode_t < 0.5:
		await _frames(1)
	Input.action_press("move_left")
	await _frames(24)
	Input.action_release("move_left")
	_check(await _until(drone.Mode.STUCK, 60), "si Sai se aparta, la garra se clava en el suelo")
	await _frames(35)
	_check(drone.global_position.y > -35.0, "y el dron queda bajo (altura %d)" % -drone.global_position.y)
	# Al alcance de la espada: Sai camina hacia él y lo golpea.
	sai.global_position = Vector2(drone.global_position.x - 20.0, -9)
	sai.facing = 1
	await _press("attack")
	await _shot("4_clavado")
	await _frames(10)
	_check(drone.hp == 1, "ahí la espada le da")
	_check(GameManager.health == GameManager.MAX_HEALTH, "se esquiva sin perder vida")


## Pase lo que pase con el dron, Sai nunca se queda atrapado.
func _freed() -> void:
	_duel(60)
	await _until(drone.Mode.HOLD)
	drone.take_damage(1, sai.global_position)
	_check(sai.state == sai.State.NORMAL, "un golpe al dron suelta a Sai")
	for how in ["romperse", "desaparecer"]:
		_duel(60)
		await _until(drone.Mode.HOLD)
		if how == "romperse":
			drone.take_damage(9, sai.global_position)
		else:
			drone.free()
		await _frames(2)
		_check(sai.state == sai.State.NORMAL and sai.holder == null, "al %s el dron, Sai queda libre" % how)
	_duel(60)
	await _until(drone.Mode.HOLD)
	sai.take_hit(99, drone.global_position)
	await _frames(2)
	_check(sai.state == sai.State.DEAD and drone.mode != drone.Mode.HOLD, "si Sai cae derrotado, lo suelta")


## Sobre un barranco (columnas 97 a 106) no baja el brazo.
func _chasm() -> void:
	_duel(0, 101.0)
	for m in level.find_children("*olino*", "", true, false):
		m.free()
	var tried := false
	for i in 240:
		sai.global_position = Vector2(101 * 16.0, -9)
		sai.velocity = Vector2.ZERO
		await _frames(1)
		tried = tried or drone.mode == drone.Mode.SHOOT
	_check(not tried, "no atrapa a Sai sobre un barranco")


func _defeat() -> void:
	_duel(100)
	drone.take_damage(1, sai.global_position)
	await _frames(25)
	_check(not drone.dead, "aguanta un golpe")
	drone.take_damage(1, sai.global_position)
	_check(drone.dead, "cae con dos golpes")
	await _frames(20)
	await _shot("6_roto")
	await _frames(100)
	_check(not is_instance_valid(drone), "desaparece al romperse")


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
