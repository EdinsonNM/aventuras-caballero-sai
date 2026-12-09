extends Node
## Prueba del jefe del Bosque Marchito y del ataque cargado:
## - al entrar al claro se cierra el muro y despierta el Ent;
## - el Ent lanza raíces y golpes, pasa a fase 2 a mitad de vida;
## - al vencerlo se abre el muro y aparece el fragmento;
## - el ataque cargado (mantener J) lanza una onda de luz que hace daño.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/boss_test.tscn

var level: Node2D
var fails := 0


func _ready() -> void:
	GameManager.current_level = 1
	GameManager.level_flags.clear()
	GameManager.checkpoint_position = null
	GameManager.abilities["charged_attack"] = false
	level = load("res://scenes/levels/level_02.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	_check(GameManager.has_ability("high_jump"), "el nivel 2 da el salto alto")
	var sai: CharacterBody2D = level.get_node("sai")
	var arena: Node2D = level.get_node("Claro")
	var ent: CharacterBody2D = arena.get_node("Ent")
	var wall: StaticBody2D = arena.get_node("Muro")
	var res := {"roots": 0, "hits": 0}
	GameManager.health_changed.connect(func(v, _m): if v < GameManager.MAX_HEALTH: res.hits += 1)

	# Entra al claro.
	sai.global_position = arena.global_position + Vector2(90, -12)
	await _frames(40)
	_check(arena.started, "se activa la pelea al entrar al claro")
	_check(not wall.get_node("CollisionShape2D").disabled, "se cierra el muro a la espalda")
	_check(arena.bar_layer.visible, "se ve la barra de vida del jefe")
	var dlg := get_tree().get_first_node_in_group("dialogo_jefe")
	_check(dlg != null and dlg.is_talking() and "Morgrath" in dlg.current_text(), "el Ent habla al empezar la pelea")
	while ent.mode == ent.ROAR:
		await get_tree().physics_frame
	# Sai se queda lejos: el Ent lanza raíces bajo sus pies.
	for i in 400:
		if GameManager.health < GameManager.MAX_HEALTH:
			GameManager.reset_health()
		res.roots = maxi(res.roots, get_tree().get_nodes_in_group("raices").filter(func(r): return r.one_shot).size())
		await get_tree().physics_frame
	_check(res.roots > 0, "el Ent lanza raíces (%d a la vez)" % res.roots)
	_check(res.hits > 0, "las raíces hacen daño a Sai (%d golpes)" % res.hits)
	# Se acerca: golpe de rama.
	sai.global_position = ent.global_position + Vector2(-50, -12)
	var slammed := false
	for i in 300:
		if GameManager.health < GameManager.MAX_HEALTH:
			GameManager.reset_health()
		if ent.mode == ent.SLAM:
			slammed = true
		await get_tree().physics_frame
	_check(slammed, "el Ent golpea con la rama si Sai está cerca")

	# Ataque cargado sin la habilidad: no hay onda.
	sai.global_position = ent.global_position + Vector2(-90, -12)
	sai.facing = 1
	await _frames(5)
	var hp0: int = ent.hp
	await _charge(sai)
	_check(_waves() == 0, "sin el fragmento 2 no hay ataque cargado")
	# Con la habilidad: onda de luz que hace daño.
	GameManager.abilities["charged_attack"] = true
	hp0 = ent.hp
	await _charge(sai)
	var saw_wave := _waves() > 0
	await _frames(30)
	_check(saw_wave, "con el fragmento 2, mantener J lanza una onda de luz")
	_check(ent.hp <= hp0 - 3, "la onda de luz daña al Ent (%d -> %d)" % [hp0, ent.hp])

	# Fase 2.
	ent.take_damage(ent.hp - ent.max_hp / 2, sai.global_position)
	await _frames(10)
	_check(ent.phase == 2, "a mitad de vida pasa a la fase 2")
	await _frames(90)
	var wisps := get_tree().get_nodes_in_group("enemigos").filter(func(e): return str(e.get_script().resource_path).ends_with("wisp.gd") and e.global_position.distance_to(ent.global_position) < 200)
	_check(wisps.size() >= 2, "en la fase 2 llama fuegos fatuos (%d)" % wisps.size())
	# Derrota.
	ent.take_damage(999, sai.global_position)
	await _frames(150)
	_check(ent.dead, "el Ent cae")
	var frag := arena.get_node_or_null("Fragment")
	_check(frag != null, "aparece el fragmento del Cristal")
	_check(wall.get_node("CollisionShape2D").disabled, "se abre el muro")
	_check(GameManager.LEVELS.size() >= 2 and GameManager.LEVELS[1].ability == "charged_attack", "el fragmento 2 da el ataque cargado")
	print("RESULTADO: ", "OK" if fails == 0 else "%d fallos" % fails)
	get_tree().quit(0 if fails == 0 else 1)


func _charge(sai: Node) -> void:
	Input.action_press("attack")
	await _frames(55)
	Input.action_release("attack")
	await _frames(2)


func _waves() -> int:
	var n := 0
	for c in level.get_children():
		if c.get_script() and str(c.get_script().resource_path).ends_with("light_wave.gd"):
			n += 1
	return n


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("OK    " if ok else "FALLO ") + what)
	if not ok:
		fails += 1
