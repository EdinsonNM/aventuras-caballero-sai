extends Node
## Prueba del slime azul: en los cuatro niveles hay slimes que se quedan en su
## suelo, y el gigante aguanta 3 golpes, se divide en dos crías y estas caen
## de un golpe.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/blue_slime_test.tscn -- [01|02|03|04]
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes.

const Slimes := preload("res://tools/blue_slimes.gd")

var level: Node2D
var fails := 0
var shots := OS.get_environment("CAPTURAS")


func _ready() -> void:
	var only := OS.get_cmdline_user_args()
	for path in Slimes.SPOTS:
		if only.size() > 0 and not only[0] in path:
			continue
		await _try_level(path, int(path.get_basename().right(1)))
	print("blue_slime_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
	get_tree().quit(fails)


func _try_level(path: String, n: int) -> void:
	GameManager.current_level = GameManager.LEVELS.find_custom(func(l): return l.scene == path)
	GameManager.checkpoint_position = null
	GameManager.level_flags.clear()
	GameManager.reset_health()
	level = load(path).instantiate()
	add_child(level)
	await _frames(300)
	var slimes := level.get_node("enemigos").get_children().filter(func(e): return e.name.begins_with(Slimes.PREFIX))
	_check(slimes.size() == Slimes.SPOTS[path].size(), "nivel %d: %d slimes azules" % [n, slimes.size()])
	for i in slimes.size():
		var d: Vector2 = slimes[i].global_position - Slimes.SPOTS[path][i]
		_check(absf(d.y) < 60.0 and absf(d.x) < 300.0, "nivel %d: %s sigue en su suelo %s" % [n, slimes[i].name, d])

	# Combate con el segundo, con Sai a su lado.
	var big: CharacterBody2D = slimes[1]
	var sai: CharacterBody2D = level.get_node("sai")
	big.global_position = Slimes.SPOTS[path][1]
	sai.global_position = big.global_position + Vector2(-60, -4)
	sai.facing = 1
	level.get_node("sai/Camera2D").reset_smoothing()
	var hp := GameManager.health + GameManager.shield
	await _frames(20)
	await _shot("nivel_%d_a" % n)
	for i in 300:
		if GameManager.health + GameManager.shield < hp:
			break
		await _frames(1)
	_check(GameManager.health + GameManager.shield < hp, "nivel %d: salta hacia Sai y le hace daño" % n)
	GameManager.reset_health()
	# Quieto y a salvo: aquí solo se prueba al slime.
	sai.set_physics_process(false)
	sai.global_position = big.global_position + Vector2(-60, -4)
	sai.invuln = 99.0
	for i in 3:
		_check(not big.dead, "nivel %d: vivo antes del golpe %d" % [n, i + 1])
		big.take_damage(1, sai.global_position)
		await _frames(2)
	_check(big.dead, "nivel %d: cae al tercer golpe" % n)
	await _frames(10)
	await _shot("nivel_%d_b" % n)
	var babies := level.get_node("enemigos").get_children().filter(func(e): return e.scene_file_path.ends_with("slime_blue_small.tscn"))
	_check(babies.size() == 2, "nivel %d: se divide en %d crías" % [n, babies.size()])
	for b in babies:
		b.take_damage(1, sai.global_position)
		_check(not b.dead, "nivel %d: cría protegida al nacer" % n)
	await _frames(60)
	for b in babies:
		_check(b.is_on_floor() or absf(b.global_position.y - big_y(path)) < 60.0, "nivel %d: cría en el suelo" % n)
		b.take_damage(1, sai.global_position)
		_check(b.dead, "nivel %d: cría cae de un golpe" % n)
	level.queue_free()
	await _frames(3)


func big_y(path: String) -> float:
	return Slimes.SPOTS[path][1].y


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
