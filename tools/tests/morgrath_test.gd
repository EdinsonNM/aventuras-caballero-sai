extends Node
## Prueba del jefe final, Morgrath el Nigromante (salón del trono, nivel 4):
## - al entrar se cierra el muro, habla y suena la música del jefe final;
## - fase 1: orbes que dañan a Sai, teletransporte e invocación de esqueletos;
## - fase 2: plataformas flotantes, rayos y la inundación oscura que daña en
##   el suelo pero no sobre las plataformas;
## - fase 3: forma final con escudo; la espada no le hace nada, un orbe
##   devuelto con la onda de luz rompe el escudo y lo aturde;
## - al vencerlo sale el último fragmento, y al tomarlo empieza la historia
##   final que lleva a los créditos (con "Creado por Edinson y Sai" y FIN).
##   godot --headless --fixed-fps 60 --path . res://tools/tests/morgrath_test.tscn

var level: Node2D
var fails := 0


func _ready() -> void:
	GameManager.current_level = 4
	GameManager.level_flags.clear()
	GameManager.checkpoint_position = Vector2(470 * 16 + 8, 2 * 16 - 6)
	GameManager.lives = 99
	level = load("res://scenes/levels/level_04.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	var sai: CharacterBody2D = level.get_node("sai")
	var arena: Node2D = level.get_node("SalonTrono")
	var boss: CharacterBody2D = arena.get_node("Morgrath")
	sai.global_position = arena.global_position + Vector2(90, -8)
	await _frames(40)
	_check(arena.started, "empieza la pelea al entrar al salón del trono")
	_check(not arena.wall.get_node("CollisionShape2D").disabled, "se cierra el muro")
	_check(GameManager.current_track.ends_with("jefe_final.ogg"), "suena la música del jefe final")
	var dlg := get_tree().get_first_node_in_group("dialogo_jefe")
	_check(dlg != null and "caballero" in dlg.current_text(), "Morgrath habla al empezar")
	while boss.mode == boss.ROAR:
		await get_tree().physics_frame

	# --- Fase 1 ---
	_calm(boss)
	GameManager.reset_health()
	var h0: int = GameManager.health
	boss._choose_named("orbs")
	var seen := 0
	for i in 150:
		seen = maxi(seen, get_tree().get_nodes_in_group("orbes").size())
		await get_tree().physics_frame
	_check(seen > 0, "lanza orbes (%d a la vez)" % seen)
	_check(GameManager.health < h0, "los orbes dañan a Sai")
	_calm(boss)
	var x0: float = boss.global_position.x
	boss._choose_named("teleport")
	await _frames(70)
	_check(absf(boss.global_position.x - x0) > 1.0 and boss.sprite.modulate.a > 0.5, "se teletransporta")
	_calm(boss)
	boss._choose_named("summon")
	await _frames(90)
	_check(get_tree().get_nodes_in_group("esbirros").size() > 0, "invoca esqueletos")
	for e in get_tree().get_nodes_in_group("esbirros"):
		e.queue_free()

	# --- Fase 2 ---
	boss.take_damage(boss.max_hp / 3 + 1, sai.global_position)
	_check(boss.phase == 2, "fase 2 a 2/3 de vida")
	await _frames(200)
	_check(boss.platforms.size() == 3 and boss.flood != null, "aparecen plataformas flotantes")
	_calm(boss)
	boss._choose_named("bolts")
	await _frames(10)
	var bolts := 0
	for n in arena.get_children():
		if n.get_script() == preload("res://scripts/castle/lightning_strike.gd"):
			bolts += 1
	_check(bolts >= 3, "lanza rayos (%d)" % bolts)
	await _frames(100)
	_calm(boss)
	# Inundación: en el suelo hace daño, sobre una plataforma no.
	var plat: Node2D = boss.platforms[0]
	sai.global_position = plat.global_position + Vector2(0, -8)
	sai.velocity = Vector2.ZERO
	boss._choose_named("flood")
	await _frames(100)
	GameManager.reset_health()
	await _frames(60)
	_check(boss.flood.monitoring, "la inundación oscura cubre el suelo")
	_check(GameManager.health == GameManager.MAX_HEALTH, "sobre la plataforma Sai está a salvo")
	sai.global_position = Vector2(boss.arena_left + 40, boss.floor_y - 8)
	await _frames(30)
	_check(GameManager.health < GameManager.MAX_HEALTH, "en el suelo la inundación daña")
	await _frames(150)
	GameManager.reset_health()

	# --- Fase 3 ---
	_calm(boss)
	boss.take_damage(boss.max_hp / 3, sai.global_position)
	_check(boss.phase == 3, "fase 3 a 1/3 de vida")
	await _frames(240)
	_check(boss.shielded and boss.sprite.animation.ends_with("2"), "se transforma y se protege con un escudo")
	_calm(boss)
	var hp: int = boss.hp
	boss.take_damage(1, sai.global_position)
	_check(boss.hp == hp, "la espada no atraviesa el escudo")
	sai.global_position = Vector2(boss.global_position.x - 70, boss.floor_y - 8)
	sai.facing = 1
	await _frames(20)
	var orb := Area2D.new()
	orb.set_script(preload("res://scripts/props/magic_orb.gd"))
	arena.add_child(orb)
	orb.global_position = sai.global_position + Vector2(40, -8)
	orb.launch(Vector2(-1, 0))
	await _frames(4)
	sai.fire_light_wave()
	for i in 90:
		if not boss.shielded:
			break
		await get_tree().physics_frame
	_check(not boss.shielded and boss.mode == boss.STUN, "el orbe devuelto rompe el escudo y lo aturde")
	_check(boss.hp < hp, "el orbe devuelto le hace daño")
	var res := {"defeated": false}
	boss.defeated.connect(func(): res.defeated = true)
	_calm(boss)
	boss.take_damage(99, sai.global_position)
	for i in 400:
		if res.defeated:
			break
		GameManager.reset_health()
		await get_tree().physics_frame
	_check(res.defeated, "Morgrath es vencido")
	await _frames(80)
	var frag := arena.get_node_or_null("Fragment")
	_check(frag != null, "aparece el último fragmento")
	_check(arena.wall.get_node("CollisionShape2D").disabled, "se abre el muro")
	# Tomar el fragmento termina el juego: historia final y créditos.
	sai.global_position = frag.global_position
	await _frames(10)
	_check(frag.taken, "Sai toma el último fragmento")
	GameManager.fragments = 3
	GameManager.complete_level()
	_check(GameManager._story_key == "after_level_04", "empieza la historia final")
	_check(GameManager._after_story == GameManager.CREDITS_SCENE, "después de la historia vienen los créditos")
	_check(GameManager.fragments == 4, "Sai tiene los cuatro fragmentos")
	var lines := str(load("res://scripts/ui/credits.gd").lines())
	_check("Edinson y Sai" in lines and "Creado por" in lines, "los créditos dicen \"Creado por Edinson y Sai\"")
	var ending: Array = GameManager.STORIES["after_level_04"]
	_check("carta" in ending[-2].text and "nueva aventura" in ending[-1].text, "antes de los créditos llega la carta que pide ayuda a Sai")
	for page in GameManager.STORIES["after_level_04"]:
		_check(ResourceLoader.exists(page.image), "ilustración " + page.image.get_file())
	print("morgrath_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
	get_tree().quit(fails)
	set_process(false)


## Deja a Morgrath quieto entre ataques forzados.
func _calm(boss: Node) -> void:
	boss.mode = boss.IDLE
	boss.timer = 99.0
	boss.last_attack = ""


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok  " if ok else "  FALLO ") + what)
	if not ok:
		fails += 1
