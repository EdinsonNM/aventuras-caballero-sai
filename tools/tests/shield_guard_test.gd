extends Node
## Guardia con escudo: tarda en cubrirse, cubierto para espada, flechas, onda
## y pisotones de frente y por arriba, y se le vence por la espalda o antes de
## que se cubra. Solo el mangual le rompe el escudo. También comprueba dónde está en cada nivel.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/shield_guard_test.tscn -- [01|02|03|04|pelea]
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes.

const Guards := preload("res://tools/shield_guards.gd")
const LEVEL_1 := "res://scenes/levels/level_01.tscn"

var level: Node2D
var sai: CharacterBody2D
var foe: CharacterBody2D
var spot: Vector2
var gm := GameManager
var fails := 0
var shots := OS.get_environment("CAPTURAS")


func _ready() -> void:
	await get_tree().process_frame
	# Deja de ser la escena actual: si Sai muriera, la recarga no la borra.
	get_tree().current_scene = null
	var only := OS.get_cmdline_user_args()
	for path in Guards.SPOTS:
		if only.is_empty() or only[0] in path:
			for i in Guards.SPOTS[path].size():
				await _in_place(path, i)
	if only.is_empty() or only[0] == "pelea":
		await _fight()
	print("shield_guard_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
	get_tree().quit(fails)


func _fight() -> void:
	await _surprise()
	await _covered()
	await _dash_behind()
	await _stomp()
	await _bow()
	await _after_slash()
	await _flail()


## Nivel nuevo con un guardia mirando a la izquierda y Sai a dist px delante.
func _open(path: String, i: int, dist: float) -> void:
	if level:
		level.free()
	gm.current_level = gm.LEVELS.find_custom(func(l): return l.scene == path)
	gm.checkpoint_position = null
	gm.level_flags.clear()
	gm.reset_health()
	level = load(path).instantiate()
	add_child(level)
	sai = level.get_node("sai")
	spot = Guards.SPOTS[path][i]
	foe = level.get_node("enemigos/shield_guard_%d" % (i + 1))
	sai.global_position = spot + Vector2(-dist, -9)
	sai.facing = 1
	level.get_node("sai/Camera2D").reset_smoothing()


## Solo el guardia: un murciélago podría recibir la flecha.
func _alone() -> void:
	for e in level.get_node("enemigos").get_children():
		if e != foe:
			e.free()


func _in_place(path: String, i: int) -> void:
	await _open(path, i, 60)
	var n := "%s_%d" % [path.get_file().get_basename(), i + 1]
	await _frames(12)
	if not is_instance_valid(foe):
		_check(false, n + ": el guardia sigue ahí")
		return
	_alone()
	_check(foe.is_on_floor() and absf(foe.global_position.y - spot.y) < 4.0, n + ": pisa el suelo %s" % foe.global_position)
	_check(foe.mode == foe.Mode.RAISE, n + ": ve a Sai")
	await _frames(40)
	_check(foe.is_guarding(), n + ": se cubre")
	await _shot("guardia_" + n)


func _surprise() -> void:
	await _open(LEVEL_1, 1, 70)
	_alone()
	await _frames(10)
	await _shot("1_descubre_a_sai")
	await _tap("dash", 0)
	await _reach()
	await _tap("attack", 6)
	_check(foe.hp < foe.max_hp, "un dash y un tajo llegan antes de que se cubra")
	await _shot("1b_antes_de_cubrirse")


func _covered() -> void:
	await _guarding(30)
	for step in 2:
		await _tap("attack", 4)
		if step == 0:
			await _shot("2_bloquea_espada")
		await _frames(16)
	_check(foe.hp == foe.max_hp, "cubierto para la espada")
	foe.take_damage(3, foe.global_position + Vector2(-10, -8))
	_check(foe.hp == foe.max_hp, "cubierto para la onda de luz")
	foe.take_damage(1, foe.global_position + Vector2(4, -30))
	_check(foe.hp == foe.max_hp, "cubierto para un golpe de arriba")


func _dash_behind() -> void:
	await _guarding(30)
	var hp := gm.health
	Input.action_press("move_right")
	await _tap("dash", 14)
	Input.action_release("move_right")
	await _frames(3)
	_check(sai.global_position.x > foe.global_position.x and foe.direction == -1, "el dash lo cruza y tarda en girarse")
	Input.action_press("move_left")
	await _frames(2)
	Input.action_release("move_left")
	await _tap("attack", 4)
	await _shot("3_por_la_espalda")
	_check(foe.hp < foe.max_hp, "por la espalda le da")
	for k in 4:
		if is_instance_valid(foe) and not foe.dead:
			await _reach()
			await _tap("attack", 14)
	_check(not is_instance_valid(foe) or foe.dead, "un combo por la espalda lo vence")
	_check(gm.health == hp, "sin que Sai pierda corazones")


func _stomp() -> void:
	await _guarding(40)
	sai.global_position = foe.global_position + Vector2(-2, -75)
	sai.velocity = Vector2.ZERO
	var hp := gm.health
	var blocked := false
	for k in 60:
		await _frames(1)
		if sai.velocity.y < -100.0:
			blocked = foe.sprite.animation == "guard_up"
			await _shot("4_bloquea_arriba")
			break
	await _frames(8)
	_check(blocked and foe.hp == foe.max_hp and foe.sprite.animation == "guard_up", "cubierto por arriba: Sai rebota en el escudo")
	_check(gm.health == hp, "el rebote no quita corazones")
	# Si Sai se queda detrás, acaba girándose.
	sai.global_position = foe.global_position + Vector2(50, -9)
	sai.velocity = Vector2.ZERO
	await _frames(55)
	_check(foe.direction == 1, "se gira si Sai se queda detrás")


func _bow() -> void:
	await _guarding(70)
	gm.has_bow = true
	gm.arrows = 10
	gm.weapon = gm.Weapon.BOW
	sai._update_weapon_frames()
	await _tap("attack", 16)
	await _shot("5_bloquea_flecha")
	await _frames(20)
	_check(gm.arrows == 9 and foe.hp == foe.max_hp, "cubierto para la flecha")
	foe.set_direction(1)
	await _tap("attack", 30)
	_check(foe.hp == foe.max_hp - 1, "la flecha por la espalda le da")
	gm.weapon = gm.Weapon.SWORD


func _after_slash() -> void:
	await _guarding(29)
	var seen := false
	for k in 150:
		await _frames(1)
		sai.invuln = 1.0
		if foe.mode == foe.Mode.SLASH and not seen:
			seen = true
			await _shot("6_tajo")
		if foe.mode == foe.Mode.OPEN:
			break
	_check(seen and foe.mode == foe.Mode.OPEN, "lanza un tajo y se descubre")
	foe.take_damage(1, foe.global_position + Vector2(-10, -8))
	_check(foe.hp == foe.max_hp - 1, "tras el tajo se le puede golpear de frente")


func _flail() -> void:
	await _guarding(42)
	gm.has_flail = true
	gm.equip(gm.Weapon.FLAIL)
	var hp := gm.health
	await _tap("attack", 3)
	await _shot("7_mangual_impulso")
	for k in 25:
		await _frames(1)
		if foe.shield_broken:
			break
	await _frames(2)
	await _shot("8_escudo_roto")
	_check(foe.shield_broken and foe.hp == foe.max_hp, "el mangual rompe el escudo de frente")
	await _frames(40)
	gm.equip(gm.Weapon.SWORD)
	sai.invuln = 9.0
	sai.global_position = foe.global_position + Vector2(-60, -9)
	var slashed := false
	for k in 200:
		await _frames(1)
		if foe.mode == foe.Mode.SLASH and not slashed:
			slashed = true
			await _shot("9_pelea_sin_escudo")
	_check(slashed, "sin escudo sigue atacando")
	for k in 200:
		if foe.mode == foe.Mode.GUARD:
			break
		await _frames(1)
	_check(foe.mode == foe.Mode.GUARD and not foe.is_guarding(), "ya no se cubre")
	foe.take_damage(1, foe.global_position + Vector2(foe.direction * 10, -8))
	_check(foe.hp == foe.max_hp - 1, "la espada le da de frente")
	# Desde el aire también, y sin escudo levantado hace daño normal.
	await _guarding(40)
	_check(foe.break_shield(foe.global_position + Vector2(4, -30)), "también lo rompe desde arriba")
	await _open(LEVEL_1, 1, 40)
	_alone()
	await _frames(10)
	_check(not foe.break_shield(sai.global_position), "sin cubrirse no hay escudo que romper")


func _guarding(dist: float) -> void:
	await _open(LEVEL_1, 1, dist)
	_alone()
	sai.invuln = 1.0
	await _frames(48)
	sai.global_position.x = foe.global_position.x - dist
	sai.velocity = Vector2.ZERO
	sai.invuln = 0.0
	_check(foe.is_guarding() and foe.direction == -1, "en guardia")


## Camina hacia el guardia hasta tenerlo al alcance de la espada.
func _reach() -> void:
	var dir := "move_right" if sai.global_position.x < foe.global_position.x else "move_left"
	Input.action_press(dir)
	for k in 40:
		if absf(sai.global_position.x - foe.global_position.x) < 21.0 and sai.state == sai.State.NORMAL:
			break
		await _frames(1)
	Input.action_release(dir)


func _tap(action: String, after: int) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(after)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(n: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(n + ".png"))


func _check(ok: bool, what: String) -> void:
	print(("OK    " if ok else "FALLO ") + what)
	if not ok:
		fails += 1
