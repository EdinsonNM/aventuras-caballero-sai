extends Node
## Prueba de los objetos y enemigos de las Cuevas Púrpura:
## interruptor (solo con la onda de luz) y puerta, interruptor con tiempo,
## plataformas con ritmo y de interruptor, géiser, estalactita, vagoneta,
## zona oscura, gólem (de frente rebota), gusano y bicho de cristal.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/cave_test.tscn

var level: Node2D
var sai: CharacterBody2D
var fails := 0


func _ready() -> void:
	GameManager.current_level = 2
	GameManager.level_flags.clear()
	GameManager.checkpoint_position = null
	GameManager.lives = 99
	level = load("res://scenes/levels/level_03.tscn").instantiate()
	add_child(level)
	level.get_node("killZone").queue_free()
	await get_tree().physics_frame
	sai = level.get_node("sai")
	var mech := level.get_node("Mecanismos")
	var holder := level.get_node("enemigos")
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.queue_free()
	await _frames(2)

	# Interruptor + puerta.
	var sw: Node = mech.get_node("Interruptor1")
	var door: Node = mech.get_node("Puerta1")
	_check(not door.open and not door.shape.disabled, "la puerta de cristal empieza cerrada")
	sw.take_damage(1, sw.global_position)
	await _frames(3)
	_check(not sw.on, "un espadazo no enciende el interruptor")
	_put(sw.global_position.x - 40)
	sai.facing = 1
	sai.fire_light_wave()
	await _frames(30)
	_check(sw.on and door.open, "la onda de luz enciende el interruptor y abre la puerta")
	await _frames(5)
	_check(door.shape.disabled, "la puerta abierta deja pasar")
	# Interruptor con tiempo.
	var sw4: Node = mech.get_node("Interruptor4")
	var d3: Node = mech.get_node("Puerta3")
	sw4.take_light(3, sw4.global_position)
	await _frames(5)
	_check(d3.open, "el interruptor con tiempo abre su puerta")
	await _frames(int(60 * (sw4.duration + 0.5)))
	_check(not sw4.on and not d3.open, "pasado el tiempo se vuelve a cerrar")
	# Plataformas.
	var r1: Node = mech.get_node("Ritmo1")
	var seen := {}
	for i in 200:
		seen[r1.solid] = true
		await get_tree().physics_frame
	_check(seen.has(true) and seen.has(false), "la plataforma con ritmo aparece y desaparece")
	var b1: Node = mech.get_node("Puente1")
	_check(not b1.solid, "el puente de cristal empieza apagado")
	mech.get_node("Interruptor2").take_light(3, Vector2.ZERO)
	await _frames(3)
	_check(b1.solid and mech.get_node("Puente3").solid, "su interruptor enciende el puente")
	# Géiser.
	var g: Node2D = mech.get_node("Geiser1")
	_put(g.global_position.x)
	var top := sai.global_position.y
	for i in 240:
		top = minf(top, sai.global_position.y)
		await get_tree().physics_frame
	_check(g.global_position.y - top > 100.0, "el géiser lanza a Sai muy alto (%.0f px)" % (g.global_position.y - top))
	# Estalactita.
	var st: Node2D = mech.get_node("Estalactita1")
	var y0 := st.global_position.y
	GameManager.reset_health()
	sai.invuln = 0.0
	var h0 := GameManager.health
	_put(st.global_position.x)
	var fell := false
	for i in 120:
		if st.global_position.y > y0 + 40.0:
			fell = true
		await get_tree().physics_frame
	_check(fell, "la estalactita cae cuando Sai pasa debajo")
	_check(GameManager.health < h0, "y le hace daño")
	await _frames(int(60 * 4.6))
	_check(st.state == 0 and absf(st.global_position.y - y0) < 1.0, "vuelve a crecer en el techo")
	# Vagoneta.
	GameManager.reset_health()
	var cart: AnimatableBody2D = level.get_node("Rio/Vagoneta")
	var cx0 := cart.global_position.x
	sai.global_position = cart.global_position + Vector2(0, -30)
	sai.velocity = Vector2.ZERO
	Input.action_press("move_right")  # en la vagoneta no se camina
	await _frames(120)
	Input.action_release("move_right")
	var moved := cart.global_position.x - cx0
	_check(moved > 100.0, "la vagoneta avanza con Sai encima (%.0f px)" % moved)
	_check(absf(sai.global_position.x - cart.global_position.x) < 16.0, "Sai va dentro de la vagoneta")
	Input.action_press("jump")
	await _frames(15)
	Input.action_release("jump")
	await _frames(40)
	_check(absf(sai.global_position.x - cart.global_position.x) < 20.0 and sai.global_position.y < cart.global_position.y, "si salta vuelve a caer en la vagoneta")
	sai.global_position = Vector2(cx0 - 200, sai.global_position.y - 40)
	await _frames(60 * 6)
	_check(cart.global_position.x < cx0 + moved, "sin Sai vuelve sola al inicio")
	# Zona oscura.
	var env: Node = level.get_node("Ambiente")
	_put(400 * 16)
	await _frames(240)
	_check(env.current.dark > 0.9 and env.vignette.visible, "la caverna está oscura con luz alrededor de Sai")
	sai.facing = 1
	sai.fire_light_wave()
	await _frames(40)
	_check(env.vig_scale > 1.5, "la onda de luz ilumina la oscuridad un rato")
	await _frames(300)
	_check(env.vig_scale < 1.2, "luego vuelve la oscuridad")

	# Enemigos nuevos.
	_put(150 * 16)
	await _frames(5)
	var golem: Node = load("res://scenes/enemies/golem.tscn").instantiate()
	holder.add_child(golem)
	golem.global_position = sai.global_position + Vector2(60, 0)
	await _frames(5)
	golem.set_direction(-1)
	var hp0: int = golem.hp
	golem.take_damage(1, golem.global_position + Vector2(-20, 0))
	_check(golem.hp == hp0, "el gólem bloquea los golpes de frente")
	golem.take_damage(1, golem.global_position + Vector2(20, 0))
	_check(golem.hp == hp0 - 1, "por la espalda sí recibe daño")
	golem.take_light(3, golem.global_position + Vector2(-20, 0))
	await _frames(2)
	_check(golem.dead or golem.hp < hp0 - 1, "la onda de luz le hace daño de frente")
	var worm: Node = load("res://scenes/enemies/worm.tscn").instantiate()
	holder.add_child(worm)
	worm.global_position = sai.global_position + Vector2(160, 0)
	await _frames(10)
	_check(worm.collision_layer == 0, "el gusano escondido no se puede golpear")
	worm.global_position = sai.global_position + Vector2(40, 0)
	var out := false
	for i in 180:
		if worm.mode == worm.OUT:
			out = true
		GameManager.reset_health()
		await get_tree().physics_frame
	_check(out, "el gusano sale cuando Sai se acerca")
	var bug: Node = load("res://scenes/enemies/crystal_bug.tscn").instantiate()
	holder.add_child(bug)
	bug.global_position = sai.global_position + Vector2(80, 0)
	bug.set_direction(-1)
	var rolled := false
	for i in 150:
		if bug.mode == bug.ROLL:
			rolled = true
		GameManager.reset_health()
		await get_tree().physics_frame
	_check(rolled, "el bicho de cristal se hace bola y rueda hacia Sai")
	print("RESULTADO: ", "OK" if fails == 0 else "%d fallos" % fails)
	get_tree().quit(0 if fails == 0 else 1)


func _put(x: float) -> void:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, sai.global_position.y - 60), Vector2(x, 400))
	q.collision_mask = 1
	var r := sai.get_world_2d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		q = PhysicsRayQueryParameters2D.create(Vector2(x, -260), Vector2(x, 400))
		q.collision_mask = 1
		r = sai.get_world_2d().direct_space_state.intersect_ray(q)
	sai.global_position = (r.position if r else Vector2(x, -10)) + Vector2(0, -10)
	sai.velocity = Vector2.ZERO


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("OK    " if ok else "FALLO ") + what)
	if not ok:
		fails += 1
