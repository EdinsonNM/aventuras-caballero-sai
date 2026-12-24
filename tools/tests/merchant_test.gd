extends Node
## Comerciante, arco, flechas y mangual: está en los cuatro niveles sobre el suelo, se
## compra con teclas de verdad, Q intercala espada y arco, y las flechas
## golpean, se gastan y se clavan.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/merchant_test.tscn -- [01|02|03|04|arco]
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes.

const Merchants := preload("res://tools/merchants.gd")
const SLIME := preload("res://scenes/enemies/slime_green.tscn")
const KNIGHT := preload("res://scenes/enemies/dark_knight.tscn")

var level: Node2D
var sai: CharacterBody2D
var gm := GameManager
var fails := 0
var shots := OS.get_environment("CAPTURAS")


func _ready() -> void:
	await get_tree().process_frame
	# Deja de ser la escena actual: si Sai muriera, la recarga no la borra.
	get_tree().current_scene = null
	var only := OS.get_cmdline_user_args()
	for path in Merchants.SPOTS:
		if only.is_empty() or (only[0] in path):
			for i in Merchants.SPOTS[path].size():
				await _open(path, i)
				await _in_place(path, i)
	if only.is_empty() or only[0] == "arco":
		await _open(Merchants.SPOTS.keys()[0], 1)
		await _shopping()
		await _shooting()
		await _flail()
		await _keeping()
		await _riding()
	print("merchant_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
	get_tree().quit(fails)


func _open(path: String, spot := 0) -> void:
	if level:
		level.free()
	gm.current_level = gm.LEVELS.find_custom(func(l): return l.scene == path)
	gm.checkpoint_position = null
	gm.level_flags.clear()
	gm.reset_health()
	level = load(path).instantiate()
	add_child(level)
	sai = level.get_node("sai")
	if Merchants.SPOTS.has(path):
		sai.global_position = Merchants.SPOTS[path][spot] + Vector2(-34, -9)
		sai.facing = 1
		level.get_node("sai/Camera2D").reset_smoothing()


func _in_place(path: String, spot: int) -> void:
	var n := "%s_%d" % [path.get_file().get_basename(), spot + 1]
	var hp := gm.health
	var m: Node2D = level.get_node("Comerciante%d" % (spot + 1))
	await _frames(60)
	_check(m.near and m.man._bubble.visible, n + ": saluda a Sai")
	_check(sai.is_on_floor(), n + ": Sai pisa el suelo del puesto")
	var space := level.get_world_2d().direct_space_state
	for dx in [-30, 0, 30]:
		var q := PhysicsRayQueryParameters2D.create(m.global_position + Vector2(dx, -30), m.global_position + Vector2(dx, 30), 1)
		var r := space.intersect_ray(q)
		_check(not r.is_empty() and absf(r.position.y - m.global_position.y) < 3.0, "%s: suelo bajo el puesto en %d" % [n, dx])
	await _shot("comerciante_" + n)
	for i in 400:
		if gm.health < hp:
			print("golpe en ", sai.global_position, " cuadro ", i, " cerca: ", get_tree().get_nodes_in_group("enemigos").filter(func(e): return e.global_position.distance_to(sai.global_position) < 80).map(func(e): return [e.name, e.global_position]))
			break
		await _frames(1)
	_check(gm.health == hp, n + ": sitio tranquilo, nadie ataca")


func _shopping() -> void:
	var shop: CanvasLayer = level.get_node("Comerciante2").shop
	gm.coins = 24
	await _frames(40)
	await _key(KEY_Q)
	_check(gm.weapon != gm.Weapon.BOW, "sin arco, Q no hace nada")
	await _key(KEY_E)
	_check(shop.visible and get_tree().paused, "E abre la tienda y pausa")
	await _key(KEY_F10)
	_check(shop.visible and get_tree().paused, "F10 no abre la pausa encima")
	await _shot("tienda")
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	_check(gm.arrows == 0 and gm.coins == 24, "sin arco no vende flechas")
	await _key(KEY_UP)
	await _key(KEY_ENTER)
	_check(gm.has_bow and gm.coins == 4, "arco por 20 monedas")
	await _key(KEY_ENTER)
	_check(gm.coins == 4, "el arco no se compra dos veces")
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	_check(gm.arrows == 0 and gm.coins == 4, "con 4 monedas no hay flechas")
	gm.coins = 12
	await _key(KEY_ENTER)
	await _key(KEY_ENTER)
	await _shot("tienda_flechas")
	_check(gm.arrows == 10 and gm.coins == 2, "5 flechas por 5 monedas, dos veces")
	await _key(KEY_DOWN)
	gm.coins = 34
	await _key(KEY_ENTER)
	_check(not gm.has_flail and gm.coins == 34, "con 34 monedas no hay mangual")
	gm.coins = 37
	await _key(KEY_ENTER)
	await _shot("tienda_mangual")
	_check(gm.has_flail and gm.coins == 2, "mangual por 35 monedas")
	await _key(KEY_ENTER)
	_check(gm.coins == 2, "el mangual no se compra dos veces")
	gm.has_flail = false
	await _key(KEY_E)
	_check(not shop.visible and not get_tree().paused, "E cierra la tienda")


func _shooting() -> void:
	await _key(KEY_Q)
	_check(gm.weapon == gm.Weapon.BOW and sai.sprite.sprite_frames == sai.bow_frames, "Q saca el arco")
	var ground: float = Merchants.SPOTS[level.scene_file_path][1].y
	var foe: Node2D = await _foe(SLIME, Vector2(1224, ground))
	sai.global_position = Vector2(1130, sai.global_position.y - 0.5)
	sai.global_position.x = 1210
	foe.global_position.x = 1300
	await _tap_attack(9)
	await _shot("arco_disparo")
	await _frames(40)
	_check(gm.arrows == 9, "cada disparo gasta una flecha")
	_check(not is_instance_valid(foe) or foe.dead, "la flecha vence al slime de lejos")

	foe = await _foe(KNIGHT, Vector2(1290, ground))
	foe.set_direction(-1)
	var hp: int = foe.hp
	await _tap_attack(40)
	_check(foe.hp == hp, "el escudo del caballero para la flecha de frente")
	foe.set_direction(1)
	await _tap_attack(40)
	_check(foe.hp == hp - 1, "por la espalda sí le da")
	foe.free()

	# Pared: la flecha se clava.
	var wall := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	cs.shape = RectangleShape2D.new()
	cs.shape.size = Vector2(10, 60)
	wall.add_child(cs)
	level.add_child(wall)
	wall.global_position = Vector2(1280, ground - 30)
	await _tap_attack(35)
	var stuck := level.get_children().filter(func(c): return c.get("stuck") == true)
	_check(stuck.size() == 1, "la flecha se clava en la pared")
	wall.free()

	# Dash, salto y daño siguen funcionando con el arco.
	Input.action_press("jump")
	await _frames(8)
	Input.action_release("jump")
	await _tap_attack(9)
	await _shot("arco_salto")
	await _frames(60)
	_check(gm.arrows == 5 and sai.state == sai.State.NORMAL, "dispara en el aire")

	gm.arrows = 0
	await _tap_attack(3)
	_check(gm.weapon != gm.Weapon.BOW and sai.attack_step == 1, "sin flechas vuelve a la espada y golpea")
	await _frames(40)
	await _key(KEY_Q)
	await _key(KEY_Q)
	_check(gm.weapon != gm.Weapon.BOW and sai.sprite.sprite_frames == sai.sword_frames, "Q intercala arco y espada")

	# La onda de luz es de la espada.
	gm.abilities["charged_attack"] = true
	gm.arrows = 3
	await _key(KEY_Q)
	Input.action_press("attack")
	await _frames(60)
	_check(not sai.charge_ready, "con el arco no se carga la onda de luz")
	Input.action_release("attack")
	await _frames(30)
	await _key(KEY_Q)
	Input.action_press("attack")
	await _frames(60)
	_check(sai.charge_ready, "con la espada sí")
	Input.action_release("attack")
	await _frames(30)


## Mangual: llega más lejos que la espada, no atraviesa paredes y Q pasa por las
## tres armas.
func _flail() -> void:
	gm.has_bow = true
	gm.has_flail = true
	gm.arrows = 3
	gm.equip(gm.Weapon.SWORD)
	var seen := []
	for i in 3:
		await _key(KEY_Q)
		seen.append(gm.weapon)
	_check(seen == [gm.Weapon.BOW, gm.Weapon.FLAIL, gm.Weapon.SWORD], "Q pasa por arco, mangual y espada")

	var ground: float = Merchants.SPOTS[level.scene_file_path][1].y
	sai.global_position = Vector2(1210, ground - 9)
	sai.velocity = Vector2.ZERO
	sai.facing = 1
	var foe: Node2D = await _foe(KNIGHT, Vector2(1252, ground))
	foe.set_direction(1)
	var hp: int = foe.hp
	await _tap_attack(40)
	_check(foe.hp == hp, "la espada no llega a 42 px")
	gm.equip(gm.Weapon.FLAIL)
	sai.global_position = Vector2(1210, ground - 9)
	await _tap_attack(3)
	await _shot("mangual_impulso")
	await _frames(8)
	await _shot("mangual_golpe")
	await _frames(35)
	_check(foe.hp < hp, "el mangual sí")
	_check(sai.state == sai.State.NORMAL and sai.flail == null, "el golpe termina")
	hp = foe.hp

	var wall := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	cs.shape = RectangleShape2D.new()
	cs.shape.size = Vector2(10, 60)
	wall.add_child(cs)
	level.add_child(wall)
	wall.global_position = Vector2(1230, ground - 30)
	sai.global_position = Vector2(1208, ground - 9)
	foe.global_position = Vector2(1246, ground)
	await _tap_attack(40)
	_check(foe.hp == hp, "no atraviesa paredes")
	wall.free()
	foe.free()

	gm.abilities["charged_attack"] = true
	Input.action_press("attack")
	await _frames(60)
	_check(not sai.charge_ready, "con el mangual no se carga la onda de luz")
	Input.action_release("attack")
	await _frames(40)
	Input.action_press("jump")
	await _frames(8)
	Input.action_release("jump")
	await _tap_attack(12)
	await _shot("mangual_salto")
	await _frames(60)
	_check(sai.state == sai.State.NORMAL and sai.flail == null, "también golpea en el aire")


## Qué se conserva: al pasar de nivel todo; si el nivel empieza de cero, lo que
## había al entrar.
func _keeping() -> void:
	gm.has_bow = true
	gm.arrows = 7
	gm._bow_at_level_start = false
	gm._arrows_at_level_start = 0
	gm.has_flail = true
	gm._flail_at_level_start = false
	gm.weapon = gm.Weapon.FLAIL
	gm._restore_weapons()
	_check(not gm.has_flail and gm.weapon == gm.Weapon.SWORD, "nivel de cero: el mangual comprado en él se devuelve")
	gm.has_bow = true
	gm.arrows = 7
	gm.weapon = gm.Weapon.BOW
	gm._restore_weapons()
	_check(not gm.has_bow and gm.arrows == 0 and gm.weapon != gm.Weapon.BOW, "nivel de cero: el arco comprado en él se devuelve")
	gm._bow_at_level_start = true
	gm._arrows_at_level_start = 4
	gm._restore_weapons()
	_check(gm.has_bow and gm.arrows == 4, "nivel de cero: el arco que ya traía se queda")


func _riding() -> void:
	await _open("res://scenes/levels/ride.tscn")
	gm.has_bow = true
	gm.arrows = 5
	Input.action_press("move_right")
	for i in 600:
		await _frames(1)
		if sai.is_riding():
			break
	Input.action_release("move_right")
	await _frames(60)
	if gm.weapon != gm.Weapon.BOW:
		await _key(KEY_Q)
	await _tap_attack(11)
	await _shot("arco_caballo")
	await _frames(30)
	_check(sai.is_riding() and gm.arrows == 4 and sai.attack_step == 0, "también dispara a caballo")
	gm.has_flail = true
	gm.equip(gm.Weapon.FLAIL)
	await _tap_attack(11)
	await _shot("mangual_caballo")
	await _frames(35)
	_check(sai.is_riding() and sai.attack_step == 0 and sai.flail == null, "y usa el mangual a caballo")


func _foe(scene: PackedScene, pos: Vector2) -> Node2D:
	var e: Node2D = scene.instantiate()
	e.position = pos
	level.add_child(e)
	e.set_physics_process(false)
	await _frames(2)
	return e


func _tap_attack(after: int) -> void:
	Input.action_press("attack")
	await _frames(2)
	Input.action_release("attack")
	await _frames(after)


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		for i in 3:
			await get_tree().process_frame
			await get_tree().physics_frame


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
