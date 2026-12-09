extends Node
## Música: cada nivel tiene la suya, cambia al empezar la pelea con el jefe,
## suena el jingle de victoria al vencerlo y luego vuelve la del nivel; al
## reaparecer tras morir en el jefe vuelve la del nivel.
##   godot --headless --path . res://tools/tests/music_test.tscn

var fails := 0


func _ready() -> void:
	var paths := {}
	for i in GameManager.LEVELS.size():
		var m: String = GameManager.LEVELS[i].get("music", "")
		_check(ResourceLoader.exists(m), "nivel %d tiene música (%s)" % [i + 1, m.get_file()])
		paths[m] = true
	_check(paths.size() == GameManager.LEVELS.size(), "cada nivel tiene una música distinta")
	for m in [GameManager.MUSIC_BOSS, GameManager.MUSIC_VICTORY]:
		_check(ResourceLoader.exists(m), "existe " + m.get_file())
	# Sin enemigos que maten a Sai (recargaría la escena de la prueba).
	get_tree().node_added.connect(func(n):
		if n.is_in_group("enemigos") and not n.has_method("awaken"):
			n.queue_free())
	for lv in [1, 2]:
		GameManager.current_level = lv
		GameManager.checkpoint_position = null
		var level: Node2D = load(GameManager.LEVELS[lv].scene).instantiate()
		add_child(level)
		await get_tree().create_timer(1.2).timeout
		var want: String = GameManager.LEVELS[lv].music
		_check(GameManager.current_track == want and GameManager.music.playing, "nivel %d: suena %s" % [lv + 1, want.get_file()])
		var arena: Node = null
		for n in level.get_children():
			if n.has_method("start_fight"):
				arena = n
		arena.start_fight()
		await get_tree().create_timer(0.8).timeout
		_check(GameManager.current_track == GameManager.MUSIC_BOSS and GameManager.music.playing, "nivel %d: música de jefe en la pelea" % [lv + 1])
		_check(not GameManager._music_b.playing, "la música anterior se apagó con fundido")
		# Morir en el jefe: al recargar el nivel vuelve su música.
		level.free()
		level = load(GameManager.LEVELS[lv].scene).instantiate()
		add_child(level)
		await get_tree().create_timer(1.2).timeout
		_check(GameManager.current_track == want, "nivel %d: al reaparecer vuelve la música del nivel" % [lv + 1])
		for n in level.get_children():
			if n.has_method("start_fight"):
				arena = n
		arena.start_fight()
		for i in 400:
			if arena.boss.dead or GameManager.jingle.playing:
				break
			arena.boss.take_damage(999, arena.boss.global_position)
			await get_tree().physics_frame
		for i in 400:
			if GameManager.jingle.playing:
				break
			await get_tree().physics_frame
		_check(GameManager.jingle.playing and GameManager.current_track == "", "nivel %d: jingle de victoria al vencer al jefe" % [lv + 1])
		# Que Sai no recoja el fragmento (cambiaría de escena).
		for f in arena.find_children("Fragment", "", true, false):
			f.free()
		# El audio va en tiempo real (con --fixed-fps el juego puede ir más rápido).
		var deadline := Time.get_ticks_msec() + 12000
		while GameManager.jingle.playing and Time.get_ticks_msec() < deadline:
			GameManager.reset_health()
			await get_tree().process_frame
		var until := Time.get_ticks_msec() + 2000
		while Time.get_ticks_msec() < until:
			GameManager.reset_health()
			await get_tree().process_frame
		print("info  pista=%s suena=%s vol=%.1f jingle=%s" % [GameManager.current_track.get_file(), GameManager.music.playing, GameManager.music.volume_db, GameManager.jingle.playing])
		_check(GameManager.current_track == want and GameManager.music.playing and GameManager.music.volume_db > -8.0, "nivel %d: después vuelve la música del nivel" % [lv + 1])
		level.free()
	print("RESULTADO: ", "OK" if fails == 0 else "FALLO")
	get_tree().quit(1 if fails else 0)


func _check(ok: bool, what: String) -> void:
	print(("OK    " if ok else "FALLO ") + what)
	if not ok:
		fails += 1
