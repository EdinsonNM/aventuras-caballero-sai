extends Node
## Menú de pausa: F10 abre y cierra, el juego se congela de verdad (también
## los temporizadores), y funcionan reiniciar, música y salir al título.
##   godot --headless --path . res://tools/tests/pause_test.tscn
## Con una carpeta detrás de "--" (y sin --headless) guarda capturas.

var fails := 0
var shots := ""


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		shots = a[0]
	# Deja de ser la escena actual para sobrevivir a los cambios de escena.
	await get_tree().process_frame
	get_tree().current_scene = null
	# Si algo se queda colgado, el test termina igual.
	get_tree().create_timer(50.0).timeout.connect(func():
		print("RESULTADO: tiempo agotado")
		get_tree().quit(1))
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("RESULTADO: ", "OK" if fails == 0 else "%d fallos" % fails)
	get_tree().quit(fails)


func _run() -> void:
	var tree := get_tree()
	await _load(GameManager.LEVELS[0].scene)
	var sai: CharacterBody2D = tree.get_first_node_in_group("jugador")
	for i in 90:
		await tree.physics_frame
	var fired := [false]
	tree.create_timer(0.2, false).timeout.connect(func(): fired[0] = true)
	await _key(KEY_F10)
	var m := _menu()
	_check(m.visible and tree.paused, "F10 abre el menú y congela el juego")
	_check(m.resume_button.has_focus(), "el foco empieza en Continuar")
	await _shot("menu_pausa")
	Input.action_press("move_right")
	var x := sai.global_position.x
	await _wait(0.5)
	_check(sai.global_position.x == x and not fired[0], "nada avanza en pausa, ni los temporizadores")
	Input.action_release("move_right")
	await _key(KEY_F10)
	_check(not m.visible and not tree.paused, "F10 otra vez continúa")
	await _wait(0.4)
	_check(fired[0], "los temporizadores siguen al continuar")

	await _key(KEY_F10)
	await _key(KEY_ESCAPE)
	_check(not m.visible and not tree.paused, "Esc continúa")
	await _key(KEY_ESCAPE)
	_check(not m.visible and not tree.paused, "Esc no abre el menú")

	# Espacio también es saltar: elegir Continuar no debe hacer saltar a Sai.
	await _key(KEY_F10)
	await _key(KEY_SPACE)
	var jumped := false
	for i in 10:
		await tree.physics_frame
		jumped = jumped or sai.velocity.y < 0.0
	_check(not tree.paused and not jumped, "Continuar con Espacio no hace saltar a Sai")

	await _key(KEY_F10)
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	_check(m.music_button.has_focus(), "las flechas recorren el menú")
	await _key(KEY_ENTER)
	var bus := AudioServer.get_bus_index(GameManager.MUSIC_BUS)
	_check(AudioServer.is_bus_mute(bus) and m.music_button.text == "Música: No", "se apaga la música")
	await _key(KEY_ENTER)
	_check(not AudioServer.is_bus_mute(bus), "se vuelve a encender")

	# Reiniciar: pide confirmación y empieza el nivel de cero.
	GameManager.add_coin(12)
	GameManager.set_checkpoint(Vector2(500, 0))
	GameManager.mark_coin("x")
	GameManager.lives = 2
	await _key(KEY_UP)
	await _key(KEY_UP)
	await _key(KEY_ENTER)
	_check(m.confirm_box.visible and m.no_button.has_focus(), "reiniciar pide confirmación")
	await _shot("menu_pausa_confirmar")
	await _key(KEY_ESCAPE)
	_check(tree.paused and m.restart_button.has_focus(), "Esc en la pregunta vuelve al menú")
	await _key(KEY_ENTER)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(0.5)
	_check(not tree.paused and tree.current_scene.scene_file_path == GameManager.LEVELS[0].scene and _menu() != m, "el nivel se recarga sin quedar congelado")
	_check(GameManager.coins == 0 and GameManager.lives == 2 and GameManager.checkpoint_position == null and not GameManager.coin_taken("x"), "sin checkpoint ni monedas, y con las vidas que quedaban [monedas=%d vidas=%d checkpoint=%s marcas=%s]" % [GameManager.coins, GameManager.lives, GameManager.checkpoint_position, GameManager.level_flags])

	await _choose_levels()

	# Un cambio de nivel con la pausa abierta no deja el juego congelado.
	await _key(KEY_F10)
	await _load(GameManager.LEVELS[4].scene)
	_check(not tree.paused, "cambiar de nivel en pausa descongela")
	await _key(KEY_F10)
	_check(_menu().visible and _menu().note.text.contains("Castillo"), "funciona en el nivel 4")
	await _shot("menu_pausa_nivel_4")
	await _key(KEY_UP)
	if not _menu().quit_button.has_focus():
		_menu().quit_button.grab_focus()
	await _key(KEY_ENTER)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(0.5)
	_check(not tree.paused and tree.current_scene.scene_file_path == GameManager.TITLE_SCENE, "salir vuelve al título")
	await _key(KEY_F10)
	_check(not tree.paused, "en el título F10 no hace nada")
	await _shot("titulo")


## Elegir nivel: hacia delante, el actual y hacia atrás.
func _choose_levels() -> void:
	var tree := get_tree()
	var last := GameManager.LEVELS.size() - 1
	# Habilidades al llegar a cada nivel (además del dash) y fragmentos.
	var want := [
		[[], 0],
		[["high_jump"], 1],
		[["high_jump", "charged_attack"], 2],
		[["high_jump", "charged_attack", "wall_jump", "double_jump"], 3],
		[["high_jump", "charged_attack", "wall_jump", "double_jump"], 3],
		[["high_jump", "charged_attack", "wall_jump", "double_jump"], 4],
		[["high_jump", "charged_attack", "wall_jump", "double_jump"], 4],
		[["high_jump", "charged_attack", "wall_jump", "double_jump"], 4],
		[["high_jump", "charged_attack", "wall_jump", "double_jump"], 4],
	]
	_check(want.size() == last + 1, "la prueba cubre todos los niveles")
	for i: int in [1, 2, 3, 4, 5, 6, 7, 8, 8, 0]:
		var from := GameManager.current_level
		await _key(KEY_F10)
		var m := _menu()
		m.levels_button.grab_focus()
		await _key(KEY_ENTER)
		_check(m.levels_box.visible and m.level_buttons.size() == last + 1 and m.level_buttons[from].has_focus(), "la lista se abre en el nivel actual (%d)" % from)
		await _wait(0.1)
		_check(_on_screen(m, m.level_buttons[from]) and _on_screen(m, m.levels_box.get_child(-1)), "se ven el nivel actual y Volver")
		if i == 1:
			await _key(KEY_ESCAPE)
			_check(tree.paused and m.main_box.visible and m.levels_button.has_focus(), "Esc en la lista vuelve al menú")
			await _key(KEY_ENTER)
		if from == last:
			await _shot("menu_elegir_nivel")
		GameManager.add_coin(7)
		GameManager.set_checkpoint(Vector2(500, 0))
		GameManager.mark_coin("x")
		var way := KEY_DOWN if i > from else KEY_UP
		for k in absi(i - from):
			await _key(way)
		_check(m.level_buttons[i].has_focus(), "las flechas llegan a %s" % m.level_buttons[i].text)
		_check(_on_screen(m, m.level_buttons[i]), "y se ve en la lista")
		await _key(KEY_ENTER)
		await _wait(0.6)
		_check(not tree.paused and tree.current_scene.scene_file_path == GameManager.LEVELS[i].scene and GameManager.current_level == i, "empieza %s" % GameManager.level_title(i))
		_check(GameManager.current_track == GameManager.LEVELS[i].music, "suena su música")
		var got := []
		for a in GameManager.abilities:
			if GameManager.abilities[a] and a != "dash":
				got.append(a)
		got.sort()
		want[i][0].sort()
		_check(got == want[i][0] and GameManager.fragments == want[i][1], "con las habilidades y fragmentos de ese punto: %s, %d" % [got, GameManager.fragments])
		_check(GameManager.checkpoint_position == null and not GameManager.coin_taken("x") and GameManager.coins < 7, "desde el principio y sin las monedas de antes (%d)" % GameManager.coins)
		await _shot("nivel_elegido_%d" % i)


## Entero dentro de la pantalla y, si está en la lista, dentro de su hueco.
func _on_screen(m: CanvasLayer, b: Control) -> bool:
	var r := b.get_global_rect()
	if m.levels_scroll.is_ancestor_of(b) and not m.levels_scroll.get_global_rect().grow(1.0).encloses(r):
		return false
	return get_viewport().get_visible_rect().encloses(r)


func _menu() -> CanvasLayer:
	for c in get_tree().current_scene.find_children("*", "CanvasLayer", true, false):
		if c.get_script() == preload("res://scripts/ui/pause_menu.gd"):
			return c
	return null


func _load(path: String) -> void:
	get_tree().change_scene_to_file(path)
	await _wait(0.5)


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		for i in 3:
			await get_tree().process_frame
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
