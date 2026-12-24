extends Node
## Prueba del tramo a caballo: un bot monta a Lucero, salta los obstáculos
## (con saltos largos y con toques cortos) y los barrancos, ataca a los voladores y llega a las puertas del castillo sin
## perder corazones. También: chocar quita uno sin bajarlo del caballo, un
## barranco quita una vida, y al reaparecer en un checkpoint Lucero lo espera.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/ride_test.tscn
## Con -- paseo solo hace el recorrido (para grabarlo con --write-movie).
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes.

const RIDE := "res://scenes/levels/ride.tscn"

var level: Node2D
var sai: CharacterBody2D
var horse: Node2D
var fails := 0
var shots := OS.get_environment("CAPTURAS")
var hits := 0
var expect_death := false


func _ready() -> void:
	var idx := -1
	for i in GameManager.LEVELS.size():
		if GameManager.LEVELS[i].scene == RIDE:
			idx = i
	_check(idx == 3 and GameManager.LEVELS[4].scene.ends_with("level_04.tscn"), "va justo antes del nivel 4")
	GameManager.current_level = idx
	_check(GameManager.level_title() == "Camino al Castillo", "el tramo no lleva número")
	GameManager.current_level = 4
	_check(GameManager.level_title().begins_with("Nivel 4:"), "el castillo sigue siendo el nivel 4")
	GameManager.health_changed.connect(func(v, _m): if v < GameManager.MAX_HEALTH: hits += 1)
	# Si Sai muere sin querer se recargaría la escena: mejor terminar aquí.
	GameManager.lives_changed.connect(func(v):
		# Con 50 monedas también cambia, pero sube.
		if expect_death or v >= GameManager.MAX_LIVES:
			return
		print("ride_test: FALLO, Sai perdió una vida")
		get_tree().quit(1))
	await _full_ride()
	if "paseo" in OS.get_cmdline_user_args():
		get_tree().quit(fails)
		return
	await _passive()
	await _respawn()
	await _flow()
	print("ride_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
	get_tree().quit(fails)


func _load(checkpoint = null) -> void:
	for a in ["move_right", "jump", "attack"]:
		Input.action_release(a)
	if level:
		level.free()
	GameManager.current_level = 3
	GameManager.level_flags.clear()
	GameManager.checkpoint_position = checkpoint
	GameManager.reset_health()
	hits = 0
	level = load(RIDE).instantiate()
	add_child(level)
	sai = level.get_node("sai")
	horse = level.get_node("Lucero")
	await _frames(3)


func _full_ride() -> void:
	await _load()
	var total := get_tree().get_nodes_in_group("enemigos").size()
	var killed := [0]
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.died.connect(func(): killed[0] += 1)
	await _frames(40)
	await _shot("01_lucero_espera")
	var x0 := sai.global_position.x
	await _frames(20)
	_check(not sai.is_riding() and absf(sai.global_position.x - x0) < 1.0, "antes de montar nada se mueve solo")
	Input.action_press("move_right")
	var f := 0
	while not sai.is_riding() and f < 300:
		f += 1
		await _frames(1)
	Input.action_release("move_right")
	_check(sai.is_riding(), "al tocar a Lucero, Sai se monta")
	x0 = sai.global_position.x
	await _frames(60)
	_check(sai.global_position.x > x0 + 80.0, "el caballo galopa solo, sin pulsar nada")
	var pics := {30: "02_galope", 41: "03_salto_obstaculo", 155: "04_murcielagos", 241: "05_barranco", 310: "06_gargola", 366: "07_tormenta"}
	var hold := 0
	var swing := 0
	var jumps := 0
	var frame := 0
	while sai.is_riding() and frame < 60 * 90:
		frame += 1
		if OS.get_environment("TRACE") != "" and (frame % 10 == 0 or hits > 0):
			print("tr %d x %.0f y %.1f v %s piso %s hits %d" % [frame, sai.global_position.x, sai.global_position.y, sai.velocity.round(), sai.is_on_floor(), hits])
		hold = maxi(hold - 1, 0)
		swing = maxi(swing - 1, 0)
		if hold == 0 and Input.is_action_pressed("jump"):
			Input.action_release("jump")
		if swing < 18 and Input.is_action_pressed("attack"):
			Input.action_release("attack")
		if sai.is_on_floor() and hold == 0 and _must_jump():
			Input.action_press("jump")
			hold = 26 if jumps % 2 == 0 or not _obstacle_ahead() else 2
			jumps += 1
		if swing == 0 and _foe_near():
			Input.action_press("attack")
			swing = 24
		await _frames(1)
		var col := int(sai.global_position.x / 16)
		if pics.has(col):
			await _shot(pics[col])
			pics.erase(col)
	Input.action_release("jump")
	Input.action_release("attack")
	print("info  %.1f s de galope, %d golpes, %d de %d voladores vencidos, %d monedas" % [frame / 60.0, hits, killed[0], total, GameManager.coins])
	_check(not sai.is_riding() and horse.mode == horse.DONE, "llega a las puertas y se baja")
	_check(hits == 0, "se puede pasar sin perder corazones")
	_check(killed[0] == total, "todos los voladores se pueden vencer a caballo")
	await _frames(70)
	_check(absf(sai.global_position.x - horse.global_position.x) < 60.0 and sai.is_on_floor(), "Sai queda de pie junto a Lucero")
	await _shot("08_puertas_castillo")


## Sin tocar nada: choca, pierde un corazón y sigue montado; al final cae.
func _passive() -> void:
	await _load()
	sai.global_position.x = horse.global_position.x - 10
	await _frames(10)
	var f := 0
	while hits == 0 and f < 900:
		f += 1
		await _frames(1)
	_check(hits == 1 and sai.is_riding(), "chocar quita un corazón pero no lo baja del caballo")
	await _frames(90)
	_check(sai.velocity.x > 140.0, "el caballo recupera la velocidad")
	sai.set("invuln", 0.0)
	expect_death = true
	sai.global_position.x = 236 * 16
	var fell := false
	for i in 200:
		await _frames(1)
		if sai.state == sai.State.DEAD:
			fell = true
			break
	_check(fell, "caer en un barranco cuesta una vida")


func _respawn() -> void:
	for n in ["Checkpoint1", "Checkpoint2"]:
		await _load()
		var cp: Vector2 = level.get_node(n).global_position
		await _load(cp)
		_check(absf(horse.global_position.x - sai.global_position.x) < 60.0, "%s: Lucero espera al lado" % n)
		Input.action_press("move_right")
		await _frames(60)
		Input.action_release("move_right")
		_check(sai.is_riding(), "%s: se vuelve a montar" % n)
	level.free()
	level = null


## Nivel 3 -> historia -> camino -> nivel 4, sin fragmento de más.
func _flow() -> void:
	get_tree().current_scene = null
	GameManager.current_level = 2
	GameManager.fragments = 2
	GameManager.complete_level()
	_check(GameManager._after_story == RIDE and GameManager.fragments == 3, "al terminar el nivel 3 empieza el camino")
	GameManager.complete_level()
	await _frames(20)
	var scene := get_tree().current_scene
	_check(scene != null and scene.scene_file_path.ends_with("level_04.tscn"), "al terminar el camino empieza el nivel 4")
	_check(GameManager.fragments == 3, "el camino no da fragmento")


func _obstacle_ahead() -> bool:
	var x := sai.global_position.x
	for o in get_tree().get_nodes_in_group("obstaculos"):
		var d: float = o.global_position.x - x
		if d > 0.0 and d < 56.0:
			return true
	return false


func _must_jump() -> bool:
	if _obstacle_ahead():
		return true
	var x := sai.global_position.x
	var space := sai.get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(Vector2(x + 30, sai.global_position.y), Vector2(x + 30, 150))
	q.collision_mask = 1
	return space.intersect_ray(q).is_empty()


func _foe_near() -> bool:
	for e in get_tree().get_nodes_in_group("enemigos"):
		var d: Vector2 = e.global_position - sai.global_position
		if e.visible and not e.dead and d.x > 0.0 and d.x < 48.0 and d.y > -48.0:
			return true
	return false


func _shot(n: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(n + ".png"))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok  " if ok else "  FALLO ") + what)
	if not ok:
		fails += 1
