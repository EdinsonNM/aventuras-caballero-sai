extends Node
## Prueba de los cuartos secretos: en cada nivel, y solo con las habilidades
## que Sai tiene ahí, un bot rompe la entrada con la espada, recoge todo lo de
## dentro y vuelve a salir. También comprueba que la tapa oculta el cuarto,
## que andar, atacar o lanzar la onda por encima no abre los del suelo y que
## un cuarto descubierto sigue abierto al reaparecer.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/secret_rooms_test.tscn -- [2|3|4]
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes.

const Rooms := preload("res://tools/secret_rooms.gd")
const KEYS := ["move_left", "move_right", "jump", "attack", "dash"]

var level: Node2D
var sai: CharacterBody2D
var fails := 0
var _hops := 0
var shots := OS.get_environment("CAPTURAS")


func _ready() -> void:
	var only := OS.get_cmdline_user_args()
	for path in Rooms.ROOMS:
		var n := int(path.get_basename().right(1))
		if only.size() > 0 and int(only[0]) != n:
			continue
		for r in Rooms.ROOMS[path]:
			await _load(path, true)
			await _try_room(r, n)
			await _load(path, false)
			var room := _room(r)
			_check(room.found and room.get_node("Entrada").get_child_count() == 0 and not room.get_node("Tapa").visible, "sigue abierto al reaparecer")
	print("secret_rooms_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
	get_tree().quit(fails)


func _load(path: String, fresh: bool) -> void:
	for k in KEYS:
		Input.action_release(k)
	if level:
		level.queue_free()
		await get_tree().process_frame
	GameManager.current_level = GameManager.LEVELS.find_custom(func(l): return l.scene == path)
	GameManager.checkpoint_position = null
	GameManager.reset_health()
	if fresh:
		GameManager.level_flags.clear()
		for a in GameManager.abilities:
			GameManager.abilities[a] = false
	level = load(path).instantiate()
	add_child(level)
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.queue_free()
	sai = level.get_node("sai")
	await _frames(3)


func _room(r: Dictionary) -> Node2D:
	return level.get_node("CuartosSecretos/" + r.name)


func _try_room(r: Dictionary, n: int) -> void:
	print("Nivel %d, %s" % [n, r.name])
	var room := _room(r)
	var content := room.get_node("Contenido")
	var total := content.get_child_count()
	var blocks := room.get_node("Entrada")
	var e: Array = r.entry
	var floor_entry: bool = r.get("in_floor", false)
	_check(not room.found and room.get_node("Tapa").visible, "empieza oculto")
	var outside: float
	if floor_entry:
		# Se llega por el lado contrario al de la puerta más cercana.
		var side := 1.0 if r.step[0] == e[0] else -1.0
		outside = e[2] * 16.0 + side * 56.0
		await _place(Vector2(outside, e[1] * 16.0 - 8.0))
		# Pasar por encima, atacar en el suelo y lanzar la onda no lo abre.
		await _walk_to(e[2] * 16.0 - side * 32.0)
		await _walk_to(e[2] * 16.0)
		for i in 4:
			await _tap("attack", 2, 10)
		await _walk_to(outside)
		await _walk_to(outside + 8.0)
		if GameManager.has_ability("charged_attack"):
			await _tap("attack", 55, 60)
		_check(not room.found and blocks.get_child_count() == 2, "no se abre por accidente")
		await _walk_to(e[0] * 16.0 + 12.0)
		await _shot(n, r.name, "1_oculto")
		for i in 6:
			if room.found:
				break
			await _tap("jump", 6, 0)
			for k in 60:
				await get_tree().physics_frame
				if sai.velocity.y > 60.0:
					break
			await _tap("attack", 2, 30)
	elif e[0] == 223:
		outside = 221 * 16.0 + 8.0
		await _place(Vector2(outside, -9.0))
		await _climb(e[3] * 16.0 + 6.0)
		await _shot(n, r.name, "1_oculto")
		for i in 8:
			if room.found:
				break
			_dir(1)
			await _tap("attack", 2, 14)
	else:
		outside = (e[0] - 2) * 16.0 + 8.0
		await _place(Vector2(outside, (e[3] + 1) * 16.0 - 8.0))
		await _walk_to(e[0] * 16.0 - 8.0)
		await _shot(n, r.name, "1_oculto")
		_dir(1)
		for i in 6:
			if blocks.get_child_count() == 0:
				break
			await _tap("attack", 2, 12)
	_check(room.found, "la espada abre la entrada")
	await _frames(40)
	await _shot(n, r.name, "2_descubierto")
	# Recorrer el cuarto de punta a punta recogiendo todo.
	var o: Array = r.open[-1]
	var far_left: float = o[0] * 16.0 + 10.0
	var far_right: float = (o[2] + 1) * 16.0 - 10.0
	GameManager.health = 1
	GameManager.shield = 0
	var turn := 0
	while turn < 8 and _left(content) > 0:
		await _walk_to(far_right if turn % 2 == 0 else far_left, turn > 1)
		if turn == 0:
			await _shot(n, r.name, "3_dentro")
		turn += 1
	await _frames(40)
	_check(_left(content) == 0, "recoge las %d cosas (faltan %d)" % [total, _left(content)])
	for i in content.get_children():
		if not (i.is_queued_for_deletion() or i.get("taken") or i.get("collected")):
			print("    queda ", i.name, " en ", i.global_position / 16.0)
	# Volver a salir.
	if floor_entry:
		var step: Array = r.step
		await _walk_to(step[0] * 16.0 + 8.0)
		_check(absf(sai.global_position.x - (step[0] * 16.0 + 8.0)) < 8.0, "sube al escalón")
		await _tap("jump", 20, 0)
		await _walk_to((e[2] + 3) * 16.0 + 8.0, true)
		await _frames(30)
		_check(sai.is_on_floor() and sai.global_position.y < e[1] * 16.0, "sale por donde entró")
	else:
		await _walk_to(outside)
		_check(sai.global_position.x < e[0] * 16.0, "sale por donde entró")
	for k in KEYS:
		Input.action_release(k)


func _left(content: Node) -> int:
	var c := 0
	for i in content.get_children():
		if i.is_queued_for_deletion() or i.get("taken") or i.get("collected"):
			continue
		c += 1
	return c


func _place(p: Vector2) -> void:
	sai.global_position = p
	sai.velocity = Vector2.ZERO
	await _frames(20)


## Camina hasta x; si algo lo frena (un escalón), salta. Con hop, salta a ratos.
func _walk_to(x: float, hop := false) -> void:
	var stuck := 0
	var hold := 0
	for i in 600:
		var d := x - sai.global_position.x
		if absf(d) < 2.0:
			break
		_dir(d)
		var px := sai.global_position.x
		await get_tree().physics_frame
		stuck = stuck + 1 if absf(sai.global_position.x - px) < 0.2 else 0
		hold -= 1
		if hold == 0:
			Input.action_release("jump")
		elif hold < 0:
			if sai.is_on_floor() and (stuck > 6 or (hop and i % 40 == 5 + 7 * (_hops % 5))):
				Input.action_press("jump")
				hold = 24
				stuck = 0
	_hops += 1
	_dir(0)
	Input.action_release("jump")
	await _frames(20)


## Sube el pozo de la torre con saltos de pared hasta quedar pegado a la
## pared derecha a la altura y.
func _climb(y: float) -> void:
	var dir := 1.0
	await _tap("jump", 14, 0)
	for i in 1200:
		var slide: bool = sai.wall_slide
		if sai.wall_lock > 0.0:
			dir = signf(sai.velocity.x)
		if slide and sai.wall_dir > 0.0 and absf(sai.global_position.y - y) < 14.0:
			break
		_dir(sai.wall_dir if slide else dir)
		if slide and sai.global_position.y > y - 14.0 and not Input.is_action_pressed("jump"):
			Input.action_press("jump")
		else:
			Input.action_release("jump")
		await get_tree().physics_frame
	Input.action_release("jump")
	_check(absf(sai.global_position.y - y) < 20.0, "llega a la altura de la entrada con salto de pared")


func _dir(d: float) -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")
	if d != 0.0:
		Input.action_press("move_right" if d > 0.0 else "move_left")


func _tap(key: String, hold: int, after: int) -> void:
	Input.action_press(key)
	await _frames(hold)
	Input.action_release(key)
	await _frames(after)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(n: int, room: String, what: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	var dir := "%s/level_%02d" % [shots, n]
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().get_texture().get_image().save_png("%s/secreto_%s_%s.png" % [dir, room.trim_prefix("Cuarto").to_lower(), what])


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FALLO ") + what + ("" if ok else "  (Sai en %s)" % (sai.global_position / 16.0)))
	if not ok:
		fails += 1
