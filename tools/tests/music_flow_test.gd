extends Node
## Música en el flujo real del juego: abre cada nivel como lo hace el juego
## (cambiando de escena) y también "a mano" (como F6 en el editor) y mira qué
## pista suena. Mejor sin --headless para oírla de verdad.
##   godot --path . res://tools/tests/music_flow_test.tscn

var fails := 0


func _ready() -> void:
	# Abre los niveles 2 y 3 directamente con current_level todavía en 0
	# (lo que pasa al probar un nivel con F6).
	get_tree().node_added.connect(func(n):
		if n.is_in_group("enemigos"):
			n.queue_free())
	for lv in [1, 2, 0]:
		GameManager.current_level = 0
		var level: Node = load(GameManager.LEVELS[lv].scene).instantiate()
		add_child(level)
		await get_tree().create_timer(1.5).timeout
		var want: String = GameManager.LEVELS[lv].music
		var now: String = GameManager.music.stream.resource_path if GameManager.music.stream else ""
		_check(now == want and GameManager.music.playing, "abriendo %s suena %s (suena: %s)" % [GameManager.LEVELS[lv].scene.get_file(), want.get_file(), now.get_file()])
		var hud_ok: bool = level.get_node("HUD").level_label.text.begins_with("Nivel %d" % (lv + 1))
		_check(hud_ok, "y el HUD dice Nivel %d" % (lv + 1))
		level.free()
	# Al pasar de nivel (historia -> siguiente nivel) cambia la música.
	GameManager.current_level = 1
	var l2: Node = load(GameManager.LEVELS[1].scene).instantiate()
	add_child(l2)
	await get_tree().create_timer(0.5).timeout
	l2.free()
	GameManager.current_level = 2
	var l3: Node = load(GameManager.LEVELS[2].scene).instantiate()
	add_child(l3)
	await get_tree().create_timer(1.5).timeout
	_check(GameManager.music.stream.resource_path == GameManager.LEVELS[2].music, "del nivel 2 al 3 cambia a la música de las cuevas")
	l3.free()
	print("RESULTADO: ", "OK" if fails == 0 else "FALLO")
	get_tree().quit(1 if fails else 0)


func _check(ok: bool, what: String) -> void:
	print(("OK    " if ok else "FALLO ") + what)
	if not ok:
		fails += 1
