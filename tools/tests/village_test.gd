extends Node
## Casas atacadas: se eligen al azar y la elección se mantiene al reaparecer;
## los enemigos golpean la casa hasta que Sai se acerca; al morir todos sale
## el aldeano, da las gracias y lanza monedas; la casa queda salvada.
##   godot --headless --path . res://tools/tests/village_test.tscn

var fails := 0
var level: Node2D
var sai: CharacterBody2D


func _ready() -> void:
	GameManager.checkpoint_position = null
	# 1. Elección aleatoria guardada.
	GameManager.level_flags.clear()
	await _load()
	var chosen: Array = GameManager.level_flags.get("casas_elegidas", [])
	var spots: Array = level.get_node("Casas").spots
	_check(spots.size() >= 6, "hay %d sitios posibles para casas" % spots.size())
	_check(chosen.size() == 3 and level.get_node("Casas").get_child_count() == 3, "se eligen 3 casas: %s" % [chosen])
	await _reload()
	_check(GameManager.level_flags.get("casas_elegidas") == chosen and level.get_node("Casas").get_child_count() == 3, "al reaparecer son las mismas casas")

	# 2. Semilla forzada: casas 0, 2 y 5.
	GameManager.level_flags.clear()
	GameManager.level_flags["casas_elegidas"] = [0, 2, 5]
	GameManager.level_flags["casa_tipo_0"] = "familia"
	await _reload()
	var house: Node2D = level.get_node("Casas/Casa0")
	_check(house.global_position.is_equal_approx(spots[0]), "casa 0 en su sitio")
	var alive: Array = house._alive()
	_check(alive.size() >= 3, "casa 0 rodeada por %d enemigos" % alive.size())
	_check(house.sprite.frame == 1 and house.fire.emitting, "la casa arde")
	_check(not alive[0].is_physics_processing(), "con Sai lejos los enemigos atacan la casa")
	sai.global_position = house.global_position + Vector2(-120, -4)
	await get_tree().create_timer(0.3).timeout
	_check(house.engaged and alive[0].is_physics_processing(), "al acercarse Sai van a por él")

	# Matar a todos.
	for e in alive:
		e.take_damage(99, sai.global_position)
	await get_tree().create_timer(2.0).timeout
	_check(house.saved and house.sprite.frame == 0 and not house.fire.emitting, "casa salvada, sin fuego")
	var people: Array = house.residents()
	var kinds := people.map(func(p): return p.kind)
	_check(kinds.size() >= 3 and kinds[0] == "man" and "woman" in kinds and "girl" in kinds, "sale la familia: %s" % [kinds])
	var villager: Node2D = people[0]
	var h_man: float = villager.spr.sprite_frames.get_frame_texture("idle", 0).get_height()
	var h_girl: float = people[kinds.find("girl")].spr.sprite_frames.get_frame_texture("idle", 0).get_height()
	_check(h_man >= 24.0 and h_girl < h_man, "tamaño como Sai (padre %d px, hija %d px)" % [h_man, h_girl])
	_check(villager.z_index > 0, "los aldeanos se dibujan delante de las monedas")
	for i in 50:
		if villager._bubble.visible:
			break
		await get_tree().create_timer(0.1).timeout
	_check(villager._bubble.visible and villager._label.text in house.RESIDENTS.familia.lines, "el padre da las gracias: %s" % villager._label.text)
	await get_tree().create_timer(2.4).timeout
	var coins := []
	for c in house.get_children():
		if c.scene_file_path.ends_with("coin.tscn"):
			coins.append(c)
	_check(coins.size() >= 8, "lanza %d monedas" % coins.size())
	var xs := coins.map(func(c): return roundi(c.global_position.x))
	var distinct := {}
	for x in xs:
		distinct[x] = true
	_check(distinct.size() >= coins.size() - 1, "monedas repartidas por el suelo, no apiladas")
	var before := GameManager.coins
	for c in coins:
		sai.global_position = c.global_position + Vector2(0, 8)
		sai.velocity = Vector2.ZERO
		await get_tree().physics_frame
		await get_tree().physics_frame
	_check(GameManager.coins >= before + 10, "Sai recoge las monedas (%d -> %d)" % [before, GameManager.coins])
	_check(GameManager.level_flags.get("casa_salvada_0", false), "queda guardada como salvada")

	# 3. Al reaparecer: casa 0 salvada con su aldeano, la 2 sigue atacada.
	await _reload()
	house = level.get_node("Casas/Casa0")
	_check(house.saved and house._alive().is_empty() and house.sprite.frame == 0, "al reaparecer la casa 0 sigue salvada y sin enemigos")
	var h2: Node2D = level.get_node("Casas/Casa2")
	_check(not h2.saved and h2._alive().size() >= 3, "la casa 2 sigue atacada")
	print("RESULTADO: ", "OK" if fails == 0 else "%d fallos" % fails)
	get_tree().quit(fails)


func _load() -> void:
	level = load("res://scenes/levels/level_01.tscn").instantiate()
	add_child(level)
	level.get_node("killZone").queue_free()
	await get_tree().physics_frame
	sai = level.get_node("sai")
	await get_tree().physics_frame


func _reload() -> void:
	level.queue_free()
	await get_tree().process_frame
	await _load()


func _check(ok: bool, what: String) -> void:
	print(("  ok  " if ok else "  FALLA ") + what)
	if not ok:
		fails += 1
