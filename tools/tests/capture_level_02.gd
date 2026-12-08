extends Node
## Capturas del nivel 2 (Bosque Marchito) en docs/screenshots/level_02/.
##   godot --path . --resolution 1920x1080 res://tools/tests/capture_level_02.tscn

const OUT := "res://docs/screenshots/level_02/"
const LEVEL := "res://scenes/levels/level_02.tscn"

var level: Node2D


func _ready() -> void:
	GameManager.current_level = 1
	# Zonas: entrada, corazón (liana), pantano, subida.
	for s in [["01_entrada", 12, 0], ["02_corazon_liana", 158, 0], ["03_corazon_arañas", 240, -3],
			["04_pantano", 340, -1], ["05_subida", 451, -1]]:
		await _load(Vector2(s[1] * 16 + 8, s[2] * 16 - 6))
		await _wait(2.2)
		_shot(s[0])

	# Jefe: entra al claro y pelea.
	await _load(Vector2(508 * 16, -22 * 16 - 6))
	var sai: CharacterBody2D = level.get_node("sai")
	sai.global_position.x = 528 * 16
	await _wait(2.6)
	_shot("06_jefe")
	var ent: Node = level.get_node("Claro/Ent")
	ent.take_damage(ent.max_hp / 2 + 1, sai.global_position)
	await _wait(2.0)
	_shot("07_jefe_furioso")
	ent.take_damage(99, sai.global_position)
	await _wait(3.4)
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
