extends Node
## Zonas de ambiente: la zona cambia con la x de Sai (con transición) y al
## aparecer en un checkpoint se aplica al instante.
##   godot --headless --path . res://tools/tests/environment_test.tscn

var fails := 0


func _ready() -> void:
	# Aparece en el checkpoint 2 (zona de tormenta): debe aplicarse ya.
	var probe: Node2D = load("res://scenes/levels/level_01.tscn").instantiate()
	var cp2: Vector2 = (probe.get_node("Checkpoint2") as Node2D).position
	probe.free()
	GameManager.checkpoint_position = cp2
	var level: Node2D = load("res://scenes/levels/level_01.tscn").instantiate()
	add_child(level)
	level.get_node("killZone").queue_free()
	for i in 3:
		await get_tree().process_frame
	var env = level.get_node("Ambiente")
	var Z: Array = env.ZONES
	_check(env.ZONES[env.zone].name == "tormenta", "checkpoint 2 empieza en tormenta (%s)" % Z[env.zone].name)
	_check(env.tint.color.is_equal_approx(Z[2].world), "tinte de tormenta aplicado al instante")
	_check(env.rain.emitting and not env.leaves.emitting, "llueve y no hay hojas")
	GameManager.checkpoint_position = null

	# Caminar hacia la zona final: transición suave.
	var sai: Node2D = level.get_node("sai")
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	sai.process_mode = Node.PROCESS_MODE_DISABLED
	sai.global_position = Vector2(12500, -600)
	await get_tree().create_timer(0.5).timeout
	_check(Z[env.zone].name == "anochecer", "zona final: anochecer")
	_check(not env.tint.color.is_equal_approx(Z[3].world), "a medio camino de la transición")
	await get_tree().create_timer(3.0).timeout
	_check(env.tint.color.is_equal_approx(Z[3].world), "transición terminada")
	_check(env.fireflies.emitting and not env.rain.emitting, "luciérnagas y sin lluvia")
	_check(env.crystal_light != null and env.crystal_light.energy > 1.0, "el cristal brilla")

	sai.global_position = Vector2(0, -600)
	await get_tree().create_timer(3.5).timeout
	_check(Z[env.zone].name == "dia" and env.leaves.emitting, "vuelta al día con hojas")
	print("RESULTADO: ", "OK" if fails == 0 else "%d fallos" % fails)
	get_tree().quit(fails)


func _check(ok: bool, what: String) -> void:
	print(("  ok  " if ok else "  FALLA ") + what)
	if not ok:
		fails += 1
