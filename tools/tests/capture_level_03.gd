extends Node
## Capturas del nivel 3 (Cuevas Púrpura) en docs/screenshots/level_03/.
##   godot --path . --resolution 1920x1080 res://tools/tests/capture_level_03.tscn
## Con -- zonas solo hace las capturas del nivel (sin jefe ni historia).

const OUT := "res://docs/screenshots/level_03/"
const LEVEL := "res://scenes/levels/level_03.tscn"

var level: Node2D


func _ready() -> void:
	# Si Sai muere se recarga la escena: no repetir las capturas sin fin.
	if Engine.has_meta("capture_level_03"):
		push_error("Sai murió durante las capturas")
		get_tree().quit(1)
		return
	Engine.set_meta("capture_level_03", true)
	var only_zones := "zonas" in OS.get_cmdline_user_args()
	# [nombre, columna, fila del suelo, acción]
	for s in [["01_entrada_mina", 10, 0, ""], ["02_interruptor_puerta", 57, 0, "onda"],
			["03_plataformas_ritmo", 117, -2, ""], ["04_geiser", 152, -2, "geiser"],
			["05_puente_de_cristal", 180, -9, "onda"], ["06_vagoneta", 258, -4, "vagoneta"],
			["07_rio_geiser", 339, -4, ""], ["08_caverna_oscura", 380, -4, ""],
			["09_onda_ilumina", 386, -4, "onda"], ["10_caverna_puerta", 474, -4, "onda"]]:
		await _load(Vector2(s[1] * 16 + 8, s[2] * 16 - 6))
		var sai: CharacterBody2D = level.get_node("sai")
		sai.global_position = _ground(s[1] * 16 + 8, s[2])
		await _wait(1.6)
		match s[3]:
			"onda":
				sai.facing = 1
				sai.fire_light_wave()
				await _wait(0.45)
			"geiser":
				var g: Node2D = level.get_node("Mecanismos/Geiser1")
				sai.global_position = g.global_position + Vector2(0, -10)
				while not g.erupting:
					await get_tree().physics_frame
				await _wait(0.35)
			"vagoneta":
				var cart: Node2D = level.get_node("Rio/Vagoneta")
				sai.global_position = cart.global_position + Vector2(0, -26)
				await _wait(5.0)
		GameManager.reset_health()
		_shot(s[0])
	if only_zones:
		get_tree().quit()
		return

	# Jefe: entra al santuario y pelea.
	await _load(Vector2(503 * 16, -4 * 16 - 6))
	var sai2: CharacterBody2D = level.get_node("sai")
	sai2.global_position = _ground(522 * 16, -4)
	await _wait(2.6)
	GameManager.reset_health()
	_shot("11_jefe")
	var boss: Node = level.get_node("Santuario/GolemGuardian")
	# Terremoto: aviso en el suelo y ondas de cristal que Sai salta.
	await _wait(0.1)
	boss.shards_left = 0
	boss._quake_windup()
	await _wait(0.5)
	_shot("11b_aviso_terremoto")
	while boss.mode != boss.QUAKE:
		await get_tree().physics_frame
	await _wait(0.22)
	sai2.velocity.y = -330.0
	await _wait(0.2)
	GameManager.reset_health()
	_shot("11c_ondas_de_choque")
	await _wait(1.5)
	boss.take_damage(boss.max_hp / 3 + 1, sai2.global_position)
	await _wait(1.6)
	GameManager.reset_health()
	_shot("12_jefe_furioso")
	boss.take_damage(boss.max_hp / 3, sai2.global_position)
	await _wait(1.6)
	GameManager.reset_health()
	_shot("13_jefe_desatado")
	boss.take_damage(99, sai2.global_position)
	await _wait(2.5)
	GameManager.reset_health()
	await _wait(1.5)
	_shot("14_fragmento")
	level.free()
	level = null

	GameManager._story_key = "after_level_03"
	GameManager._after_story = "res://scenes/ui/title.tscn"
	for i in GameManager.STORIES["after_level_03"].size():
		var story: Node = load("res://scenes/ui/story.tscn").instantiate()
		add_child(story)
		if i > 0:
			story.set("index", i)
			story._show_page()
		await _wait(4.0)
		_shot("15_historia_%d" % (i + 1))
		story.free()
	get_tree().quit()


## Punto sobre el suelo de la fila dada (sin chocar con el techo).
func _ground(x: float, row: int) -> Vector2:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, row * 16 - 40), Vector2(x, 400))
	q.collision_mask = 1
	var r := get_viewport().world_2d.direct_space_state.intersect_ray(q)
	return (r.position if r else Vector2(x, row * 16)) + Vector2(0, -6)


func _load(checkpoint) -> void:
	if level:
		level.free()
	GameManager.level_flags.clear()
	GameManager.checkpoint_position = checkpoint
	GameManager.reset_health()
	GameManager.lives = 99
	GameManager.current_level = 2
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
