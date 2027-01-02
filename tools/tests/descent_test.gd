extends Node
## Bajada a la Fábrica: el globo sale del final del nivel 7, se lleva a los
## lados y se frena; cada enemigo golpea, se esquiva y se derriba; un bot la
## baja entera, cae al techo cuando el misil revienta el globo, hace el parkour
## y se mete en la chimenea. También los puntos de control y perder en el aire.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/descent_test.tscn
## Con PARTE=<nombre> corre solo esa parte. Con CAPTURAS=<carpeta> (y sin
## --headless) guarda imágenes de cada zona.

const LEVEL := "res://scenes/levels/descent.tscn"
const LEVEL_7 := "res://scenes/levels/level_07.tscn"
const KEYS := ["move_left", "move_right", "jump", "attack", "dash"]
var level: Node2D
var sai: CharacterBody2D
var down: Node2D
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
	var parts := {"salida": _takeoff, "mando": _steering, "minas": _mines, "drones": _rammers, "robots": _gunners, "gruas": _cranes,
		"perder": _lose, "puntos": _checkpoints, "bajar": _whole_way, "parkour": _parkour}
	var only := OS.get_environment("PARTE")
	for p in parts:
		if only == "" or only == p:
			await parts[p].call()
			_release()
	print("descent_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
	get_tree().quit(fails)


func _open(at = null, path := LEVEL) -> void:
	if level:
		level.free()
	_release()
	GameManager.level_flags.clear()
	GameManager.current_level = GameManager.LEVELS.find_custom(func(l): return l.scene == path)
	GameManager.checkpoint_position = at
	GameManager.reset_health()
	level = load(path).instantiate()
	add_child(level)
	sai = level.get_node("sai")
	down = level.get_node_or_null("Bajada")


## Solo el globo, a la altura y, sin nada más en el aire salvo `keep`.
func _fly(y: float, keep := "") -> Node2D:
	_open()
	var foe: Node2D
	for n in level.get_node("Aire").get_children():
		if str(n.name) == keep:
			foe = n
		else:
			n.free()
	down.seat_y = y
	await _frames(1)
	sai.global_position = down.balloon.position
	await _frames(2)
	down.fall = down.FALL_SPEED
	return foe


## Del final del nivel 7 a la bajada.
func _takeoff() -> void:
	_open(null, LEVEL_7)
	await _frames(2)
	level.get_node("ArenaDragon").free()
	for e in level.get_node("enemigos").get_children():
		e.free()
	var exit: Node2D = level.get_node("FinDelNivel")
	sai.global_position = exit.global_position + Vector2(-80, -9)
	await _frames(5)
	Input.action_press("move_right")
	await _frames(40)
	_check(not exit.reached, "con el dragón vivo el globo no sale")
	sai.global_position = exit.global_position + Vector2(-60, -9)
	exit.open()
	for i in 120:
		await _frames(1)
		if exit.reached:
			break
	_release()
	await _frames(60)
	_check(sai.state == sai.State.FLOAT, "Sai se agarra al globo")
	var y := sai.global_position.y
	for i in 300:
		if get_tree().current_scene:
			break
		y = sai.global_position.y
		await _frames(1)
	_check(y < exit.global_position.y - 90.0, "y el globo despega con él (%d px)" % (exit.global_position.y - y))
	var scene := get_tree().current_scene
	_check(scene != null and scene.scene_file_path == LEVEL, "después viene la bajada")
	if scene:
		await _frames(30)
		var other: Node2D = scene.get_node("sai")
		_check(other.state == other.State.FLOAT and GameManager.level_title() == "Bajada a la Fábrica", "que empieza en el aire")
		scene.free()
	get_tree().current_scene = null


func _steering() -> void:
	await _fly(200.0)
	await _frames(40)
	var y := sai.global_position.y
	await _frames(60)
	_check(absf(sai.global_position.y - y - 52.0) < 4.0, "el globo baja solo (%d px en un segundo)" % (sai.global_position.y - y))
	var x := sai.global_position.x
	await _frames(60)
	_check(absf(sai.global_position.x - x - 52.0 * down.slope) < 4.0 and down.slope > 0.4, "y avanza a la derecha (%d px en un segundo)" % (sai.global_position.x - x))
	x = down.sx
	Input.action_press("move_right")
	await _frames(60)
	_check(down.sx > x + 50.0 and sai.facing == 1, "se lleva a la derecha")
	await _frames(240)
	_check(down.sx <= 384.0 - down.MARGIN and down.sx > 340.0, "sin salirse de la pantalla")
	_release()
	Input.action_press("move_left")
	await _frames(20)
	x = down.sx
	Input.action_press("dash")
	await _frames(20)
	_check(down.sx < x - 45.0, "el dash da un empujón")
	_release()
	Input.action_press("jump")
	await _frames(45)
	y = sai.global_position.y
	await _frames(60)
	_check(sai.global_position.y - y < 8.0, "frenando casi deja de bajar")
	_release()
	GameManager.has_bow = true
	GameManager.arrows = 2
	GameManager.equip(GameManager.Weapon.BOW)
	sai.facing = -1
	await _tap("attack")
	await _frames(20)
	_check(GameManager.arrows == 1 and sai.state == sai.State.FLOAT, "también se puede disparar el arco")
	GameManager.has_bow = false
	GameManager.equip(GameManager.Weapon.SWORD)


func _mines() -> void:
	var m := await _fly(250.0, "Mina1")
	var id := m.get_instance_id()
	_put_x(_screen(m))
	await _until(func(): return not is_instance_id_valid(id), 200)
	_check(not is_instance_valid(m) and GameManager.health == 2, "la mina explota contra el globo y quita un corazón")
	m = await _fly(250.0, "Mina1")
	_put_x(_screen(m) + 48.0)
	sai.facing = -1
	await _until(func(): return sai.global_position.y > m.global_position.y - 18.0, 200)
	await _tap("attack")
	await _frames(20)
	_check(not is_instance_valid(m) and GameManager.health == 3, "de un espadazo revienta sin peligro")


func _rammers() -> void:
	var d := await _fly(520.0, "Dron9")
	await _until(func(): return GameManager.health < 3, 400)
	_check(GameManager.health == 2, "el dron de choque golpea a quien no hace nada")
	d = await _fly(520.0, "Dron9")
	await _until(func(): return d.mode == d.AIM and d.mode_t > d.AIM_TIME - d.LOCK_TIME, 300)
	var id := d.get_instance_id()
	Input.action_press("jump")
	await _until(func(): return not is_instance_id_valid(id), 200)
	_release()
	_check(GameManager.health == 3, "frenar a tiempo lo esquiva")
	d = await _fly(520.0, "Dron9")
	await _until(func(): return d.mode == d.RUSH and absf(d.position.x - sai.global_position.x) < 62.0, 300)
	sai.facing = 1
	await _tap("attack")
	await _frames(15)
	_check(not is_instance_valid(d) and GameManager.health == 3, "y un espadazo lo derriba")


func _gunners() -> void:
	var g := await _fly(1140.0, "RobotGlobo13")
	await _until(func(): return GameManager.health < 3, 500)
	_check(GameManager.health == 2, "el robot en globo acierta a quien no se mueve")
	g = await _fly(1140.0, "RobotGlobo13")
	# Lo persigue y le pega; también rompe sus bolas.
	for i in 60 * 14:
		if not is_instance_valid(g) or g.dead:
			break
		_go_to(g.position.x - 34.0 * g.side)
		if i % 24 == 0 and absf(g.position.x - sai.global_position.x) < 60.0:
			sai.facing = g.side
			Input.action_press("attack")
		elif i % 24 == 4:
			Input.action_release("attack")
		await _frames(1)
	_check(not is_instance_valid(g) or g.dead, "persiguiéndolo se le derriba")


func _cranes() -> void:
	var c := await _fly(700.0, "Grua15")
	_put_x(100.0)
	await _until(func(): return sai.global_position.y > c.global_position.y + 130.0, 400)
	_check(GameManager.health == 2 and down.sx > 130.0, "la grúa golpea una sola vez y aparta el globo (%d corazones)" % GameManager.health)
	c = await _fly(700.0, "Grua15")
	_put_x(300.0)
	await _until(func(): return sai.global_position.y > c.global_position.y + 130.0, 400)
	_check(GameManager.health == 3, "por su hueco se pasa bien")


func _lose() -> void:
	var c := await _fly(700.0, "Grua15")
	_put_x(100.0)
	GameManager.health = 1
	var lives := GameManager.lives
	await _until(func(): return GameManager.lives < lives, 500)
	_check(GameManager.lives == lives - 1 and is_instance_valid(c), "sin corazones se pierde una vida")
	GameManager.lives = 3


func _checkpoints() -> void:
	await _fly(1765.0)
	await _until(func(): return down.saved, 60)
	var at = GameManager.checkpoint_position
	_open(at)
	await _frames(20)
	_check(at != null and sai.state == sai.State.FLOAT and absf(sai.global_position.y - at.y) < 30.0, "a media bajada se reaparece en el globo")
	for c in ["Checkpoint1", "Checkpoint2", "Checkpoint3"]:
		_open()
		at = level.get_node(c).global_position
		_open(at)
		await _frames(30)
		_check(sai.is_on_floor() and sai.state == sai.State.NORMAL and not level.has_node("Globo") and sai.global_position.distance_to(at) < 20.0, "%s: de pie en el techo, sin globo" % c)


## Un piloto que solo esquiva baja hasta el final.
func _whole_way() -> void:
	_open()
	var hearts := 0
	await _frames(3)
	var t := 0
	while down.mode == down.FLY and t < 60 * 120:
		t += 1
		_pilot(t)
		await _frames(1)
		if GameManager.health < 3:
			hearts += 3 - GameManager.health
			var near := get_tree().get_nodes_in_group("peligro_globo") + get_tree().get_nodes_in_group("orbes")
			near.sort_custom(func(a, b): return a.global_position.distance_to(sai.global_position) < b.global_position.distance_to(sai.global_position))
			print("    golpe a y %d x %d, cerca de %s" % [sai.global_position.y, sai.global_position.x, near.slice(0, 2).map(func(n): return str(n.name) if not n.is_in_group("gruas") else "grua")])
			GameManager.reset_health()
	_release()
	print("    bajada: %d s, %d golpes" % [t / 60.0, hearts])
	_check(down.mode != down.FLY, "la bajada llega hasta la fábrica")
	# Con el misil en camino sigue bajando, aunque se intente frenar.
	Input.action_press("jump")
	var slowest := INF
	var from_y := sai.global_position.y
	while down.mode == down.AMBUSH:
		var y := sai.global_position.y
		await _frames(1)
		if down.mode == down.AMBUSH:
			slowest = minf(slowest, (sai.global_position.y - y) * 60.0)
	_release()
	_check(slowest > 20.0, "el globo no se para hasta que el misil lo revienta (%d px/s lo más lento, %d px)" % [slowest, sai.global_position.y - from_y])
	_check(hearts <= 5, "y esquivando se pierden pocos corazones (%d)" % hearts)
	await _until(func(): return sai.state == sai.State.NORMAL and sai.is_on_floor(), 300)
	_check(absf(sai.global_position.y - 2992.0) < 4.0, "el misil revienta el globo y Sai cae en el techo")
	await _frames(100)
	_check(not level.has_node("Globo") and get_tree().get_nodes_in_group("aire").is_empty(), "no queda nada del aire")
	_check(level.get_node("sai/Camera2D").zoom == Vector2(4, 4), "la cámara vuelve a la de siempre")


## Busca la x con menos peligro cerca y por debajo; ataca lo que tiene al lado.
func _pilot(t: int) -> void:
	var me := sai.global_position
	var best: float = down.sx
	var cost := INF
	var brake := false
	var hit := 0
	for k in 25:
		var x := 40.0 + k * 12.6
		var c := absf(x - down.sx) * 0.12 + absf(x - 192.0) * 0.02
		for n in get_tree().get_nodes_in_group("peligro_globo"):
			var dy: float = n.global_position.y - me.y
			if dy < -100.0 or dy > 150.0:
				continue
			if n.is_in_group("gruas"):
				# La tela va más alta que Sai: al brazo de la derecha llega antes.
				var tip: float = _screen(n) + n.side * (n.length + n.swing)
				if (tip - x) * n.side > (-34.0 if n.side > 0 else -84.0):
					c += 100.0
			elif absf(_screen(n) - x) < 48.0:
				c += 60.0
		if c < cost:
			cost = c
			best = x
	for n in get_tree().get_nodes_in_group("aire"):
		var d: Vector2 = n.global_position - me
		if not n.awake or n.dead:
			continue
		if "passes" in n and (n.mode == n.AIM and n.mode_t > 0.45 or n.mode == n.RUSH):
			brake = true
		if absf(d.x) < 62.0 and absf(d.y) < 34.0:
			hit = 1 if d.x > 0.0 else -1
	for o in get_tree().get_nodes_in_group("orbes"):
		var d: Vector2 = o.global_position - me
		if d.length() < 50.0:
			hit = 1 if d.x > 0.0 else -1
	_go_to(down.left() + best)
	_hold("jump", brake)
	if hit != 0 and t % 22 == 0:
		sai.facing = hit
		Input.action_press("attack")
	elif t % 22 == 3:
		Input.action_release("attack")


## De techo en techo hasta la chimenea.
func _parkour() -> void:
	_open()
	var start: Vector2 = level.get_node("Checkpoint1").global_position
	_open(start)
	for e in level.get_node("enemigos").get_children():
		e.free()
	await _frames(20)
	# El primer hueco.
	await _jump_to(_roof("paso").x + 20.0)
	_check(_standing("paso"), "se salta al segundo techo")
	# El gancho.
	_hold("move_right", true)
	await _until(func(): return sai.global_position.x > _roof("paso").x + 92.0, 200)
	await _tap("jump", 18)
	await _until(func(): return sai.state == sai.State.SWING, 90)
	_check(sai.state == sai.State.SWING, "Sai se cuelga del gancho")
	await _until(func(): return sai.swing_angle > 0.55 and sai.swing_vel > 0.0, 400)
	await _tap("jump")
	await _until(func(): return sai.velocity.y > 0.0, 60)
	await _tap("jump", 15)
	await _until(func(): return sai.is_on_floor(), 200)
	_release()
	_check(_standing("fuegos"), "y llega al techo de los fuegos (x %d)" % sai.global_position.x)
	# Los chorros de fuego: queman, pero avisan.
	var fire: Node2D = level.get_node("Pasos/Fuego3")
	sai.global_position = fire.global_position + Vector2(0, -9)
	sai.invuln = 0.0
	GameManager.reset_health()
	await _until(func(): return GameManager.health < 3, 240)
	_check(GameManager.health == 2, "el fuego quema")
	# Las rejillas.
	sai.global_position = _roof("fuegos") + Vector2(140, -9)
	await _frames(20)
	await _jump_to(level.get_node("Pasos/Rejilla4").global_position.x)
	_check(sai.is_on_floor(), "se pisa la primera rejilla")
	await _jump_to(level.get_node("Pasos/Rejilla5").global_position.x)
	await _jump_to(_roof("rejillas").x + 24.0)
	_check(_standing("rejillas"), "y se cruzan las dos")
	await _walk_to(_roof("rejillas").x + 122.0)
	await _jump_to(_roof("caldera").x + 24.0)
	_check(_standing("caldera"), "se llega a la caldera")
	# De pared en pared.
	await _walk_to(_roof("caldera").x + 137.0)
	var ok := await _climb(_roof("torre").y)
	_check(ok, "de pared en pared se sube a la torre (y %d)" % sai.global_position.y)
	# El aire caliente y la chimenea.
	var chimney: Node2D = level.get_node("Chimenea")
	_hold("move_right", true)
	await _until(func(): return chimney.inside, 400)
	_release()
	_check(chimney.inside, "el aire caliente lo sube y se mete en la chimenea")
	var sank := 0.0
	for i in 240:
		if get_tree().current_scene:
			break
		sank = sai.global_position.y - chimney.global_position.y
		await _frames(1)
	_check(sank > 90.0, "cae por dentro (%d px)" % sank)
	var scene := get_tree().current_scene
	_check(scene != null and scene.scene_file_path == GameManager.CREDITS_SCENE, "y termina la escena")
	_check(GameManager.fragments == 0, "sin fragmento")
	if scene:
		scene.free()
	get_tree().current_scene = null


## Corre hacia x y salta en el borde; con doble salto si hace falta.
func _jump_to(x: float) -> void:
	var dir := signf(x - sai.global_position.x)
	_hold("move_right" if dir > 0.0 else "move_left", true)
	await _until(func(): return not _ground_ahead(dir), 300)
	Input.action_press("jump")
	var second := false
	for i in 150:
		await _frames(1)
		if sai.velocity.y > 0.0 and not second and absf(x - sai.global_position.x) > 30.0:
			second = true
			Input.action_release("jump")
			await _frames(1)
			Input.action_press("jump")
		if (x - sai.global_position.x) * dir < 6.0:
			_hold("move_right" if dir > 0.0 else "move_left", false)
		if i > 5 and sai.is_on_floor():
			break
	_release()
	await _frames(6)


func _ground_ahead(dir: float) -> bool:
	var from := sai.global_position + Vector2(dir * 7.0, 0)
	return not sai.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 30), 1)).is_empty()


func _walk_to(x: float) -> void:
	for i in 400:
		if absf(x - sai.global_position.x) < 3.0:
			break
		_go_to(x)
		await _frames(1)
	_release()
	await _frames(12)


func _climb(top: float) -> bool:
	var way := 1.0
	for i in 60 * 12:
		if sai.is_on_floor() and sai.global_position.y < top + 2.0:
			break
		if sai.wall_lock > 0.0:
			way = float(sai.facing)
		_hold("move_right", way > 0.0)
		_hold("move_left", way < 0.0)
		if Engine.get_physics_frames() % 8 < 4 and (sai.is_on_floor() or sai.wall_slide and sai.wall_lock <= 0.0):
			Input.action_press("jump")
		elif sai.velocity.y > -20.0 or sai.is_on_floor():
			Input.action_release("jump")
		if sai.global_position.y < top - 12.0:
			way = 1.0
		await _frames(1)
	_release()
	return sai.is_on_floor() and sai.global_position.y < top + 2.0


func _standing(who: String) -> bool:
	var b: Node2D = level.get_node("Edificios/" + who.to_pascal_case())
	var d: Vector2 = sai.global_position - b.global_position
	return sai.is_on_floor() and d.x > -6.0 and d.x < b.width + 6.0 and absf(d.y + 8.0) < 4.0


func _roof(who: String) -> Vector2:
	return level.get_node("Edificios/" + who.to_pascal_case()).global_position


## Pone a Sai en esa x de la pantalla.
func _put_x(x: float) -> void:
	down.sx = x
	down.balloon.position.x = down.left() + x
	down.vx = 0.0
	sai.global_position.x = down.balloon.position.x


## En qué x de la pantalla estará algo quieto cuando Sai llegue a su altura.
func _screen(n: Node2D) -> float:
	return n.global_position.x - down.left(n.global_position.y)


func _go_to(x: float) -> void:
	var d := x - sai.global_position.x
	_hold("move_right", d > 3.0)
	_hold("move_left", d < -3.0)


func _hold(key: String, on: bool) -> void:
	if on:
		Input.action_press(key)
	else:
		Input.action_release(key)


func _tap(key: String, time := 3) -> void:
	Input.action_press(key)
	await _frames(time)
	Input.action_release(key)
	await _frames(1)


func _release() -> void:
	for k in KEYS:
		Input.action_release(k)


func _until(done: Callable, limit: int) -> void:
	for i in limit:
		if done.call():
			return
		await _frames(1)


## Fotos: altura de la bajada (con el bot esquivando) o sitio del techo.
func _photos() -> void:
	_open(null, LEVEL_7)
	level.get_node("ArenaDragon").free()
	level.get_node("enemigos").free()
	var exit: Node2D = level.get_node("FinDelNivel")
	sai.global_position = exit.global_position + Vector2(-50, -9)
	level.get_node("sai/Camera2D").reset_smoothing()
	await _skip(40)
	await _shot("0_globo_nivel_7")
	_open()
	RenderingServer.render_loop_enabled = false
	var t := 0
	for s in [["1_bajada", 130], ["2_minas", 395], ["4_gruas", 830], ["5_robot_en_globo", 1250], ["6_grua_movil", 1500], ["7_llega_la_fabrica", 2290], ["8_cerca", 2610]]:
		while sai.global_position.y < s[1] and t < 9000:
			t += 1
			_pilot(t)
			await _frames(1)
			GameManager.reset_health()
		await _shot(s[0])
	while down.mode == down.FLY:
		t += 1
		_pilot(t)
		await _frames(1)
		GameManager.reset_health()
	_release()
	await _frames(74)
	await _shot("9_misil")
	await _until(func(): return sai.state == sai.State.NORMAL, 200)
	await _frames(6)
	await _shot("10_revienta")
	await _skip(120)
	await _shot("11_techo")
	for s in [["12_gancho", "paso", 130, -20], ["13_fuegos", "fuegos", 40, 0], ["14_rejillas", "rejillas", -60, -30], ["15_caldera", "caldera", 137, -80], ["16_chimenea", "torre", 46, -110]]:
		_open(_roof(s[1]))
		await _frames(3)
		sai.global_position = _roof(s[1]) + Vector2(s[2], s[3] - 9.0)
		sai.velocity = Vector2.ZERO
		level.get_node("sai/Camera2D").reset_smoothing()
		if s[3] != 0:
			sai.set_physics_process(false)
			sai.sprite.play("saltando")
		await _skip(80)
		await _shot(s[0])
		if s[0] == "12_gancho":
			# De más lejos, para ver la grúa entera con su pilar.
			level.get_node("sai/Camera2D").zoom = Vector2(2.6, 2.6)
			await _skip(5)
			await _shot("12_grua_entera")


func _skip(n: int) -> void:
	RenderingServer.render_loop_enabled = false
	await _frames(n)


func _shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(n + ".png"))
	RenderingServer.render_loop_enabled = false


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok  " if ok else "  FALLO  ") + what)
	if not ok:
		fails += 1
