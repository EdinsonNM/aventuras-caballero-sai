extends Node
## Capturas del nivel 2 (Bosque Marchito) en docs/screenshots/level_02/.
##   godot --path . --resolution 1920x1080 res://tools/tests/capture_level_02.tscn

const OUT := "res://docs/screenshots/level_02/"
const LEVEL := "res://scenes/levels/level_02.tscn"

var level: Node2D


func _ready() -> void:
	# Si Sai muere se recarga la escena: no repetir las capturas sin fin.
	if Engine.has_meta("capture_level_02"):
		push_error("Sai murió durante las capturas")
		get_tree().quit(1)
		return
	Engine.set_meta("capture_level_02", true)
	GameManager.current_level = 1
	# Zonas: entrada, corazón (liana), pantano, subida.
	for s in [["01_entrada", 12, 0], ["02_corazon_liana", 158, 0], ["03_corazon_arañas", 240, -3],
			["04_pantano", 340, -1], ["05_subida", 451, -1]]:
		await _load(Vector2(s[1] * 16 + 8, -6))
		await get_tree().physics_frame
		level.get_node("sai").global_position = _ground(s[1] * 16 + 8)
		if s[0] == "03_corazon_arañas":
			# Sai pasa bajo la araña para que baje de su hilo y se vea.
			var sp: Node2D = level.get_node("enemigos/spider_2")
			var sai0: Node2D = level.get_node("sai")
			sai0.global_position = _ground(sp.global_position.x)
			await _wait(0.5)
			sai0.global_position = _ground(sp.global_position.x - 70)
			await _wait(0.35)
		else:
			await _wait(2.2)
		_shot(s[0])

	# Jefe: entra al claro y pelea.
	await _load(Vector2(508 * 16, -22 * 16 - 6))
	var sai: CharacterBody2D = level.get_node("sai")
	sai.global_position.x = 575 * 16
	await _wait(2.6)
	GameManager.reset_health()
	_shot("06_jefe")
	var ent: Node = level.get_node("Claro/Ent")
	ent.take_damage(ent.max_hp / 2 + 1, sai.global_position)
	await _wait(1.3)
	GameManager.reset_health()
	_shot("07_jefe_furioso")
	ent.take_damage(99, sai.global_position)
	await _wait(1.0)
	sai.global_position.x = 540 * 16
	GameManager.reset_health()
	await _wait(2.4)
	_shot("08_fragmento")
	level.free()
	level = null

	if not GameManager.STORIES.has("after_level_02"):
		get_tree().quit()
		return
	GameManager._story_key = "after_level_02"
	GameManager._after_story = "res://scenes/ui/title.tscn"
	for i in GameManager.STORIES["after_level_02"].size():
		var story: Node = load("res://scenes/ui/story.tscn").instantiate()
		add_child(story)
		if i > 0:
			story.set("index", i)
			story._show_page()
		await _wait(4.0)
		_shot("09_historia_%d" % (i + 1))
		story.free()
	get_tree().quit()


## Punto sobre el suelo (mundo, capa 1) en la columna x.
func _ground(x: float) -> Vector2:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, -800), Vector2(x, 400))
	q.collision_mask = 1
	var r := get_viewport().world_2d.direct_space_state.intersect_ray(q)
	return (r.position if r else Vector2(x, -6)) + Vector2(0, -6)


func _load(checkpoint) -> void:
	if level:
		level.free()
	GameManager.level_flags.clear()
	GameManager.checkpoint_position = checkpoint
	GameManager.reset_health()
	GameManager.lives = GameManager.MAX_LIVES
	GameManager.current_level = 1
	level = load(LEVEL).instantiate()
	add_child(level)
	await get_tree().process_frame


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(n: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var png := img.save_png_to_buffer()
	if png.size() > 900_000:
		img.save_jpg(ProjectSettings.globalize_path(OUT + n + ".jpg"), 0.88)
	else:
		img.save_png(ProjectSettings.globalize_path(OUT + n + ".png"))
	print("captura ", n)
