extends Node
## Vida extra por monedas: cada 50 monedas +1 vida y el contador vuelve a 0
## (lo que sobra se queda). Las monedas puestas en el nivel, una vez
## recogidas, no reaparecen al morir (no se pueden repetir vidas).
##   godot --headless --path . res://tools/tests/coins_life_test.tscn
## Sin --headless guarda además la captura del "+1 VIDA".

var fails := 0


func _ready() -> void:
	await get_tree().process_frame
	GameManager.lives = 3
	GameManager.coins = 48
	GameManager.level_flags.clear()
	var level: Node2D = load("res://scenes/levels/level_01.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	var sai: CharacterBody2D = level.get_node("sai")
	var got := [0]
	GameManager.extra_life.connect(func(): got[0] += 1)
	GameManager.add_coin()
	_check(GameManager.coins == 49 and GameManager.lives == 3, "49 monedas: todavía 3 vidas")
	GameManager.add_coin(3)
	_check(GameManager.coins == 2 and GameManager.lives == 4 and got[0] == 1, "al pasar de 50: +1 vida y quedan 2 monedas (vidas=%d monedas=%d)" % [GameManager.lives, GameManager.coins])
	var shot_dir := ProjectSettings.globalize_path("res://docs/screenshots/")
	if DisplayServer.get_name() != "headless":
		await get_tree().create_timer(0.35).timeout
		get_viewport().get_texture().get_image().save_png(shot_dir + "vida_extra.png")
		print("captura vida_extra.png")
	# Las vidas se acumulan por encima de 3.
	for i in 3 * GameManager.COINS_PER_LIFE:
		GameManager.add_coin()
	_check(GameManager.lives == 7 and GameManager.coins == 2, "se acumulan vidas (vidas=%d)" % GameManager.lives)
	# Recoger una moneda del nivel y "morir" (recargar el nivel).
	var coin: Area2D = null
	for n in level.find_children("*", "Area2D", true, false):
		if n.get_script() == preload("res://scripts/coin.gd") and n.coin_id != "":
			coin = n
			break
	_check(coin != null, "hay monedas puestas en el nivel")
	var id: String = coin.coin_id
	var before := GameManager.coins
	sai.global_position = coin.global_position
	await get_tree().create_timer(0.3).timeout
	_check(GameManager.coins == before + 1 and GameManager.coin_taken(id), "recoge la moneda y queda apuntada")
	level.free()
	level = load("res://scenes/levels/level_01.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	var again := false
	for n in level.find_children("*", "Area2D", true, false):
		if n.get_script() == preload("res://scripts/coin.gd") and n.coin_id == id and not n.is_queued_for_deletion():
			again = true
	_check(not again, "al reaparecer en el nivel esa moneda ya no está")
	_check(GameManager.coins == before + 1, "al reaparecer se conservan las monedas")
	# Las monedas sueltas (cajas, aldeanos) no se apuntan.
	var loose: Area2D = preload("res://scenes/coin.tscn").instantiate()
	level.add_child(loose)
	_check(loose.coin_id == "", "las monedas de cajas y aldeanos no se apuntan")
	print("RESULTADO: ", "OK" if fails == 0 else "FALLO")
	get_tree().quit(1 if fails else 0)


func _check(ok: bool, what: String) -> void:
	print(("OK    " if ok else "FALLO ") + what)
	if not ok:
		fails += 1
