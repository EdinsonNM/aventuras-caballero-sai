extends Node
## Capturas del nivel 4 (Castillo de Morgrath) en docs/screenshots/level_04/.
##   godot --path . --resolution 1280x720 res://tools/tests/capture_level_04.tscn
## Con -- zonas solo hace las del nivel; con -- jefe solo el jefe y el final;
## con -- creditos solo los créditos.

const OUT := "res://docs/screenshots/level_04/"
const LEVEL := "res://scenes/levels/level_04.tscn"

var level: Node2D


func _ready() -> void:
	if Engine.has_meta("capture_level_04"):
		push_error("Sai murió durante las capturas")
		get_tree().quit(1)
		return
	Engine.set_meta("capture_level_04", true)
	var args := OS.get_cmdline_user_args()
	if "creditos" in args:
		await _credits()
		get_tree().quit()
		return
	if not "jefe" in args:
		await _zones()
	if "zonas" in args:
		get_tree().quit()
		return
	await _boss()
	await _ending()
	get_tree().quit()


func _zones() -> void:
	# [nombre, columna, fila del suelo, acción]
	for s in [["01_puente_levadizo", 14, 0, "palanca"], ["02_murallas_tormenta", 84, -6, "rayo"],
			["03_patio_canones", 160, 0, ""], ["04_jaula_aldeano", 124, 0, "jaula"],
			["05_torre_salto_pared", 221, 0, "pared"], ["06_almenas_doble_salto", 233, -29, ""],
			["07_mazmorras_sierras_fuego", 298, 2, ""], ["08_lava_derrumbes", 316, 2, ""],
			["09_biblioteca_oscura", 418, 2, ""], ["10_antorchas_onda", 446, 2, "onda"],
			["11_puerta_salon", 466, 2, ""]]:
		await _load(Vector2(s[1] * 16 + 8, s[2] * 16 - 6))
		var sai: CharacterBody2D = level.get_node("sai")
		sai.global_position = _ground(s[1] * 16 + 8, s[2])
		await _wait(1.6)
		match s[3]:
			"palanca":
				level.get_node("Murallas/PalancaPuente").activate()
				await _wait(1.4)
			"rayo":
				await _wait(1.0)
			"jaula":
				sai.facing = 1
				for i in 3:
					level.get_node("Patio/Jaula1").take_damage(1, sai.global_position)
				await _wait(1.0)
			"pared":
				sai.global_position = Vector2(221 * 16 + 4, -12 * 16)
				sai.velocity = Vector2(80, -60)
				await _wait(0.25)
			"onda":
				sai.facing = 1
				sai.fire_light_wave()
				await _wait(0.5)
		GameManager.reset_health()
		_shot(s[0])


func _boss() -> void:
	await _load(Vector2(470 * 16 + 8, 2 * 16 - 6))
	var sai: CharacterBody2D = level.get_node("sai")
	var arena: Node2D = level.get_node("SalonTrono")
	var boss: Node = arena.get_node("Morgrath")
	sai.global_position = arena.global_position + Vector2(90, -8)
	await _wait(1.8)
	GameManager.reset_health()
	_shot("12_morgrath_habla")
	while boss.mode == boss.ROAR:
		await get_tree().physics_frame
	boss.last_attack = ""
	boss.mode = boss.IDLE
	boss.timer = 99.0
	boss._choose_named("orbs")
	await _wait(0.9)
	GameManager.reset_health()
	_shot("13_orbes")
	await _wait(1.0)
	boss._choose_named("summon")
	await _wait(1.4)
	GameManager.reset_health()
	_shot("14_invoca_esqueletos")
	boss.take_damage(boss.max_hp / 3 + 1, sai.global_position)
	await _wait(2.8)
	GameManager.reset_health()
	_shot("15_fase2_plataformas")
	boss.mode = boss.IDLE
	boss.timer = 99.0
	boss._choose_named("bolts")
	await _wait(0.6)
	_shot("16_rayos_aviso")
	await _wait(1.2)
	boss._choose_named("flood")
	sai.global_position = boss.platforms[1].global_position + Vector2(0, -8)
	await _wait(1.8)
	GameManager.reset_health()
	_shot("17_inundacion_oscura")
	await _wait(2.0)
	boss.take_damage(boss.max_hp / 3, sai.global_position)
	await _wait(3.6)
	GameManager.reset_health()
	_shot("18_forma_final")
	boss.mode = boss.IDLE
	boss.timer = 99.0
	sai.global_position = _ground(boss.global_position.x - 70, 2)
	sai.facing = 1
	boss.facing = -1
	var orb := Area2D.new()
	orb.set_script(load("res://scripts/props/magic_orb.gd"))
	orb.radius = 6.0
	orb.color = Color(0.75, 0.4, 1.0)
	level.get_node("SalonTrono").add_child(orb)
	orb.global_position = sai.global_position + Vector2(40, -8)
	orb.launch(Vector2(-1, 0))
	await _wait(0.1)
	sai.fire_light_wave()
	await _wait(0.12)
	_shot("19_onda_devuelve_orbe")
	await _wait(0.6)
	GameManager.reset_health()
	_shot("20_escudo_roto")
	boss.take_damage(99, sai.global_position)
	await _wait(2.0)
	_shot("21_morgrath_vencido")
	await _wait(3.0)
	GameManager.reset_health()
	_shot("22_ultimo_fragmento")
	level.free()
	level = null


func _ending() -> void:
	GameManager._story_key = "after_level_04"
	GameManager._after_story = GameManager.CREDITS_SCENE
	for i in GameManager.STORIES["after_level_04"].size():
		var story: Node = load("res://scenes/ui/story.tscn").instantiate()
		add_child(story)
		if i > 0:
			story.set("index", i)
			story._show_page()
		await _wait(4.0)
		_shot("23_final_%d" % (i + 1))
		story.free()
	await _credits()


func _credits() -> void:
	var cred: Node = load(GameManager.CREDITS_SCENE).instantiate()
	add_child(cred)
	await _wait(11.0)
	_shot("24_creditos")
	cred.scroll.position.y = 200 - cred.scroll.size.y * 0.6
	await _wait(0.3)
	_shot("25_creditos_2")
	cred.scroll.position.y = -cred.scroll.size.y - 10
	await _wait(2.5)
	_shot("26_fin")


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
	GameManager.current_level = 4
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
