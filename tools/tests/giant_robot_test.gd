extends Node
## Robot Gigante, jefe final del nivel 5: despierta, cada ataque avisa, daña a
## quien se queda quieto y se puede esquivar, el láser lo sobrecalienta, cambia
## de fase, cae, y entonces se abre la salida hacia los créditos.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/giant_robot_test.tscn
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes.

const LEVEL := "res://scenes/levels/level_05.tscn"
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
	await _slam()
	await _balls()
	await _laser()
	await _sweep()
	await _phases()
	await _defeat()
	level.free()
	await _duel()
	print("giant_robot_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
	get_tree().quit(fails)


func _open() -> void:
	GameManager.current_level = GameManager.LEVELS.size() - 1
	GameManager.checkpoint_position = null
	GameManager.level_flags.clear()
	GameManager.reset_health()
	level = load(LEVEL).instantiate()
	add_child(level)
	sai = level.get_node("sai")
	arena = level.get_node("ArenaRobot")
	boss = arena.get_node("RobotGigante")
	if shots != "":
		level.get_node("Ambiente").flash.visible = false  # sin relámpagos en las fotos


func _intro() -> void:
	var exit: Node2D = level.get_node("FinDelNivel")
	_check(exit.locked, "la salida empieza cerrada")
	sai.global_position = arena.global_position + Vector2(-60, -9)
	level.get_node("sai/Camera2D").reset_smoothing()
	level.get_node("Ambiente").snap_to(sai.global_position.x)
	await _frames(30)
	_check(not arena.started, "no despierta antes de entrar")
	await _place(90)
	await _frames(5)
	_check(arena.started and arena.wall.visible, "al entrar se cierra el muro")
	await _frames(65)
	await _shot("1_punos")
	await _frames(80)
	await _shot("2_sale_del_suelo")
	await _frames(130)
	_check(boss.mode == boss.IDLE or boss.mode == boss.HANDS or boss.mode == boss.SHOOT, "el robot sale y empieza a pelear")
	_check(absf(boss.body.position.y) < 1.0 and boss.hands[0].visible, "se ve entero")
	_check(GameManager.current_track.ends_with("robot_gigante.ogg"), "suena su música")
	var cam: Camera2D = level.get_node("sai/Camera2D")
	_check(is_equal_approx(cam.zoom.x, 3.0), "la cámara se aleja")
	await _calm()
	await _place(200)
	sai.invuln = 99.0
	Input.action_press("move_right")
	await _frames(150)
	Input.action_release("move_right")
	sai.invuln = 0.0
	_check(sai.global_position.x > boss.global_position.x + 60.0, "Sai puede cruzar por delante del robot")
	_check(sai.global_position.x < boss.arena_right, "no se puede salir sin vencerlo")


## Repite un ataque con Sai quieto (debe dañar) y esquivando (no debe).
func _attack(what: String, x: float, dodge: Callable, frames: int) -> Array:
	var hurt := []
	for d in [false, true]:
		await _calm()
		await _place(x)
		GameManager.reset_health()
		sai.invuln = 0.0
		boss.start_attack(what)
		var state := {}
		for i in frames:
			if d:
				dodge.call(state)
			await _frames(1)
			boss.timer = maxf(boss.timer, 99.0) if boss.mode == boss.IDLE else boss.timer
			if not d and i % 5 == 0:
				_maybe_shot(what)
		_release()
		hurt.append(GameManager.MAX_HEALTH - GameManager.health)
	return hurt


func _slam() -> void:
	var r: Array = await _attack("slam", 120, func(s):
		if boss.hands[0].mode == boss.hands[0].HOLD:
			Input.action_press("move_left"), 190)
	_check(r[0] == 1, "el puñetazo daña a quien no se mueve")
	_check(r[1] == 0, "apartarse de la sombra lo esquiva")
	await _calm()
	await _place(120)
	boss.hands[0].slam()
	for i in 200:
		await _frames(1)
		sai.invuln = 9.0
		if boss.hands[0].mode == boss.hands[0].STUCK:
			break
	var hp: int = boss.hp
	sai.global_position.x = boss.hands[0].global_position.x - 34.0
	sai.facing = 1
	await _frames(4)
	await _press("attack")
	_check(boss.hp == hp - 1, "el puño clavado recibe el espadazo")


func _balls() -> void:
	var r: Array = await _attack("balls", 60, func(_s): pass, 260)
	_check(r[0] >= 1, "las bolas rojas dañan (%d)" % r[0])
	await _calm()
	await _place(60)
	sai.invuln = 99.0
	boss.start_attack("balls")
	await _frames(60)
	var balls := get_tree().get_nodes_in_group("orbes")
	_check(balls.size() == 3 and balls[0].color.r > 0.9, "lanza 3 bolas rojas")
	await _frames(60)
	var hp: int = boss.hp
	if is_instance_valid(balls[1]):
		balls[1].reflect(Vector2(1, 0))
	await _frames(130)
	_check(boss.hp < hp, "una bola devuelta le hace daño")


func _laser() -> void:
	var r: Array = await _attack("laser", 120, func(_s):
		if boss.mode == boss.LASER and boss.beam_state == 1:
			Input.action_press("move_left"), 130)
	_check(r[0] == 1, "el láser daña a quien no se mueve")
	_check(r[1] == 0, "se esquiva cuando la línea se queda quieta")
	_check(boss.mode == boss.HOT, "después se sobrecalienta")
	var hp: int = boss.hp
	await _place(200)
	sai.global_position.x = boss.global_position.x - 48.0
	sai.facing = 1
	await _frames(8)
	await _press("attack")
	_check(boss.hp == hp - 2, "sobrecalentado recibe el doble (%d)" % (hp - boss.hp))


func _sweep() -> void:
	var r: Array = await _attack("sweep", 110, func(s):
		var h: Node2D = boss.first_hand
		var gap: float = h.global_position.x - sai.global_position.x
		if h.mode == h.SWEEP and gap < 84.0 and gap > 0.0:
			Input.action_press("jump")
			if gap < 70.0:
				Input.action_press("move_right")
		if gap < -30.0:
			_release(), 200)
	_check(r[0] == 1, "el barrido daña a quien no salta")
	_check(r[1] == 0, "se esquiva saltando")


func _phases() -> void:
	await _calm()
	await _place(40)
	boss.hit(boss.hp - boss.max_hp * 2 / 3, boss.torso, Vector2.ZERO)
	_check(boss.phase == 2, "fase 2 a 2/3 de vida")
	await _frames(10)
	_check(arena.get_children().any(func(n): return n.scene_file_path.ends_with("health_potion.tscn")), "suelta una poción")
	await _frames(140)
	await _calm()
	await _place(40)
	sai.invuln = 99.0
	boss.start_attack("slam")
	var waves := 0
	for i in 140:
		await _frames(1)
		waves = maxi(waves, get_tree().get_nodes_in_group("ondas_choque").size())
		if waves > 0 and i % 6 == 0:
			_maybe_shot("onda")
	_check(waves == 2, "el puñetazo lanza ondas por el suelo")
	await _calm()
	boss.hit(boss.hp - boss.max_hp / 3, boss.torso, Vector2.ZERO)
	_check(boss.phase == 3, "fase 3 a 1/3 de vida")
	await _frames(140)
	await _calm()
	await _place(120)
	sai.invuln = 99.0
	boss.start_attack("double")
	var both := false
	for i in 200:
		await _frames(1)
		both = both or (boss.hands[0].busy() and boss.hands[1].busy())
		if both and boss.hands[1].mode == boss.hands[1].STUCK:
			_maybe_shot("doble")
	_check(both, "golpea con los dos puños")
	# Peleando solo: pasea por toda la arena y nunca se queda sin atacar.
	boss.timer = 0.0
	var seen := {}
	var lo := INF
	var hi := -INF
	var dragged := false
	var stuck := {}
	for i in 60 * 25:
		await _frames(1)
		sai.invuln = 99.0
		seen[boss.last_attack] = true
		var x: float = boss.global_position.x - arena.global_position.x
		lo = minf(lo, x)
		hi = maxf(hi, x)
		if x < 170.0:
			_maybe_shot("izquierda")
		for h in boss.hands:
			if h.mode != h.STUCK:
				stuck.erase(h)
			elif stuck.has(h):
				dragged = dragged or absf(h.global_position.x - stuck[h]) > 0.5
			else:
				stuck[h] = h.global_position.x
	_check(lo < 180.0 and hi > 240.0 and lo > 90.0 and hi < 320.0, "se mueve de lado a lado (de %d a %d)" % [lo, hi])
	_check(not dragged, "los puños clavados no se arrastran")
	_check(seen.has("laser") and seen.size() >= 3, "va cambiando de ataque %s" % [seen.keys()])


func _defeat() -> void:
	await _calm()
	await _place(60)
	var done := {"v": false}
	boss.defeated.connect(func(): done.v = true)
	boss.hit(99, boss.torso, Vector2.ZERO)
	await _frames(45)
	await _shot("9_explota")
	for i in 400:
		if done.v:
			break
		await _frames(1)
	_check(done.v, "el robot cae")
	await _frames(100)
	var exit: Node2D = level.get_node("FinDelNivel")
	_check(not exit.locked and not is_instance_valid(boss.barrier), "se abre la salida")
	_check(arena.get_node_or_null("Fragment") == null, "no deja fragmento")
	var cam: Camera2D = level.get_node("sai/Camera2D")
	_check(is_equal_approx(cam.zoom.x, 4.0), "la cámara vuelve a su sitio")
	GameManager.reset_health()
	Input.action_press("move_right")
	for i in 60 * 12:
		if exit.reached:
			break
		await _frames(1)
	Input.action_release("move_right")
	_check(exit.reached, "Sai camina hasta la salida y termina el nivel")


## Un bot sencillo pelea entero, desde el principio: comprueba que se puede
## ganar y cuenta los golpes que se lleva (no muere: recupera la vida).
func _duel() -> void:
	_open()
	await _place(90)
	await _frames(270)
	var lost := 0
	var potions := 0
	var secs := 0.0
	var prev := GameManager.health + GameManager.shield
	while not boss.dead and secs < 240.0:
		_bot()
		await _frames(1)
		secs += 1.0 / 60.0
		var now: int = GameManager.health + GameManager.shield
		if now < prev:
			lost += prev - now
		elif now > prev:
			potions += now - prev
		if GameManager.health < 2:
			GameManager.reset_health()
			now = GameManager.health + GameManager.shield
		prev = now
	_release()
	_check(boss.dead, "un bot lo vence en %d s (pierde %d corazones, recupera %d)" % [secs, lost, potions])


func _bot() -> void:
	_release()
	var x: float = sai.global_position.x - boss.global_position.x
	var go := 0.0
	var want := NAN
	var resting := false
	for h in boss.hands:
		var d: float = h.position.x - x
		if h.mode in [h.HOLD, h.FALL] and absf(d) < 40.0:
			go = -signf(d) if absf(d) > 1.0 else -1.0
			if x + go * 45.0 < boss.reach_x(-INF) - 8.0:
				go = 1.0
		elif h.mode == h.SWEEP and d * h.sweep_dir < 0.0 and absf(d) < 84.0:
			Input.action_press("jump")
		elif h.mode == h.STUCK and is_nan(want):
			want = h.position.x - 36.0 if d > 0.0 else h.position.x + 36.0
	for w in get_tree().get_nodes_in_group("ondas_choque") + get_tree().get_nodes_in_group("orbes"):
		var d: Vector2 = w.global_position - sai.global_position
		if absf(d.x) < 34.0 and absf(d.y) < 24.0 and d.x * (w.dir if "dir" in w else signf(w.vel.x)) < 0.0:
			if "dir" in w:
				Input.action_press("jump")
			elif Engine.get_physics_frames() % 12 < 3:
				sai.facing = int(signf(d.x))
				Input.action_press("attack")
	if boss.mode == boss.LASER and boss.beam_state > 0 and absf(boss.beam_x - x) < 34.0:
		# Siempre alejándose de la línea, salvo contra el muro.
		go = 1.0 if x >= boss.beam_x or boss.beam_x < boss.reach_x(-INF) + 50.0 else -1.0
	if boss.mode == boss.HOT:
		want = 52.0 * (1.0 if x > 0.0 else -1.0)
	if go == 0.0:
		if is_nan(want):
			want = (boss.reach_x(-INF) + boss.reach_x(INF)) / 2.0 - 60.0
			resting = true
		if absf(want - x) > 5.0:
			go = signf(want - x)
		elif not resting and Engine.get_physics_frames() % 16 < 3:
			if boss.mode == boss.HOT:
				sai.facing = int(-signf(x))
			else:
				sai.facing = int(signf(_closest_hand(x) - x))
			Input.action_press("attack")
	if go != 0.0:
		Input.action_press("move_right" if go > 0.0 else "move_left")


func _closest_hand(x: float) -> float:
	var a: float = boss.hands[0].position.x
	var b: float = boss.hands[1].position.x
	return a if absf(a - x) < absf(b - x) else b


## Robot sin ataques en marcha y esperando.
func _calm() -> void:
	_release()
	boss._clear_shots()
	boss._idle()
	boss.timer = 99.0
	boss.global_position.x = arena.global_position.x + 292.0
	boss.goal_x = boss.global_position.x
	for h in boss.hands:
		h.go_home()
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


var taken := {}


## Una foto en el momento más vistoso de cada ataque.
func _maybe_shot(what: String) -> void:
	var h: Node2D = boss.hands[0]
	var now := {
		"slam": h.mode == h.HOLD, "balls": get_tree().get_nodes_in_group("orbes").size() > 0 and boss.timer < 0.45,
		"laser": boss.beam_state == 2, "sweep": boss.first_hand != null and boss.first_hand.mode == h.SWEEP, "onda": true, "doble": true, "izquierda": boss.beam_state == 2 and boss.timer < 0.25}
	if shots == "" or taken.has(what) or not now[what]:
		return
	taken[what] = true
	_shot({"slam": "3_punetazo", "balls": "4_bolas", "laser": "5_laser", "sweep": "6_barrido", "onda": "7_ondas", "doble": "8_dos_punos", "izquierda": "10_otro_lado"}[what])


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
