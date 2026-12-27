extends Node
## Tanque Gigante, jefe del nivel 6: entra por la izquierda rompiendo el muro
## y ahí se queda; la espada, las flechas y la onda de luz rebotan; sus balas y
## bombas devueltas le hacen daño; las ondas se saltan; cambia de fase, cae y
## se abre la salida hacia los créditos. Al final un bot lo vence entero.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/giant_tank_test.tscn
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes.

const LEVEL := "res://scenes/levels/level_06.tscn"
var level: Node2D
var sai: CharacterBody2D
var arena: Node2D
var boss: Node2D
var fails := 0
var shots := OS.get_environment("CAPTURAS")


func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	_open()
	await _intro()
	await _armor()
	await _shells()
	await _bombs()
	await _phases()
	await _defeat()
	level.free()
	if shots == "":
		await _duel()
	print("giant_tank_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
	get_tree().quit(fails)


func _open() -> void:
	GameManager.current_level = GameManager.LEVELS.find_custom(func(l): return l.scene == LEVEL)
	GameManager.checkpoint_position = null
	GameManager.level_flags.clear()
	GameManager.reset_health()
	level = load(LEVEL).instantiate()
	add_child(level)
	sai = level.get_node("sai")
	arena = level.get_node("ArenaTanque")
	boss = arena.get_node("TanqueGigante")
	level.get_node("enemigos").free()


func _intro() -> void:
	_check(level.get_node("FinDelNivel").locked, "la salida empieza cerrada")
	await _place(120)
	level.get_node("sai/Camera2D").reset_smoothing()
	level.get_node("Ambiente").snap_to(sai.global_position.x)
	await _frames(30)
	_check(not arena.started and not boss.body.visible, "no sale antes de tiempo")
	await _place(195)
	await _frames(20)
	_check(arena.started and arena.wall.visible, "al entrar se cierra el muro")
	# Aunque Sai se quede pegado al muro, el tanque lo empuja sin hacerle daño.
	await _place(30)
	for i in 200:
		await _frames(1)
		if boss.body.visible and not arena.wall.visible:
			break
	_check(not arena.wall.visible, "el tanque rompe el muro")
	await _frames(12)
	await _shot("1_rompe_el_muro")
	await _frames(170)
	_check(absf(boss.global_position.x - boss.home_x) < 1.0 and boss.mode != boss.ENTER, "llega a su sitio y empieza a pelear")
	_check(sai.global_position.x > boss.global_position.x + boss.FRONT and GameManager.health == GameManager.MAX_HEALTH, "empuja a Sai sin hacerle daño")
	var cam: Camera2D = level.get_node("sai/Camera2D")
	var view := get_viewport().get_visible_rect().size.x / cam.zoom.x
	_check(boss.global_position.x < cam.get_screen_center_position().x - view / 4.0, "está a la izquierda de la pantalla")
	_check(GameManager.current_track.ends_with("robot_gigante.ogg"), "suena la música de jefe")


func _armor() -> void:
	await _calm()
	await _place(172)
	sai.facing = -1
	await _press("attack")
	_check(boss.clanks > 0 and boss.hp == boss.max_hp, "la espada rebota en el blindaje")
	sai.fire_light_wave()
	await _frames(40)
	_check(boss.hp == boss.max_hp, "la onda de luz también")


func _shells() -> void:
	# Quieto: le da.
	await _calm()
	await _place(300)
	GameManager.reset_health()
	boss.start_attack("shells")
	await _frames(80)
	_check(get_tree().get_nodes_in_group("orbes").size() == 1, "dispara una bala")
	await _shot("2_dispara")
	await _frames(170)
	_check(GameManager.health == GameManager.MAX_HEALTH - 1 or GameManager.health == GameManager.MAX_HEALTH - 2, "la bala daña a quien no hace nada")
	_check(boss.hp == boss.max_hp, "sin devolverla no pierde vida")
	# Devuelta con la espada.
	await _calm()
	await _place(300)
	GameManager.reset_health()
	sai.invuln = 0.0
	boss.start_attack("shells")
	boss.shots_left = 1
	for i in 300:
		_swing_at_shots()
		await _frames(1)
		var orbs := get_tree().get_nodes_in_group("orbes")
		if not orbs.is_empty() and orbs[0].reflected:
			await _frames(6)
			await _shot("3_devuelve_la_bala")
			break
	_release()
	await _frames(60)
	_check(boss.hp == boss.max_hp - 1 and GameManager.health == GameManager.MAX_HEALTH, "un espadazo se la devuelve y le quita 1")
	# Saltando pasa por debajo.
	await _calm()
	await _place(300)
	sai.invuln = 0.0
	boss.start_attack("shells")
	boss.shots_left = 1
	for i in 260:
		for o in get_tree().get_nodes_in_group("orbes"):
			if sai.global_position.x - o.global_position.x < 34.0:
				Input.action_press("jump")
		await _frames(1)
	_release()
	_check(GameManager.health == GameManager.MAX_HEALTH, "la bala también se puede saltar")


func _bombs() -> void:
	await _calm()
	await _place(300)
	GameManager.reset_health()
	sai.invuln = 0.0
	boss.start_attack("bombs")
	await _frames(125)
	_check(get_tree().get_nodes_in_group("bombas").size() == 2, "lanza dos bombas")
	await _shot("4_bombas")
	await _frames(130)
	_check(GameManager.health < GameManager.MAX_HEALTH, "la bomba daña a quien se queda en la marca")
	await _calm()
	await _place(300)
	GameManager.reset_health()
	sai.invuln = 0.0
	var hp: int = boss.hp
	boss.start_attack("bombs")
	boss.shots_left = 1
	await _frames(35)
	var b: Node2D = get_tree().get_first_node_in_group("bombas")
	for i in 200:
		await _frames(1)
		if b.mode == b.GROUND:
			break
	sai.global_position.x = b.global_position.x - 14.0
	sai.facing = 1
	await _press("attack")
	await _shot("5_devuelve_la_bomba")
	await _frames(40)
	_check(boss.hp == hp - 2 and GameManager.health == GameManager.MAX_HEALTH, "la bomba devuelta le quita 2 (%d)" % (hp - boss.hp))


func _phases() -> void:
	await _calm()
	await _place(300)
	boss.take_orb(boss.hp - boss.max_hp * 2 / 3)
	_check(boss.phase == 2, "fase 2 a 2/3 de vida")
	await _frames(10)
	_check(arena.get_children().any(func(n): return n.scene_file_path.ends_with("health_potion.tscn")), "suelta una poción")
	await _frames(130)
	for jump in [false, true]:
		await _calm()
		for n in arena.get_children():
			if n.scene_file_path.ends_with("health_potion.tscn"):
				n.free()
		await _place(300)
		GameManager.reset_health()
		sai.invuln = 0.0
		boss.start_attack("stomp")
		for i in 190:
			for w in get_tree().get_nodes_in_group("ondas_choque"):
				if jump and absf(sai.global_position.x - w.global_position.x) < 26.0:
					Input.action_press("jump")
			await _frames(1)
			if not jump and i == 75:
				await _shot("6_onda")
		_release()
		_check(GameManager.health == GameManager.MAX_HEALTH - (0 if jump else 1), "la onda se esquiva saltando" if jump else "la onda del pisotón daña a quien no salta")
	await _calm()
	boss.take_orb(boss.hp - boss.max_hp / 3)
	_check(boss.phase == 3, "fase 3 a 1/3 de vida")
	await _frames(130)
	boss.timer = 0.0
	var seen := {}
	for i in 60 * 20:
		await _frames(1)
		sai.invuln = 99.0
		seen[boss.last_attack] = true
		if i == 200:
			await _shot("7_fase_3")
	_check(seen.has("shells") and seen.has("bombs") and seen.has("stomp"), "va cambiando de ataque")
	_check(absf(boss.global_position.x - boss.home_x) < 1.0, "no se mueve de la izquierda")


func _defeat() -> void:
	await _calm()
	await _place(300)
	var done := {"v": false}
	boss.defeated.connect(func(): done.v = true)
	boss.take_orb(99)
	await _frames(50)
	await _shot("8_explota")
	for i in 300:
		if done.v:
			break
		await _frames(1)
	_check(done.v, "el tanque cae")
	await _frames(100)
	await _shot("9_vencido")
	var exit: Node2D = level.get_node("FinDelNivel")
	_check(not exit.locked and not is_instance_valid(boss.barrier), "se abre la salida")
	Input.action_press("move_right")
	for i in 60 * 12:
		if exit.reached:
			break
		await _frames(1)
	Input.action_release("move_right")
	_check(exit.reached, "Sai camina hasta la salida y termina el nivel")


## Un bot pelea entero solo con la espada: comprueba que se puede ganar así y
## cuenta los golpes que se lleva (no muere: recupera la vida).
func _duel() -> void:
	_open()
	await _place(195)
	await _frames(200)
	var lost := 0
	var secs := 0.0
	var prev := GameManager.health
	while not boss.dead and secs < 240.0:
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
	var x := sai.global_position.x
	for w in get_tree().get_nodes_in_group("ondas_choque"):
		if absf(w.global_position.x - x) < 30.0:
			Input.action_press("jump")
	if _swing_at_shots():
		return
	var want: float = arena.global_position.x + 290.0
	for b in get_tree().get_nodes_in_group("bombas"):
		if b.mode == b.GROUND and b.t < b.fuse * 0.6:
			want = b.global_position.x + 15.0
			if absf(want - x) < 5.0:
				sai.facing = -1
				if Engine.get_physics_frames() % 16 < 3:
					Input.action_press("attack")
				return
		elif b.mode != b.BACK and absf(b.target.x - x) < 34.0:
			want = x + (50.0 if x > b.target.x and x < boss.arena_right - 50.0 else -50.0)
	if absf(want - x) > 4.0:
		Input.action_press("move_right" if want > x else "move_left")


## Espadazo cuando una bala llega a su alcance.
func _swing_at_shots() -> bool:
	for o in get_tree().get_nodes_in_group("orbes"):
		var d: float = sai.global_position.x - o.global_position.x
		if not o.reflected and d > 0.0 and d < 34.0:
			sai.facing = -1
			if Engine.get_physics_frames() % 12 < 3:
				Input.action_press("attack")
			else:
				Input.action_release("attack")
			return true
	return false


func _calm() -> void:
	_release()
	boss._clear_shots()
	boss._idle()
	boss.timer = 99.0
	await _frames(45)
	boss.timer = 99.0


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
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(n + ".png"))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok  " if ok else "  FALLO  ") + what)
	if not ok:
		fails += 1
