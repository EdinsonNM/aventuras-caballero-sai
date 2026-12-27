extends Node
## Nivel 6, Pueblo de los Tejados: un bot lo recorre entero (sin enemigos)
## saltando de tejado en tejado sobre los canales, y al final sube las
## escaleras al tejado, donde sigue el nivel 7. También prueba que los tejados se pisan y se atraviesan desde
## abajo, que caer al canal cuesta una vida, que a la torre se puede subir y
## que cada enemigo se queda en su sitio.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/town_test.tscn
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes de cada zona.

const LEVEL := "res://scenes/levels/level_06.tscn"
var level: Node2D
var sai: CharacterBody2D
var fails := 0
var shots := OS.get_environment("CAPTURAS")


func _ready() -> void:
	await get_tree().process_frame
	# Deja de ser la escena actual: el cambio de escena no borra la prueba.
	get_tree().current_scene = null
	if shots != "":
		await _photos()
		get_tree().quit()
		return
	_open()
	_check(GameManager.level_title() == "Nivel 6: Pueblo de los Tejados", "es el nivel 6")
	await _enemies_stay()
	await _roofs()
	await _tower()
	await _attacked()
	await _walk()
	await _drown()
	print("town_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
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


func _enemies_stay() -> void:
	await _frames(3)
	var start := {}
	var names := {}
	for e in level.get_node("enemigos").get_children():
		if e is EnemyBase and not e.is_queued_for_deletion():
			start[e] = e.global_position
			names[e] = str(e.name)
	# Todos los colocados siguen ahí: ninguna casa atacada quitó a uno.
	_check(start.size() == 26, "hay 26 enemigos sueltos (%d)" % start.size())
	# Tampoco entre los que atacan las casas.
	var all := get_tree().get_nodes_in_group("enemigos")
	for kind in ["mage", "skeleton.tscn", "bat", "gargoyle"]:
		_check(not all.any(func(e): return kind in e.scene_file_path.get_file()), "no hay %s" % kind)
	await _frames(300)
	var lost := []
	for e in start:
		if not is_instance_valid(e) or absf(e.global_position.y - start[e].y) > 30.0:
			lost.append(names[e])
	_check(lost.is_empty(), "ningún enemigo se cae de su tejado o su calle %s" % str(lost))


func _roofs() -> void:
	_open()
	_clear()
	for n in level.get_node("Pueblo").get_children():
		if n.top <= 0.0 and n.sink <= 0.0:
			continue
		sai.global_position = n.global_position + Vector2(0, -n.top - 30.0)
		sai.velocity = Vector2.ZERO
		await _frames(40)
		if not sai.is_on_floor() or absf(sai.global_position.y + 8.25 - (n.global_position.y - n.top)) > 2.0:
			_check(false, "no se pisa %s" % n.name)
	_check(true, "se pisan todos los tejados, toldos y muelles")
	# Desde la calle, delante de una casa baja, con doble salto.
	sai.global_position = Vector2(level.get_node("Pueblo/Casa1").global_position.x, -9)
	await _frames(5)
	await _double_jump(0.0)
	_check(sai.is_on_floor() and sai.global_position.y < -60.0, "del suelo al tejado bajo con doble salto")


## A la torre se sube con la paja o desde el tejado de la casa verde.
func _tower() -> void:
	var tower: Node2D = level.get_node("Pueblo/TorreDelReloj")
	sai.global_position = Vector2(262.5 * 16.0 + 20.0, -122.0 - 9.0)
	await _frames(5)
	await _double_jump(1.0, tower.global_position.x - 20.0)
	_check(sai.is_on_floor() and sai.global_position.y < -170.0, "se llega a lo alto de la torre del reloj (%d)" % sai.global_position.y)


func _attacked() -> void:
	_open()
	await _frames(3)
	var houses := level.get_node("Casas").get_children()
	_check(houses.size() == 2, "hay dos casas atacadas")
	for h in houses:
		sai.invuln = 99.0
		sai.global_position = h.global_position + Vector2(-70, -9)
		await _frames(5)
		for e in h.enemies:
			if is_instance_valid(e):
				e.take_damage(9, sai.global_position)
		await _frames(120)
		_check(h.saved and not h.residents().is_empty(), "al vencer a los enemigos sale la gente de la casa")


## Avanza a la derecha por el camino de los tejados: en los canales busca el
## siguiente sitio donde caer y salta hacia él.
func _walk() -> void:
	_open()
	await _frames(2)
	_clear()
	level.get_node("Casas").queue_free()
	level.get_node("killZone").queue_free()
	# El jefe tiene su propia prueba: giant_tank_test.
	level.get_node("ArenaTanque").free()
	var exit: Node = level.get_node("FinDelNivel")
	exit.locked = false
	var best := sai.global_position.x
	var idle := 0
	var hold := 0
	var roofs := {}
	for frame in 60 * 240:
		if exit.reached:
			break
		if sai.global_position.y > 60.0:
			_check(false, "Sai cae al canal en la columna %d" % int(sai.global_position.x / 16))
			break
		idle += 1
		if sai.global_position.x > best + 1.0:
			best = sai.global_position.x
			idle = 0
		if idle > 60 * 10:
			_check(false, "Sai se atasca en la columna %d" % int(best / 16))
			break
		var go := 1.0
		var jump := false
		if sai.is_on_floor():
			if sai.global_position.y < -40.0:
				roofs[int(sai.global_position.x / 64)] = true
			jump = _gap(12.0) or sai.is_on_wall()
		else:
			# En el aire: segundo salto si hace falta subir o llegar más lejos.
			var next: Variant = _landing()
			if sai.velocity.y > 40.0 and not sai.used_double_jump and (next == null or next.y < sai.global_position.y + 8.0):
				jump = _gap(4.0)
			# Ya hay suelo debajo y delante no: no pasarse.
			if sai.velocity.y > 0.0 and not _gap(0.0) and _gap(16.0):
				go = 0.0
		_dir(go)
		if hold > 0:
			hold -= 1
			if hold == 0:
				Input.action_release("jump")
		elif jump:
			Input.action_press("jump")
			hold = 18
		await _frames(1)
	_dir(0.0)
	Input.action_release("jump")
	_check(exit.reached, "Sai llega al final del pueblo")
	_check(roofs.size() >= 8, "cruza por los tejados (%d tramos)" % roofs.size())
	_check(GameManager.fragments == 0, "el pueblo no da fragmento")
	await _frames(20)
	var scene := get_tree().current_scene
	_check(scene != null and scene.scene_file_path == "res://scenes/levels/level_07.tscn", "después viene el nivel de los techos")


func _drown() -> void:
	# El nivel 7 recién abierto estorba: comparte sitio con este.
	if get_tree().current_scene:
		get_tree().current_scene.free()
	_open()
	await _frames(2)
	var lives := GameManager.lives
	sai.global_position = Vector2(168 * 16.0, 20)
	for i in 240:
		await _frames(1)
		if GameManager.lives < lives:
			break
	_check(GameManager.lives == lives - 1, "caer al canal cuesta una vida")


func _clear() -> void:
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.queue_free()


## Dos saltos seguidos yendo hacia `dir`, hasta `stop_x`.
func _double_jump(dir: float, stop_x := INF) -> void:
	for k in 2:
		_dir(dir)
		Input.action_press("jump")
		for i in 24:
			await _frames(1)
			if sai.global_position.x > stop_x:
				_dir(0.0)
		Input.action_release("jump")
		await _frames(1)
	for i in 90:
		await _frames(1)
		if sai.global_position.x > stop_x:
			_dir(0.0)
		if sai.is_on_floor():
			break
	_dir(0.0)
	await _frames(4)


func _dir(d: float) -> void:
	for a in [["move_right", d], ["move_left", -d]]:
		if a[1] > 0.15:
			Input.action_press(a[0], a[1])
		else:
			Input.action_release(a[0])


## No hay dónde pisar justo delante (hasta el agua).
func _gap(ahead: float) -> bool:
	var from := sai.global_position + Vector2(ahead, 0)
	var q := PhysicsRayQueryParameters2D.create(from, Vector2(from.x, 40), 1)
	return sai.get_world_2d().direct_space_state.intersect_ray(q).is_empty()


## Primer sitio donde se pisa entre 16 y 100 px por delante, o null.
func _landing() -> Variant:
	for d in range(16, 100, 8):
		var x := sai.global_position.x + d
		var q := PhysicsRayQueryParameters2D.create(Vector2(x, sai.global_position.y - 90.0), Vector2(x, 40), 1)
		var r := sai.get_world_2d().direct_space_state.intersect_ray(q)
		if not r.is_empty():
			return r.position
	return null


func _photos() -> void:
	for s in [["1_llegada", 9, 0, 60], ["2_mercado", 49, 0, 60], ["3_primer_canal", 79, 0, 60], ["4_casa_atacada", 109, 0, 90],
			["5_canal_grande", 164, 90, 60], ["6_tejado_alto", 181, 90, 60], ["7_plaza_reloj", 267, 0, 60], ["8_torre", 271, 170, 60],
			["9_noche", 344, 90, 60], ["10_final", 404, 0, 60]]:
		_open()
		GameManager.play_music()
		sai.global_position = Vector2(s[1] * 16.0 + 8.0, -s[2] - 9.0)
		sai.invuln = 99.0
		level.get_node("sai/Camera2D").reset_smoothing()
		level.get_node("Ambiente").snap_to(sai.global_position.x)
		await _frames(s[3])
		# Que el parpadeo de invencible no lo deje transparente en la foto.
		sai.set_physics_process(false)
		sai.set_process(false)
		sai.sprite.modulate.a = 1.0
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shots.path_join(s[0] + ".png"))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok  " if ok else "  FALLO  ") + what)
	if not ok:
		fails += 1
