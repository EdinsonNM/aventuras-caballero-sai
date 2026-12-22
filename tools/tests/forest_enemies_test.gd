extends Node
## Enemigos y trampas del Bosque Marchito: siguen sobre el suelo, el lobo
## embiste, la araña baja de su hilo, el fuego fatuo no se puede pisar, el
## veneno quema y lanza hacia arriba, los troncos caen y vuelven.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/forest_enemies_test.tscn

var level: Node2D
var fails := 0


func _ready() -> void:
	GameManager.current_level = 1
	GameManager.level_flags.clear()
	GameManager.lives = 99
	GameManager.checkpoint_position = null
	level = load("res://scenes/levels/level_02.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	var sai: CharacterBody2D = level.get_node("sai")
	sai.set_physics_process(false)
	sai.global_position = Vector2(-60, -200)
	var start := {}
	for e in level.get_node("enemigos").get_children():
		if e is CharacterBody2D:
			start[e] = e.global_position
	await _frames(240)
	var moved := 0
	for e in start:
		if not is_instance_valid(e):
			print("  desaparecido ", e)
			moved += 1
			continue
		var d: Vector2 = e.global_position - start[e]
		if absf(d.y) > 40.0:
			print("  %s se movió %s" % [e.name, d])
			moved += 1
	_check(moved == 0, "%d enemigos estables en su sitio" % start.size())
	sai.set_physics_process(true)

	# Lobo: embiste al ver a Sai a su altura.
	var wolf: Node2D = level.get_node("enemigos/wolf_1")
	sai.global_position = wolf.global_position + Vector2(110, -10)
	var charged := false
	for i in 120:
		GameManager.reset_health()
		if wolf.mode == wolf.CHARGE:
			charged = true
		await get_tree().physics_frame
	_check(charged, "el lobo embiste a Sai")

	# Araña: baja al pasar Sai por debajo.
	var spider: Node2D = level.get_node("enemigos/spider_1")
	var sy := spider.global_position.y
	sai.global_position = Vector2(spider.global_position.x, spider.global_position.y + 70)
	var low := sy
	for i in 60:
		GameManager.reset_health()
		low = maxf(low, spider.global_position.y)
		await get_tree().physics_frame
	_check(low > sy + 30.0, "la araña baja de su hilo (%.0f px)" % (low - sy))

	# Fuego fatuo: no se puede pisar.
	var wisp: Node = level.get_node("enemigos/wisp_1")
	_check(not wisp.stompable, "el fuego fatuo no se puede pisar")

	# Veneno: quita vida y lanza hacia arriba.
	var pool: Area2D = level.get_node("Trampas/Veneno1")
	GameManager.reset_health()
	sai.invuln = 0.0
	sai.global_position = pool.global_position + Vector2(0, -20)
	sai.velocity = Vector2.ZERO
	var up := false
	for i in 40:
		if sai.velocity.y < -250.0:
			up = true
		await get_tree().physics_frame
	_check(GameManager.health < GameManager.MAX_HEALTH, "el agua venenosa quita un corazón")
	_check(up, "el veneno lanza a Sai hacia arriba")
	GameManager.reset_health()
	await _frames(80)

	# Tronco: se cae al pisarlo y vuelve.
	var log_node: Node2D = level.get_node("Trampas/Tronco1")
	var ly := log_node.position.y
	sai.global_position = log_node.global_position + Vector2(0, -14)
	sai.velocity = Vector2.ZERO
	var fell := false
	for i in 90:
		GameManager.reset_health()
		if log_node.position.y > ly + 20.0:
			fell = true
			break
		await get_tree().physics_frame
	_check(fell, "el tronco se cae al pisarlo")
	sai.global_position = Vector2(cx(110), -40)
	sai.velocity = Vector2.ZERO
	await _frames(200)
	_check(absf(log_node.position.y - ly) < 0.5, "el tronco vuelve a su sitio")
	print("RESULTADO: ", "OK" if fails == 0 else "%d fallos" % fails)
	get_tree().quit(0 if fails == 0 else 1)


func cx(c: int) -> float:
	return c * 16.0 + 8.0


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("OK    " if ok else "FALLO ") + what)
	if not ok:
		fails += 1
