extends Node
## Tanque Gigante, jefe del nivel 6. Primera forma: llega por la derecha y ahí
## se queda; la espada rebota; sus balas y bombas devueltas le hacen daño;
## estira el cañón y las ruedas. Segunda forma: pierde la cabina, sale otra
## barra, atropella de lado a lado, rompe los andamios bajos y deja el más alto;
## atascado, la espada le hace daño. Al final un bot lo vence entero.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/giant_tank_test.tscn
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes.

const LEVEL := "res://scenes/levels/level_06.tscn"
var level: Node2D
var sai: CharacterBody2D
var arena: Node2D
var boss: Node2D
var fails := 0
## Mientras se prueba un ataque, el tanque no empieza otro por su cuenta.
var hold := true
var shots := OS.get_environment("CAPTURAS")


func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	_open()
	await _intro()
	await _armor()
	await _shells()
	await _bombs()
	await _punch()
	await _wheels()
	await _phase()
	await _second_form()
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
	await _place(-60)
	level.get_node("sai/Camera2D").reset_smoothing()
	level.get_node("Ambiente").snap_to(sai.global_position.x)
	await _frames(30)
	_check(not arena.started and not boss.body.visible, "no sale antes de tiempo")
	await _place(70)
	await _frames(20)
	_check(arena.started and arena.wall.visible, "al entrar se cierra el muro")
	# Aunque Sai esté en medio, el tanque lo empuja sin hacerle daño.
	await _place(300)
	await _frames(75)
	await _shot("1_llega_por_la_derecha")
	await _frames(170)
	_check(absf(boss.global_position.x - boss.home_x) < 1.0 and boss.mode != boss.ENTER, "llega a su sitio y empieza a pelear")
	_check(sai.global_position.x < boss.global_position.x - boss.FRONT and GameManager.health == GameManager.MAX_HEALTH, "empuja a Sai sin hacerle daño")
	var cam: Camera2D = level.get_node("sai/Camera2D")
	var view := get_viewport().get_visible_rect().size.x / cam.zoom.x
	_check(boss.global_position.x > cam.get_screen_center_position().x + view / 4.0, "está a la derecha de la pantalla")
	_check(GameManager.current_track.ends_with("robot_gigante.ogg"), "suena la música de jefe")
	# Se sube a los andamios saltando, y del suelo al más alto.
	await _calm()
	await _place(12)
	await _double_jump(1.0, 45)
	_check(sai.is_on_floor() and sai.global_position.y < -60.0, "se sube al andamio bajo")
	await _double_jump(1.0, 130)
	_check(sai.is_on_floor() and sai.global_position.y < -98.0, "y de ahí al más alto")
	await _place(195)
	await _double_jump(-1.0, 160)
	_check(sai.is_on_floor() and sai.global_position.y < -98.0, "al más alto también se llega desde el suelo (%d)" % sai.global_position.y)


func _armor() -> void:
	await _calm()
	await _place(212)
	sai.facing = 1
	await _press("attack")
	_check(boss.clanks > 0 and boss.hp == boss.max_hp, "la espada rebota en el blindaje")
	sai.fire_light_wave()
	await _frames(40)
	_check(boss.hp == boss.max_hp, "la onda de luz también")


func _shells() -> void:
	# Quieto: le da.
	await _calm()
	await _place(100)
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
	await _place(100)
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
	await _place(100)
	sai.invuln = 0.0
	boss.start_attack("shells")
	boss.shots_left = 1
	for i in 260:
		for o in get_tree().get_nodes_in_group("orbes"):
			if o.global_position.x - sai.global_position.x < 34.0:
				Input.action_press("jump")
		await _frames(1)
	_release()
	_check(GameManager.health == GameManager.MAX_HEALTH, "la bala también se puede saltar")
	# Subido al andamio más alto, le apunta y también se la puede devolver.
	await _calm()
	sai.global_position = arena.global_position + Vector2(140, -106)
	await _frames(5)
	sai.invuln = 0.0
	var hp: int = boss.hp
	boss.start_attack("shells")
	boss.shots_left = 1
	for i in 260:
		_swing_at_shots()
		await _frames(1)
	_release()
	_check(boss.hp == hp - 1 and GameManager.health == GameManager.MAX_HEALTH, "desde el andamio también se devuelve")


func _bombs() -> void:
	await _calm()
	await _place(100)
	GameManager.reset_health()
	sai.invuln = 0.0
	boss.start_attack("bombs")
	await _frames(125)
	_check(get_tree().get_nodes_in_group("bombas").size() == 2, "lanza dos bombas")
	await _shot("4_bombas")
	await _frames(130)
	_check(GameManager.health < GameManager.MAX_HEALTH, "la bomba daña a quien se queda en la marca")
	await _calm()
	await _place(100)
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


## Repite un ataque con Sai quieto y luego en otro sitio; devuelve los daños.
func _try(what: String, frames: int, safe: Vector2, shot_at: int, shot: String) -> Array:
	var hurt := []
	for at in [Vector2(100, -9), safe]:
		await _calm()
		_no_potions()
		sai.velocity = Vector2.ZERO
		sai.global_position = arena.global_position + at
		await _frames(5)
		GameManager.reset_health()
		sai.invuln = 0.0
		boss.start_attack(what)
		for i in frames:
			await _frames(1)
			if i == shot_at and at == safe:
				await _shot(shot)
		hurt.append(GameManager.MAX_HEALTH - GameManager.health)
	return hurt


func _punch() -> void:
	var r: Array = await _try("punch", 130, Vector2(140, -106), 62, "6_canon_estirado")
	_check(r[0] == 1, "el cañón estirado daña a quien está en el suelo")
	_check(r[1] == 0, "subido a un andamio no le da")
	_check(boss.reach == 0.0 and boss.mode == boss.IDLE, "el cañón vuelve a su sitio")


func _wheels() -> void:
	await _calm()
	_no_potions()
	await _place(100)
	GameManager.reset_health()
	sai.invuln = 0.0
	boss.start_attack("wheels")
	var top := 0.0
	var out := 0
	for i in 230:
		await _frames(1)
		var n := 0
		for w in boss.wheels:
			if w.busy():
				n += 1
				top = minf(top, w.at.y)
		out = maxi(out, n)
		if i == 70:
			await _shot("7_ruedas")
	_check(top < -150.0 and out == 2, "estira dos ruedas hacia arriba")
	_check(GameManager.health < GameManager.MAX_HEALTH, "y caen sobre quien no se aparta")
	_check(boss.mode == boss.IDLE and not boss.wheels.any(func(w): return w.busy()), "las ruedas vuelven")
	# Apartarse de la marca la esquiva.
	await _calm()
	await _place(100)
	GameManager.reset_health()
	sai.invuln = 0.0
	boss.wheels[0].strike(sai.global_position.x, 1.0)
	Input.action_press("move_right")
	await _frames(25)
	_release()
	await _frames(100)
	_check(GameManager.health == GameManager.MAX_HEALTH, "saliendo de la marca no le da")


func _phase() -> void:
	await _calm()
	await _place(100)
	boss.take_orb(boss.hp - boss.max_hp / 2)
	_check(boss.phase == 2, "a media barra se enoja")
	await _frames(10)
	_check(_potions() > 0, "suelta una poción")
	await _frames(130)
	hold = false
	boss.timer = 0.0
	var seen := {}
	for i in 60 * 30:
		await _frames(1)
		sai.invuln = 99.0
		seen[boss.last_attack] = true
	_check(seen.size() >= 4, "va cambiando de ataque %s" % [seen.keys()])
	hold = true
	_check(absf(boss.global_position.x - boss.home_x) < 1.0, "no se mueve de la derecha")


func _second_form() -> void:
	await _calm()
	_no_potions()
	await _place(60)
	var done := {"v": false}
	boss.defeated.connect(func(): done.v = true)
	boss.take_orb(99)
	_check(not boss.dead and boss.form == 2, "sin barra no muere: segunda forma")
	sai.invuln = 99.0
	await _frames(62)
	await _shot("8_sale_la_cabina")
	await _frames(130)
	_check(not boss.turret.visible and boss.hull.visible, "solo sale volando la cabina del conductor")
	_check(boss.hp == boss.rage_hp and arena.bar.value > arena.bar.max_value * 0.95, "aparece otra barra llena")
	_no_potions()
	# Primera embestida, con Sai a salvo en el andamio más alto.
	sai.global_position = arena.global_position + Vector2(140, -106)
	GameManager.reset_health()
	for i in 200:
		await _frames(1)
		if boss.mode == boss.CHARGE:
			break
	sai.invuln = 0.0
	_check(boss.face == -1, "embiste de derecha a izquierda")
	for i in 100:
		await _frames(1)
		if i == 26:
			await _shot("9_atropella")
		if boss.mode == boss.STUN:
			break
	_check(boss.mode == boss.STUN, "choca y se queda atascado")
	_check(GameManager.health == GameManager.MAX_HEALTH, "en el andamio más alto no le da")
	_check(arena.get_node("AndamioIzquierdo").broken and arena.get_node("AndamioDerecho").broken and not arena.get_node("AndamioAlto").broken, "rompe los andamios bajos y deja el más alto")
	var hp: int = boss.hp
	await _place(208)
	sai.facing = -1
	await _press("attack")
	await _shot("10_atascado")
	_check(boss.hp < hp, "atascado, la espada le hace daño")
	# Segunda embestida, ahora hacia la derecha, con Sai en el suelo.
	await _place(300)
	GameManager.reset_health()
	sai.invuln = 0.0
	boss.timer = 0.0
	await _frames(20)
	hp = boss.hp
	boss.take_damage(2, sai.global_position)
	_check(boss.hp == hp, "fuera de ese momento la espada rebota")
	for i in 200:
		await _frames(1)
		if boss.mode == boss.STUN:
			break
	_check(boss.face == 1 and boss.global_position.x > arena.global_position.x + 260.0, "la siguiente es de izquierda a derecha")
	_check(GameManager.health == GameManager.MAX_HEALTH - 1, "atropellar quita un corazón")
	_no_potions()
	boss.take_damage(boss.hp - boss.max_hp / 2, sai.global_position)
	await _frames(3)
	_check(_potions() == 1, "a media barra suelta otra poción")
	sai.global_position = arena.global_position + Vector2(140, -106)
	boss.timer = 0.0
	var c: int = boss.crashes
	for i in 400:
		await _frames(1)
		if boss.mode == boss.STUN:
			break
	_check(boss.crashes == c + 2, "y entonces embiste dos veces seguidas")
	_check(not done.v, "todavía no está vencido")


func _defeat() -> void:
	sai.invuln = 99.0
	var done := {"v": false}
	boss.defeated.connect(func(): done.v = true)
	boss.take_damage(99, sai.global_position)
	await _frames(50)
	await _shot("11_explota")
	for i in 300:
		if done.v:
			break
		await _frames(1)
	_check(done.v, "el tanque cae")
	await _frames(100)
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
	hold = false
	_open()
	await _place(70)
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
	var left: float = arena.global_position.x
	var want: float = left + 100.0
	if boss.form == 2:
		_bot_charge(x, left)
		return
	if _swing_at_shots():
		return
	# Cañón a punto de estirarse o estirado: saltar al verlo venir.
	if boss.mode == boss.PUNCH and (boss.timer < 0.12 or boss.reach > 0.0):
		if sai.is_on_floor() or sai.velocity.y > 60.0 and not sai.used_double_jump:
			Input.action_press("jump")
		elif sai.velocity.y < 0.0:
			Input.action_press("jump")
		return
	for w in boss.wheels:
		if w.mode in [w.RISE, w.HOLD, w.FALL] and absf(w.target_x - x) < 32.0:
			want = x + (50.0 if x > w.target_x or x < left + 50.0 else -50.0)
	for b in get_tree().get_nodes_in_group("bombas"):
		if b.mode == b.GROUND and b.t < b.fuse * 0.6:
			want = b.global_position.x - 15.0
			if absf(want - x) < 5.0:
				sai.facing = 1
				if Engine.get_physics_frames() % 16 < 3:
					Input.action_press("attack")
				return
		elif b.mode != b.BACK and absf(b.target.x - x) < 34.0:
			want = x + (50.0 if x > b.target.x or x < left + 50.0 else -50.0)
	if absf(want - x) > 4.0:
		Input.action_press("move_right" if want > x else "move_left")


## Segunda forma: arriba cuando va a embestir; abajo a pegarle cuando se atasca.
func _bot_charge(x: float, left: float) -> void:
	var up := sai.global_position.y < -98.0
	if boss.mode == boss.STUN and boss.timer > 0.3:
		var way := signf(boss.global_position.x - x)
		sai.facing = int(way)
		if absf(boss.global_position.x - x) > boss.SHORT + 8.0 or up:
			Input.action_press("move_right" if boss.global_position.x > left + 200.0 else "move_left" if not up else "move_right")
		elif Engine.get_physics_frames() % 16 < 3:
			Input.action_press("attack")
		return
	var d := left + 145.0 - x
	if up and sai.is_on_floor():
		if absf(d) > 6.0:
			Input.action_press("move_right" if d > 0.0 else "move_left")
		return
	# Dos saltos desde debajo del borde.
	if absf(d) > 6.0:
		Input.action_press("move_right" if d > 0.0 else "move_left")
	if absf(d) < 50.0 and (sai.is_on_floor() and Engine.get_physics_frames() % 8 < 4 or sai.velocity.y < -60.0 or not sai.is_on_floor() and not sai.used_double_jump and sai.velocity.y > -20.0 and Engine.get_physics_frames() % 4 < 2):
		Input.action_press("jump")


## Espadazo cuando una bala llega a su alcance.
func _swing_at_shots() -> bool:
	for o in get_tree().get_nodes_in_group("orbes"):
		var d: float = o.global_position.x - sai.global_position.x
		if not o.reflected and d > 0.0 and d < 34.0:
			sai.facing = 1
			if Engine.get_physics_frames() % 12 < 3:
				Input.action_press("attack")
			else:
				Input.action_release("attack")
			return true
	return false


func _calm() -> void:
	_release()
	boss._stop_attacks()
	boss.timer = 99.0
	await _frames(45)
	boss.timer = 99.0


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
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(n + ".png"))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		if hold and is_instance_valid(boss) and boss.mode == boss.IDLE:
			boss.timer = 99.0


func _check(ok: bool, what: String) -> void:
	print(("  ok  " if ok else "  FALLO  ") + what)
	if not ok:
		fails += 1
