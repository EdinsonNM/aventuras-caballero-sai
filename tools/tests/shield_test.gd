extends Node
## Pociones: la de vida se toma aunque la vida esté llena (corazones extra
## hasta 6); la de escudo da corazones azules que se gastan antes que los
## rojos; HUD con la fila azul debajo de la roja y burbuja azul en Sai.
##   godot --headless --path . res://tools/tests/shield_test.tscn
## Sin --headless guarda capturas del HUD y del aura.

var fails := 0
var shots := DisplayServer.get_name() != "headless"


func _ready() -> void:
	GameManager.current_level = 0
	GameManager.reset_health()
	var level: Node2D = load("res://scenes/levels/level_01.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.queue_free()
	var sai: CharacterBody2D = level.get_node("sai")
	var hud := level.get_node("HUD")
	sai.global_position = Vector2(500, sai.global_position.y)
	await _wait(0.5)
	# Poción de vida con la vida llena: corazón extra.
	await _take(level, sai, "res://scenes/health_potion.tscn")
	_check(GameManager.health == 4, "con vida llena la poción suma un corazón extra (%d)" % GameManager.health)
	for i in 4:
		await _take(level, sai, "res://scenes/health_potion.tscn")
	_check(GameManager.health == GameManager.HEALTH_CAP, "los corazones rojos llegan hasta %d" % GameManager.HEALTH_CAP)
	var left: bool = await _take(level, sai, "res://scenes/health_potion.tscn")
	_check(left, "con %d corazones la poción se queda en su sitio" % GameManager.HEALTH_CAP)
	_check(_visible(hud.hearts) == 6, "el HUD muestra 6 corazones rojos")
	# Escudo.
	await _take(level, sai, "res://scenes/shield_potion.tscn")
	_check(GameManager.shield == 2, "la poción de escudo da 2 corazones azules")
	var aura: Node2D = sai.get_node("Escudo")
	await _wait(0.4)
	_check(aura.visible and aura.shown > 0.9, "Sai tiene la burbuja azul")
	_check(hud.shield_box.visible and _visible(hud.shields) == 2, "fila de corazones azules en el HUD")
	var red_y: float = hud.hearts_box.global_position.y
	_check(hud.shield_box.global_position.y > red_y, "los azules están debajo de los rojos")
	if shots:
		_shot("escudo_hud_aura.png")
	await _take(level, sai, "res://scenes/shield_potion.tscn")
	_check(GameManager.shield == GameManager.SHIELD_CAP, "el escudo llega hasta %d" % GameManager.SHIELD_CAP)
	# El daño gasta primero el escudo.
	GameManager.health = 3
	GameManager.health_changed.emit(3, 3)
	for i in 4:
		sai.invuln = 0.0
		sai.take_hit(1, sai.global_position + Vector2(20, 0))
		await _wait(0.1)
	_check(GameManager.shield == 0 and GameManager.health == 3, "4 golpes gastan los 4 azules y ningún rojo (rojos=%d)" % GameManager.health)
	await _wait(0.5)
	_check(not aura.visible, "al gastar el último azul la burbuja se rompe")
	_check(not hud.shield_box.visible, "sin escudo la fila azul desaparece")
	sai.invuln = 0.0
	sai.take_hit(1, sai.global_position + Vector2(20, 0))
	_check(GameManager.health == 2, "luego el daño quita corazones rojos")
	# Corazones extra se pierden con el daño normal.
	GameManager.heal(4)
	_check(GameManager.health == 6, "6 corazones")
	sai.invuln = 0.0
	sai.take_hit(1, sai.global_position + Vector2(20, 0))
	_check(GameManager.health == 5, "un golpe quita un corazón extra")
	# Al perder una vida vuelve a 3 rojos sin escudo (lo que hace lose_life).
	GameManager.add_shield(2)
	GameManager.reset_health()
	_check(GameManager.health == 3 and GameManager.shield == 0, "al perder una vida: 3 corazones y sin escudo")
	# Cada nivel tiene pociones de escudo.
	for i in GameManager.LEVELS.size():
		if GameManager.LEVELS[i].get("interlude", false):
			continue
		var lv: Node = load(GameManager.LEVELS[i].scene).instantiate()
		var n := 0
		for c in lv.find_children("*", "Area2D", true, false):
			if c.get_script() == preload("res://scripts/health_potion.gd") and c.kind == "escudo":
				n += 1
		var crate := false
		for c in lv.find_children("*", "StaticBody2D", true, false):
			if "drop" in c and c.drop == "shield":
				crate = true
		_check(n >= 2 and crate, "nivel %d: %d pociones de escudo y una caja que suelta otra" % [i + 1, n])
		lv.free()
	print("RESULTADO: ", "OK" if fails == 0 else "FALLO")
	get_tree().quit(1 if fails else 0)


## Pone una poción sobre Sai; devuelve true si se quedó sin tomar.
func _take(level: Node, sai: Node2D, scene: String) -> bool:
	var p: Area2D = load(scene).instantiate()
	level.add_child(p)
	p.global_position = sai.global_position + Vector2(0, 6)
	await _wait(0.45)
	var left: bool = is_instance_valid(p) and not p.taken
	if is_instance_valid(p):
		p.queue_free()
	return left


func _visible(arr: Array) -> int:
	return arr.filter(func(h): return h.visible).size()


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(name: String) -> void:
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://docs/screenshots/" + name))
	print("captura ", name)


func _check(ok: bool, what: String) -> void:
	print(("OK    " if ok else "FALLO ") + what)
	if not ok:
		fails += 1
