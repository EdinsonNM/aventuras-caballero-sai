extends Node
## Nivel 7, Techos de la Tormenta: un bot lo recorre entero (sin enemigos ni
## jefe) y al subir al globo viene la bajada. También prueba el final del
## nivel 6 (las escaleras), el viento, los tablones, el respiradero, las
## tirolinas, los rayos, la subida de pared en pared, los puntos de control, que
## caer cuesta una vida y que cada enemigo se queda en su techo.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/roofs_test.tscn
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes de cada zona.

const LEVEL := "res://scenes/levels/level_07.tscn"
const LEVEL_6 := "res://scenes/levels/level_06.tscn"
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
	await _stairs()
	_open()
	_check(GameManager.level_title() == "Nivel 7: Techos de la Tormenta", "es el nivel 7")
	await _enemies_stay()
	await _wind()
	await _planks()
	await _vent()
	await _ziplines()
	await _bolts()
	await _alley()
	await _checkpoints()
	await _walk()
	await _fall()
	print("roofs_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
	get_tree().quit(fails)


func _open(path := LEVEL) -> void:
	if level:
		level.free()
	GameManager.checkpoint_position = null
	GameManager.level_flags.clear()
	GameManager.reset_health()
	level = load(path).instantiate()
	add_child(level)
	sai = level.get_node("sai")


## El nivel 6 acaba subiendo las escaleras, solo caminando.
func _stairs() -> void:
	_open(LEVEL_6)
	await _frames(2)
	_clear()
	level.get_node("ArenaTanque").free()
	var exit: Node2D = level.get_node("FinDelNivel")
	var stairs: Node2D = level.get_node("Escaleras")
	sai.global_position = stairs.global_position + Vector2(-90, -9)
	await _frames(5)
	_dir(1.0)
	var in_air := 0
	for i in 60 * 6:
		await _frames(1)
		in_air += 0 if sai.is_on_floor() else 1
		if sai.global_position.x > exit.global_position.x + 60.0:
			break
	_check(sai.global_position.y < -90.0 and in_air < 5, "las escaleras se suben caminando (y %d, %d en el aire)" % [sai.global_position.y, in_air])
	_check(not exit.reached, "con el jefe vivo la salida sigue cerrada")
	_dir(0.0)
	sai.global_position = stairs.global_position + Vector2(20, -40)
	exit.open()
	await _frames(20)
	_dir(1.0)
	for i in 60 * 4:
		await _frames(1)
		if exit.reached:
			break
	_dir(0.0)
	_check(exit.reached, "al final de las escaleras termina el nivel 6")
	for i in 120:
		if get_tree().current_scene:
			break
		_check_quiet(sai.global_position.y < -60.0, "Sai no se cae del tejado al terminar")
		await _frames(1)
	var scene := get_tree().current_scene
	_check(scene != null and scene.scene_file_path == LEVEL, "después viene el nivel 7")
	if scene:
		var other: Node2D = scene.get_node("sai")
		await _frames(90)
		_check(other.is_on_floor() and other.auto_walk == 0.0 and other.global_position.y > -12.0 and other.global_position.y < 0.0, "llega caminando al mismo tejado (x %d)" % other.global_position.x)
		scene.free()
	get_tree().current_scene = null


func _enemies_stay() -> void:
	await _frames(3)
	var start := {}
	var names := {}
	for e in level.get_node("enemigos").get_children():
		if e is EnemyBase and not e.is_queued_for_deletion():
			start[e] = e.global_position
			names[e] = str(e.name)
	_check(start.size() == 16, "hay 16 enemigos (%d)" % start.size())
	await _frames(400)
	var lost := []
	for e in start:
		if not is_instance_valid(e) or absf(e.global_position.y - start[e].y) > 30.0:
			lost.append(names[e])
	_check(lost.is_empty(), "ningún enemigo se cae de su techo %s" % str(lost))


## Un salto largo con la ráfaga a favor, sin ella y en contra.
func _wind() -> void:
	_open()
	_clear()
	var far := []
	for w in ["Viento1", "Viento2"]:
		var z: Node2D = level.get_node("Viento/" + w)
		for on in [true, false]:
			sai.global_position = z.global_position + Vector2(z.size.x / 2.0, 10)
			sai.velocity = Vector2.ZERO
			sai.used_double_jump = true
			var x := sai.global_position.x
			for i in 40:
				z.t = z.calm_time + 0.5 if on else 0.1
				if i == 0:
					z.power = 1.0 if on else 0.0
				await _frames(1)
			far.append(sai.global_position.x - x)
	_check(far[0] > 40.0 and absf(far[1]) < 2.0, "la ráfaga a favor empuja (%d px)" % far[0])
	_check(far[2] < -30.0 and absf(far[3]) < 2.0, "la ráfaga en contra echa para atrás (%d px)" % far[2])
	var z: Node2D = level.get_node("Viento/Viento1")
	await _stand("veleta", 30)
	var x := sai.global_position.x
	for i in 60:
		z.t = z.calm_time + 0.5
		await _frames(1)
	_check(sai.global_position.x - x > 5.0 and sai.global_position.x - x < 40.0, "de pie el viento empuja poco (%d px en un segundo)" % (sai.global_position.x - x))


func _planks() -> void:
	_open()
	_clear()
	var p: Node2D = level.get_node("Pasos/Tablones1")
	sai.global_position = p.global_position + Vector2(0, -12)
	await _frames(12)
	_check(sai.is_on_floor(), "los tablones se pisan")
	await _frames(50)
	_check(not sai.is_on_floor(), "y al poco se caen")
	await _stand("tienda", 30)
	await _frames(200)
	_check(not p.shape.disabled, "luego vuelven a su sitio")


func _vent() -> void:
	_open()
	_clear()
	await _stand("respiradero", 150)
	for i in 240:
		_dir(1.0 if sai.global_position.y < _roof("torre_1").y - 14.0 else 0.0)
		await _frames(1)
		if sai.is_on_floor() and sai.global_position.x > _roof("torre_1").x:
			break
	_dir(0.0)
	_check(sai.is_on_floor() and sai.global_position.y < _roof("torre_1").y, "el aire caliente sube a Sai a la torre")


func _ziplines() -> void:
	for z in [["torre_1", "llegada_1"], ["tirolina", "llegada_2"]]:
		_open()
		_clear()
		await _stand(z[0], _width(z[0]) - 20.0)
		var rode := false
		_dir(1.0)
		for i in 60 * 6:
			await _frames(1)
			rode = rode or sai.state == sai.State.ZIP
			if rode and sai.is_on_floor():
				break
		_dir(0.0)
		_check(rode and sai.is_on_floor() and sai.global_position.x > _roof(z[1]).x, "la tirolina lleva de %s a %s" % z)
	# Saltar lo suelta a mitad de camino; un golpe también.
	await _stand("tirolina", 140)
	_dir(1.0)
	for i in 120:
		await _frames(1)
		if sai.state == sai.State.ZIP:
			break
	_dir(0.0)
	await _frames(20)
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	_check(sai.state == sai.State.NORMAL and sai.zip == null and sai.velocity.y < 0.0, "saltar suelta la tirolina")


func _bolts() -> void:
	_open()
	_clear()
	var s: Node2D = level.get_node("Rayos/Rayo1")
	sai.global_position = s.global_position + Vector2(0, -9)
	await _frames(5)
	GameManager.reset_health()
	s.t = s.period - 0.6
	await _frames(20)
	_check(GameManager.health == GameManager.MAX_HEALTH and s.warn.color.a > 0.0, "el rayo avisa antes de caer")
	await _frames(30)
	_check(GameManager.health == GameManager.MAX_HEALTH - 1, "y quita un corazón a quien sigue debajo")


## Entre la torre de agua y la de piedra: solo con saltos de pared.
func _alley() -> void:
	_open()
	_clear()
	await _stand("callejon", 40)
	_dir(1.0)
	await _frames(90)
	_check(sai.global_position.x > _roof("callejon").x + 125.0, "bajo la torre de agua se pasa caminando")
	var ok := await _climb()
	_check(ok, "de pared en pared se llega arriba (y %d)" % sai.global_position.y)


## Sube la torre 2: salta y se impulsa en una pared y en la otra.
func _climb() -> bool:
	var top := _roof("torre_2").y
	var way := 1.0
	for i in 60 * 12:
		if sai.is_on_floor() and sai.global_position.y < top + 2.0:
			break
		_dir(way)
		if sai.wall_lock > 0.0:
			way = float(sai.facing)
			_dir(way)
		if Engine.get_physics_frames() % 8 < 4 and (sai.is_on_floor() or sai.wall_slide and sai.wall_lock <= 0.0):
			Input.action_press("jump")
		elif sai.velocity.y > -20.0 or sai.is_on_floor():
			Input.action_release("jump")
		if sai.global_position.y < top - 12.0:
			way = 1.0
		await _frames(1)
	_dir(0.0)
	Input.action_release("jump")
	return sai.is_on_floor() and sai.global_position.y < top + 2.0


func _checkpoints() -> void:
	_open()
	var spots := []
	for c in level.get_children():
		if str(c.name).begins_with("Checkpoint"):
			spots.append(c.global_position)
	var bad := []
	for at in spots:
		_open()
		level.free()
		GameManager.checkpoint_position = at
		level = load(LEVEL).instantiate()
		add_child(level)
		sai = level.get_node("sai")
		_clear()
		await _frames(30)
		if not sai.is_on_floor() or absf(sai.global_position.y + 8.0 - at.y) > 3.0:
			bad.append(at)
	_check(spots.size() == 8 and bad.is_empty(), "se reaparece de pie en los 8 puntos de control %s" % str(bad))


## De techo en techo hasta el globo.
func _walk() -> void:
	_open()
	await _frames(2)
	_clear()
	level.get_node("killZone").queue_free()
	# El jefe tiene su propia prueba: dragon_test.
	level.get_node("ArenaDragon").free()
	var exit: Node = level.get_node("FinDelNivel")
	exit.locked = false
	GameManager.reset_health()
	var stops := []
	for b in level.get_node("Edificios").get_children():
		stops.append({"x": b.global_position.x, "end": b.global_position.x + b.width, "y": b.global_position.y})
	for p in level.get_node("Pasos").get_children():
		if str(p.name).begins_with("Tablones"):
			stops.append({"x": p.global_position.x - 24.0, "end": p.global_position.x + 24.0, "y": p.global_position.y})
	stops.sort_custom(func(a, b): return a.x < b.x)
	var tower: float = _roof("torre_2").x
	var vent_x: float = level.get_node("Pasos/Respiradero").global_position.x
	var high: float = _roof("torre_1").y
	var hold := 0
	for frame in 60 * 200:
		if exit.reached:
			break
		sai.invuln = 9.0  # los rayos se prueban aparte
		var at := sai.global_position
		if at.y > 90.0:
			_check(false, "Sai cae al vacío en x %d" % at.x)
			break
		if absf(at.x - (tower - 14.0)) < 8.0 and at.y > -80.0:
			hold = 0
			if not await _climb():
				_check(false, "Sai no sube la torre")
				break
			continue
		var i := 0
		while i < stops.size() - 1 and at.x > stops[i].end - 1.0:
			i += 1
		# Si está en un hueco, stops[i] es a donde va; si no, donde está.
		var over: bool = at.x >= stops[i].x
		var goal: Dictionary = stops[mini(i + 1, stops.size() - 1)] if over else stops[i]
		var go := 1.0
		var jump := false
		if absf(at.x - vent_x) < 14.0 and at.y > high - 14.0:
			go = 0.0
		elif sai.is_on_floor():
			var gap: float = goal.x - stops[i].end
			jump = over and gap > 2.0 and gap < 250.0 and at.x > stops[i].end - 7.0 or sai.is_on_wall()
		elif sai.wall_slide:
			jump = true
		elif not over and not sai.used_double_jump and sai.velocity.y > 30.0 and not sai.zip:
			jump = true
		elif not over and sai.used_double_jump and sai.velocity.y > 60.0 and goal.x - at.x > 20.0 and not sai.air_dash_used:
			Input.action_press("dash")
		elif over and sai.velocity.y > 0.0 and at.x > stops[i].end - 22.0 and at.y < stops[i].y:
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
		Input.action_release("dash")
	_dir(0.0)
	Input.action_release("jump")
	_check(exit.reached, "Sai llega al globo del final (x %d)" % sai.global_position.x)
	_check(GameManager.fragments == 0, "los techos no dan fragmento")
	for i in 300:
		if get_tree().current_scene:
			break
		await _frames(1)
	var scene := get_tree().current_scene
	_check(scene != null and scene.scene_file_path == "res://scenes/levels/descent.tscn", "después viene la bajada en globo")
	if scene:
		scene.free()
	get_tree().current_scene = null


func _fall() -> void:
	_open()
	await _frames(2)
	var lives := GameManager.lives
	sai.global_position = Vector2(_roof("salto_1").x - 20.0, 0)
	for i in 300:
		await _frames(1)
		if GameManager.lives < lives:
			break
	_check(GameManager.lives == lives - 1, "caer entre dos techos cuesta una vida")


func _roof(who: String) -> Vector2:
	return level.get_node("Edificios/" + who.to_pascal_case()).global_position


func _width(who: String) -> float:
	return level.get_node("Edificios/" + who.to_pascal_case()).width


func _stand(who: String, dx: float) -> void:
	_dir(0.0)
	sai.velocity = Vector2.ZERO
	sai.global_position = _roof(who) + Vector2(dx, -9)
	await _frames(3)


func _clear() -> void:
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.queue_free()


func _dir(d: float) -> void:
	for a in [["move_right", d], ["move_left", -d]]:
		if a[1] > 0.15:
			Input.action_press(a[0], a[1])
		else:
			Input.action_release(a[0])


func _photos() -> void:
	for s in [["0_escaleras_nivel_6", LEVEL_6, "", 7270, -62], ["1_llegada", LEVEL, "inicio", 60, 0], ["2_viento", LEVEL, "veleta", 92, -36], ["3_comerciante", LEVEL, "tienda", 60, 0],
			["4_tablones", LEVEL, "tienda", 200, -14], ["5_respiradero", LEVEL, "respiradero", 150, -90], ["6_tirolina", LEVEL, "torre_1", 0, 0], ["7_rayos", LEVEL, "rayos_1", 80, 0],
			["8_torres", LEVEL, "callejon", 139, -70], ["9_rafaga", LEVEL, "alto_1", 150, -40], ["10_azotea", LEVEL, "ultimo", 70, 0], ["11_amanecer", LEVEL, "puerta", 70, 0]]:
		_open(s[1])
		# La pelea con el jefe se fotografía en su prueba.
		for a in ["ArenaTanque", "ArenaDragon"]:
			if level.has_node(a):
				level.get_node(a).set_physics_process(false)
		# Solo se dibujan los cuadros de la foto. Necesita --fixed-fps 60.
		RenderingServer.render_loop_enabled = false
		var zip: bool = "tirolina" in s[0]
		var at := Vector2(s[3], s[4] - 9.0) if s[2] == "" else _roof(s[2]) + Vector2(s[3], s[4] - 9.0)
		sai.global_position = at
		sai.invuln = 99.0
		level.get_node("sai/Camera2D").reset_smoothing()
		level.get_node("Ambiente").snap_to(at.x)
		if zip:
			sai.set_physics_process(false)
			var z: Node2D = level.get_node("Pasos/Tirolina7")
			z.set_physics_process(false)
			z.pulley.position = z.direction() * 90.0
			sai.global_position = z.global_position + z.direction() * 90.0 + Vector2(0, z.HANG)
			sai.sprite.play("saltando")
		elif s[4] != 0 and s[2] != "":
			sai.set_physics_process(false)
			sai.sprite.play("saltando")
		for w in get_tree().get_nodes_in_group("viento"):
			w.t = w.calm_time - 0.2
		var bolts := level.get_node_or_null("Rayos")
		if bolts:
			for b in bolts.get_children():
				b.t = b.period - 1.35 - (0.5 if b.get_index() % 2 else 0.0)
		await _frames(74)
		sai.set_physics_process(false)
		sai.sprite.modulate.a = 1.0
		RenderingServer.render_loop_enabled = true
		await _frames(4)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shots.path_join(s[0] + ".png"))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok  " if ok else "  FALLO  ") + what)
	if not ok:
		fails += 1


## Como _check, pero solo dice algo si falla.
func _check_quiet(ok: bool, what: String) -> void:
	if not ok:
		_check(false, what)
