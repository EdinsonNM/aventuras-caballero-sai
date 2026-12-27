extends Node
## Dragón Mecánico, jefe del nivel 7. Primera forma, volando: bolas que la
## espada apaga, fuego a ras del suelo, vuelos rasantes y rayos, con el último
## le cae a él. Solo recibe daño en la cabeza. Segunda forma: pierde las alas,
## sale otra barra, muerde, salta con ondas de choque y echa fuego. Al final un
## bot lo vence entero.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/dragon_test.tscn
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes.

const LEVEL := "res://scenes/levels/level_07.tscn"
## Sobre la pérgola y sobre el depósito de la izquierda (centro de Sai).
const HIGH := Vector2(192, -110)
const LOW := Vector2(82, -56)
var level: Node2D
var sai: CharacterBody2D
var arena: Node2D
var boss: Node2D
var fails := 0
## Mientras se prueba un ataque, el dragón no empieza otro por su cuenta.
var hold := true
var shots := OS.get_environment("CAPTURAS")


func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	# Solo se dibujan los cuadros de las fotos. Necesita --fixed-fps 60.
	RenderingServer.render_loop_enabled = shots == ""
	_open()
	await _intro()
	await _armor()
	await _balls()
	await _fire()
	await _dive()
	await _storm()
	await _phase()
	await _second_form()
	await _defeat()
	level.free()
	if shots == "":
		await _duel()
	print("dragon_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
	get_tree().quit(fails)


func _open() -> void:
	GameManager.current_level = GameManager.LEVELS.find_custom(func(l): return l.scene == LEVEL)
	GameManager.checkpoint_position = null
	GameManager.level_flags.clear()
	GameManager.reset_health()
	level = load(LEVEL).instantiate()
	add_child(level)
	sai = level.get_node("sai")
	arena = level.get_node("ArenaDragon")
	boss = arena.get_node("Dragon")
	level.get_node("enemigos").free()


func _intro() -> void:
	_check(level.get_node("FinDelNivel").locked, "la puerta empieza cerrada")
	await _place(20)
	level.get_node("sai/Camera2D").reset_smoothing()
	level.get_node("Ambiente").snap_to(sai.global_position.x)
	await _frames(30)
	_check(not arena.started and not boss.body.visible, "no sale antes de tiempo")
	await _place(70)
	await _frames(20)
	_check(arena.started and arena.wall.visible, "al entrar se cierra el muro")
	await _frames(200)
	_check(boss.mode == boss.HOVER and boss.position.x > 250.0, "llega volando por la derecha")
	_check(GameManager.current_track.ends_with("dragon_mecanico.ogg"), "suena su música")
	await _shot("1_llega")
	# Se sube a lo alto saltando.
	await _place(82)
	await _double_jump(0.0, 82)
	_check(sai.is_on_floor() and sai.global_position.y < arena.global_position.y - 50.0, "se sube al depósito")
	await _double_jump(1.0, 185)
	_check(sai.is_on_floor() and sai.global_position.y < arena.global_position.y - 100.0, "y de ahí a la pérgola")
	await _place(230)
	await _double_jump(-1.0, 200)
	_check(sai.is_on_floor() and sai.global_position.y < arena.global_position.y - 100.0, "a la pérgola también se llega desde el suelo (%d)" % (sai.global_position.y - arena.global_position.y))


func _armor() -> void:
	await _calm()
	boss.take_damage(2, boss.global_position)
	_check(boss.hp == boss.max_hp and boss.clanks > 0, "en el cuerpo rebotan los golpes")
	boss.part.take_damage(2, boss.global_position)
	_check(boss.hp == boss.max_hp - 2, "en la cabeza le duelen")


func _balls() -> void:
	var r := []
	for cut in [false, true]:
		await _calm()
		await _place(110)
		_fresh()
		boss.start_attack("balls")
		boss.shots_left = 1
		for i in 260:
			if cut:
				_swing_at_shots()
			await _frames(1)
			if not cut and i == 80:
				await _shot("2_bolas_de_fuego")
		_release()
		r.append(GameManager.MAX_HEALTH - GameManager.health)
	_check(r[0] == 1, "la bola de fuego quema a quien no hace nada")
	_check(r[1] == 0, "un espadazo la apaga")


## Repite un ataque con Sai en varios sitios; devuelve los daños.
func _try(what: String, frames: int, places: Array, shot_at := -1, shot := "", prepare := Callable()) -> Array:
	var hurt := []
	for at: Vector2 in places:
		await _calm()
		_no_potions()
		sai.velocity = Vector2.ZERO
		sai.global_position = arena.global_position + at
		await _frames(5)
		_fresh()
		boss.start_attack(what)
		for i in frames:
			if prepare.is_valid():
				prepare.call()
			await _frames(1)
			if i == shot_at and at == places[-1]:
				await _shot(shot)
		hurt.append(GameManager.MAX_HEALTH - GameManager.health)
	return hurt


func _fire() -> void:
	var r: Array = await _try("fire", 250, [Vector2(110, -9), HIGH, LOW], 178, "3_fuego_en_el_suelo")
	_check(r[0] >= 1, "el fuego quema a quien está en el suelo")
	_check(r[1] == 0 and r[2] == 0, "subido a algo no le llega")
	_check(boss.mode == boss.REST or boss.mode == boss.HOVER, "después descansa")
	await _calm()
	boss.start_attack("fire")
	for i in 400:
		await _frames(1)
		if boss.mode == boss.REST:
			break
	await _frames(12)
	var hp: int = boss.hp
	sai.global_position = arena.global_position + Vector2(boss.position.x + boss.part.position.x + boss.face * 34.0, -9)
	sai.velocity = Vector2.ZERO
	await _frames(2)
	sai.facing = -boss.face
	await _press("attack")
	_check(boss.hp < hp, "mientras descansa, la espada llega a la cabeza")


func _dive() -> void:
	for d in [[boss.DIVE_LOW, HIGH, "bajo"], [boss.DIVE_HIGH, Vector2(192, -9), "alto"]]:
		var force := func(): if boss.mode == boss.DIVE_WARN: boss.dive_y = d[0]
		var bad := Vector2(192, -9) if d[2] == "bajo" else HIGH
		var r: Array = await _try("dive", 250, [bad, d[1]], 142, "4_vuelo_%s" % d[2], force)
		_check(r[0] == 1 and r[1] == 0, "el vuelo %s golpea, y se esquiva desde el otro sitio %s" % [d[2], r])


func _storm() -> void:
	await _calm()
	await _place(60)
	_fresh()
	boss.start_attack("storm")
	var hit := false
	for i in 500:
		await _frames(1)
		if i == 175:
			await _shot("5_rayos")
		if GameManager.health < GameManager.MAX_HEALTH:
			hit = true
		if boss.mode == boss.STUN:
			break
	_check(hit, "los rayos dañan a quien no se mueve de la marca")
	_check(boss.mode == boss.STUN and boss.position.y == boss.STAND_Y, "el último le cae a él y queda mareado en el suelo")
	await _frames(30)
	await _shot("6_mareado")
	var hp: int = boss.hp
	_fresh()
	await _place(boss.position.x + boss.part.position.x + boss.face * 34.0)
	sai.facing = -boss.face
	await _frames(10)
	for k in 3:
		await _press("attack")
		await _frames(8)
	_check(boss.hp <= hp - 3 and GameManager.health == GameManager.MAX_HEALTH, "mareado se le pega sin peligro (%d de daño)" % (hp - boss.hp))
	boss.hit_head(boss.STUN_LIMIT, sai.global_position)
	_check(boss.mode != boss.STUN or boss.hp <= boss.max_hp / 2, "con mucho daño se levanta antes")


func _phase() -> void:
	await _calm()
	_no_potions()
	if boss.phase == 1:
		boss.hit_head(maxi(1, boss.hp - boss.max_hp / 2), sai.global_position)
	_check(boss.phase == 2, "a media barra se enfurece")
	boss.hp = boss.max_hp / 2
	hold = false
	boss.timer = 0.0
	var seen := {}
	for i in 60 * 45:
		await _frames(1)
		sai.invuln = 99.0
		seen[boss.last_attack] = true
	_check(seen.size() >= 4, "va cambiando de ataque %s" % [seen.keys()])
	hold = true


func _second_form() -> void:
	await _calm()
	_no_potions()
	await _place(60)
	boss.hit_head(99, sai.global_position)
	_check(not boss.dead and boss.form == 2, "sin barra no muere: segunda forma")
	sai.invuln = 99.0
	await _frames(52)
	await _shot("7_pierde_las_alas")
	await _frames(110)
	_check(not boss.wings[0].visible and not boss.wings[1].visible, "pierde las dos alas")
	_check(boss.hp == boss.rage_hp and _potions() == 1, "aparece otra barra llena y una poción")
	await _frames(60)
	_check(boss.position.y == boss.STAND_Y, "está de pie en el suelo")
	var r: Array = await _try("bite", 130, [Vector2(140, -9)], 82, "8_mordisco")
	_check(r[0] == 1, "muerde a quien se queda delante")
	await _calm()
	await _place(60)
	_fresh()
	boss.start_attack("bite")
	for i in 400:
		await _frames(1)
		if boss.mode == boss.STUCK:
			break
	_check(boss.mode == boss.STUCK, "y se le clavan los dientes")
	boss._ready_up(9.0)
	# Salto al otro lado y ondas de choque.
	await _calm()
	boss.position.x = boss._side_x(1)
	await _place(190)
	_fresh()
	boss.start_attack("leap")
	var side: int = boss._side()
	var waves := 0
	for i in 200:
		await _frames(1)
		waves = maxi(waves, get_tree().get_nodes_in_group("ondas_choque").size())
		if waves == 2 and i == 95:
			await _shot("9_salto_y_ondas")
	_check(boss._side() == -side and waves == 2, "salta al otro lado y lanza dos ondas")
	_check(GameManager.health == GameManager.MAX_HEALTH - 1, "la onda daña a quien no salta (%d)" % GameManager.health)
	r = await _try("fire", 200, [Vector2(190, -9), HIGH])
	_check(r[0] >= 1 and r[1] == 0, "a pie también echa fuego")


func _defeat() -> void:
	await _calm()
	sai.invuln = 99.0
	var done := {"v": false}
	boss.defeated.connect(func(): done.v = true)
	boss.hit_head(99, sai.global_position)
	await _frames(50)
	await _shot("10_explota")
	for i in 300:
		if done.v:
			break
		await _frames(1)
	_check(done.v and boss.dead, "el dragón cae")
	await _frames(100)
	var exit: Node2D = level.get_node("FinDelNivel")
	_check(not exit.locked and not is_instance_valid(boss.barrier), "se abre la puerta")
	await _place(300)
	Input.action_press("move_right")
	for i in 60 * 12:
		if exit.reached:
			break
		await _frames(1)
	Input.action_release("move_right")
	_check(exit.reached, "Sai camina hasta la puerta y termina el nivel")


## Un bot pelea entero solo con la espada: comprueba que se puede ganar así y
## cuenta los golpes que se lleva (no muere: recupera la vida).
func _duel() -> void:
	hold = false
	_open()
	await _place(70)
	await _frames(100)
	var lost := 0
	var secs := 0.0
	var prev := GameManager.health
	while not boss.dead and secs < 300.0:
		_bot()
		await _frames(1)
		secs += 1.0 / 60.0
		if GameManager.health < prev:
			lost += prev - GameManager.health
		if GameManager.health < 2:
			GameManager.reset_health()
		prev = GameManager.health
	_release()
	_check(boss.dead, "un bot lo vence en %d s (pierde %d corazones)" % [secs, lost])


func _bot() -> void:
	_release()
	var at := sai.global_position - arena.global_position
	if _swing_at_shots():
		return
	# Cabeza abajo y quieto: a pegarle.
	if boss.mode in [boss.REST, boss.STUN, boss.STUCK]:
		var head: float = boss.position.x + boss.part.position.x
		var want: float = head + boss.face * 34.0
		sai.facing = -boss.face
		if absf(want - at.x) > 9.0:
			Input.action_press("move_right" if want > at.x else "move_left")
		elif Engine.get_physics_frames() % 16 < 3:
			Input.action_press("attack")
		return
	for w in get_tree().get_nodes_in_group("ondas_choque"):
		if absf(w.position.x - at.x) < 34.0:
			Input.action_press("jump")
			return
	# Arriba con el fuego y el vuelo bajo; abajo con el vuelo alto.
	if boss.mode in [boss.FIRE_GO, boss.FIRE_WARN, boss.FIRE] or boss.mode in [boss.DIVE_WARN, boss.DIVE] and boss.dive_y == boss.DIVE_LOW:
		_climb_up(at)
		return
	# Los rayos: no quedarse quieto.
	var way := 0.0
	for s in get_tree().get_nodes_in_group("rayos"):
		if s.once and absf(s.position.x - at.x) < 24.0:
			way = 1.0 if at.x > s.position.x and at.x < 340.0 or at.x < 40.0 else -1.0
	# Lejos de los dientes.
	if boss.mode in [boss.BITE_WARN, boss.BITE]:
		way = 1.0 if boss.face > 0 else -1.0
	if way != 0.0:
		Input.action_press("move_right" if way > 0.0 else "move_left")
	elif boss.mode == boss.HOVER or boss.mode == boss.STAND:
		var d := 192.0 + (30.0 if at.x > 192.0 else -30.0) - at.x
		if absf(d) > 8.0:
			Input.action_press("move_right" if d > 0.0 else "move_left")


func _climb_up(at: Vector2) -> void:
	var up := at.y < -100.0
	var d := 192.0 - at.x
	if absf(d) > (30.0 if up else 8.0):
		Input.action_press("move_right" if d > 0.0 else "move_left")
	if up and sai.is_on_floor():
		return
	if absf(d) < 60.0 and (sai.is_on_floor() and Engine.get_physics_frames() % 8 < 4 or sai.velocity.y < -60.0 or not sai.is_on_floor() and not sai.used_double_jump and sai.velocity.y > -20.0 and Engine.get_physics_frames() % 4 < 2):
		Input.action_press("jump")


## Espadazo cuando una bola llega a su alcance.
func _swing_at_shots() -> bool:
	for o in get_tree().get_nodes_in_group("fuego_dragon"):
		var d: Vector2 = o.global_position - sai.global_position
		if absf(d.x) < 34.0 and absf(d.y) < 30.0:
			sai.facing = 1 if d.x > 0.0 else -1
			if Engine.get_physics_frames() % 12 < 3:
				Input.action_press("attack")
			else:
				Input.action_release("attack")
			return true
	return false


## Deja al dragón quieto en su sitio.
func _calm() -> void:
	_release()
	boss._clear_shots()
	boss._ready_up(99.0)
	boss.position = Vector2(boss._side_x(1), boss.HOVER_Y if boss.form == 1 else boss.STAND_Y)
	await _frames(30)


func _fresh() -> void:
	GameManager.reset_health()
	sai.invuln = 0.0


func _potions() -> int:
	return arena.get_children().filter(func(n): return n.scene_file_path.ends_with("health_potion.tscn")).size()


func _no_potions() -> void:
	for n in arena.get_children():
		if n.scene_file_path.ends_with("health_potion.tscn"):
			n.free()


## Dos saltos seguidos hacia `dir`, hasta la x (de la arena) `stop`.
func _double_jump(dir: float, stop: float) -> void:
	for k in 2:
		Input.action_press("jump")
		for i in 24:
			if (arena.global_position.x + stop - sai.global_position.x) * dir > 0.0:
				Input.action_press("move_right" if dir > 0.0 else "move_left")
			else:
				Input.action_release("move_right")
				Input.action_release("move_left")
			await _frames(1)
		Input.action_release("jump")
		await _frames(1)
	_release()
	await _frames(50)


func _place(x: float) -> void:
	sai.velocity = Vector2.ZERO
	sai.global_position = arena.global_position + Vector2(x, -9)
	await _frames(3)


func _press(a: String) -> void:
	Input.action_press(a)
	await _frames(2)
	Input.action_release(a)
	await _frames(14)


func _release() -> void:
	for a in ["move_left", "move_right", "jump", "attack"]:
		Input.action_release(a)


func _shot(n: String) -> void:
	if shots == "":
		return
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(n + ".png"))
	RenderingServer.render_loop_enabled = false


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		if hold and is_instance_valid(boss) and boss.mode in [boss.HOVER, boss.STAND]:
			boss.timer = 99.0


func _check(ok: bool, what: String) -> void:
	print(("  ok  " if ok else "  FALLO  ") + what)
	if not ok:
		fails += 1
