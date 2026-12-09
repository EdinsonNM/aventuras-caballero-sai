extends Node
## Capturas del juego para enseñar cómo va (docs/screenshots/).
##   godot --path . --resolution 1920x1080 res://tools/tests/capture_screenshots.tscn

const OUT := "res://docs/screenshots/"
const LEVEL := "res://scenes/levels/level_01.tscn"

var level: Node2D


func _ready() -> void:
	var title: Node = load("res://scenes/ui/title.tscn").instantiate()
	add_child(title)
	await _wait(1.5)
	_shot("01_titulo")
	title.free()

	GameManager._story_key = "intro"
	GameManager._after_story = LEVEL
	var story: Node = load("res://scenes/ui/story.tscn").instantiate()
	add_child(story)
	await _wait(4.0)
	_shot("02_historia")
	story.free()

	var probe: Node2D = load(LEVEL).instantiate()
	var spots: Array = probe.get_node("Casas").spots
	var frag: Vector2 = probe.get_node("Fragment").position
	var potion3: Vector2 = probe.get_node("Pociones/Pocion3").position
	probe.free()

	# Inicio frente al castillo.
	await _load(null)
	await _wait(1.5)
	_shot("03_inicio")

	# Casa en llamas con enemigos atacando y luego cada tipo de aldeano.
	await _house_shot(spots[3], "familia", "04_casa_atacada", "05a_aldeanos_familia")
	await _house_shot(spots[3], "senora", "", "05b_aldeana_senora")
	await _house_shot(spots[3], "viejito", "", "05c_aldeano_viejito")

	# Túnel secreto: la cadena de explosiones persigue a Sai.
	await _load(Vector2(5370, -420))
	var sai: CharacterBody2D = level.get_node("sai")
	var tunnel: Node2D = level.get_node("TunelSecreto")
	for s in tunnel.get_node("Entrada").get_children():
		s.queue_free()
	var lever: Node2D = tunnel.get_node("Contenido/Palanca")
	sai.global_position = lever.global_position + Vector2(-14, -2)
	await _wait(1.0)
	lever.activate()
	Input.action_press("move_left")
	await _wait(2.6)
	_shot("06_tunel")
	Input.action_release("move_left")

	# Tormenta.
	await _load(potion3 + Vector2(-30, -10))
	await _wait(2.0)
	_shot("07_tormenta")

	# Anochecer con luciérnagas y el cristal.
	await _load(frag + Vector2(-70, -10))
	await _wait(2.0)
	_shot("08_noche")
	get_tree().quit()


func _house_shot(spot: Vector2, type: String, attacked_name: String, thanks_name: String) -> void:
	await _load(spot + Vector2(-400, -6), {"casa_tipo_3": type})
	var sai: CharacterBody2D = level.get_node("sai")
	var house: Node2D = level.get_node("Casas/Casa3")
	house.engage_distance = 20.0
	sai.global_position = spot + Vector2(-80, -20)
	await _wait(0.6)
	sai.set_physics_process(false)
	await _wait(1.6)
	if attacked_name != "":
		_shot(attacked_name)
	for e in house._alive():
		e.take_damage(99, sai.global_position)
	await _wait(4.6)
	_shot(thanks_name)


func _load(checkpoint, flags := {}) -> void:
	if level:
		level.free()
	GameManager.level_flags.clear()
	GameManager.level_flags["casas_elegidas"] = [3, 5]
	GameManager.level_flags.merge(flags, true)
	GameManager.checkpoint_position = checkpoint
	GameManager.reset_health()
	level = load(LEVEL).instantiate()
	add_child(level)
	await get_tree().process_frame


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(n: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	# Las ilustraciones pesan mucho en PNG: si pasa de ~1 MB, va en JPG.
	var png := img.save_png_to_buffer()
	if png.size() > 900_000:
		img.save_jpg(ProjectSettings.globalize_path(OUT + n + ".jpg"), 0.88)
	else:
		img.save_png(ProjectSettings.globalize_path(OUT + n + ".png"))
	print("ok ", n)
