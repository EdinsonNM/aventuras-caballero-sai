extends Node
## Nivel 5, Pradera Dorada: un bot la recorre entera (sin enemigos) usando la
## paja y los molinos, sin caerse, y al llegar al final viene el nivel 6.
## También prueba el rebote en la paja y al mensajero.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/meadow_test.tscn
## Con CAPTURAS=<carpeta> (y sin --headless) guarda imágenes de cada zona.

const LEVEL := "res://scenes/levels/level_05.tscn"
var level: Node2D
var sai: CharacterBody2D
var fails := 0
var shots := OS.get_environment("CAPTURAS")


func _ready() -> void:
	await get_tree().process_frame
	# Deja de ser la escena actual: el cambio de escena no borra la prueba.
	get_tree().current_scene = null
	if shots != "":
		await _photos()
		get_tree().quit()
		return
	_open()
	_check(GameManager.level_title() == "Nivel 5: Pradera Dorada", "es el nivel 5")
	await _messenger()
	await _hay()
	await _walk()
	print("meadow_test: %s" % ("OK" if fails == 0 else "%d FALLOS" % fails))
	get_tree().quit(fails)


func _open() -> void:
	if level:
		level.free()
	GameManager.checkpoint_position = null
	GameManager.level_flags.clear()
	GameManager.reset_health()
	level = load(LEVEL).instantiate()
	add_child(level)
	sai = level.get_node("sai")


func _messenger() -> void:
	var m: Node2D = level.get_node("Mensajero")
	sai.global_position = m.global_position + Vector2(-50, -9)
	await _frames(20)
	_check(m.talking and m.man._bubble.visible, "el mensajero saluda a Sai")


func _hay() -> void:
	var hay: Node2D = level.get_node("Pradera/Paja1")
	# Caminando por delante no rebota.
	sai.global_position = hay.global_position + Vector2(-30, -9)
	await _frames(10)
	Input.action_press("move_right")
	var top := INF
	for i in 40:
		await _frames(1)
		top = minf(top, sai.global_position.y - hay.global_position.y)
	Input.action_release("move_right")
	_check(top > -14.0, "caminando pasa por delante de la paja")
	# Cayendo encima, sí.
	sai.global_position = hay.global_position + Vector2(0, -50)
	sai.velocity = Vector2.ZERO
	top = INF
	for i in 80:
		await _frames(1)
		top = minf(top, sai.global_position.y - hay.global_position.y)
	_check(top < -112.0, "la paja lo lanza alto (%d px)" % -top)


## Avanza a la derecha: salta escalones y huecos, y en los molinos espera a
## que una tabla pase cerca, sube a ella y se baja al otro lado.
func _walk() -> void:
	_open()
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.queue_free()
	level.get_node("Casas").queue_free()
	level.get_node("killZone").queue_free()
	# El jefe tiene su propia prueba (giant_robot_test).
	level.get_node("ArenaRobot").queue_free()
	var exit: Node = level.get_node("FinDelNivel")
	exit.open()
	var best := sai.global_position.x
	var idle := 0
	var hold := 0
	var ridden := {}
	for frame in 60 * 240:
		if exit.reached:
			break
		if sai.global_position.y > 150.0:
			_check(false, "Sai cae en la columna %d" % int(best / 16))
			break
		idle += 1
		if sai.global_position.x > best + 1.0:
			best = sai.global_position.x
			idle = 0
		if idle > 60 * 25:
			_check(false, "Sai se atasca en la columna %d" % int(best / 16))
			break
		var go := 1.0
		var jump := false
		var mill := _mill_near()
		if mill and sai.is_on_floor():
			var on := _plank_under(mill)
			if on:
				ridden[mill.name] = true
				# Bajarse cuando la tabla ya va bajando por la derecha.
				var off: bool = on.global_position.x > mill.global_position.x + 30.0 and on.global_position.y > mill.global_position.y - 60.0
				go = 1.0 if off else clampf((on.global_position.x - sai.global_position.x) / 6.0, -1.0, 1.0)
				jump = off
			elif sai.global_position.x < mill.global_position.x:
				# En el borde: saltar cuando una tabla sube por la izquierda.
				go = 1.0 if not _gap(10.0) else 0.0
				jump = go == 0.0 and _plank_coming(mill)
				if jump:
					go = 1.0
		elif mill and sai.global_position.x < mill.global_position.x + 20.0 and sai.velocity.y > 0.0:
			var target := _closest_plank(mill)
			go = clampf((target.global_position.x - sai.global_position.x) / 6.0, -1.0, 1.0)
		elif not sai.is_on_floor() and sai.velocity.y > 0.0 and _hay_below():
			go = clampf((_hay_below().global_position.x - sai.global_position.x) / 6.0, -1.0, 1.0)
		elif sai.is_on_floor():
			jump = _gap(14.0) or sai.is_on_wall() or _hay_ahead()
		elif mill == null and _gap(6.0) and sai.velocity.y > 60.0:
			jump = true  # doble salto sobre el último hueco
		elif sai.is_on_wall() and sai.velocity.y > -20.0:
			jump = true
		_dir(go)
		if hold > 0:
			hold -= 1
			if hold == 0:
				Input.action_release("jump")
		elif jump:
			Input.action_press("jump")
			hold = 20
		await _frames(1)
	_dir(0.0)
	Input.action_release("jump")
	_check(exit.reached, "Sai llega al final de la pradera")
	_check(ridden.size() == 3, "cruza subido a los tres molinos (%s)" % str(ridden.keys()))
	_check(GameManager.fragments == 0, "la pradera no da fragmento")
	_check(not sai.sprite.flip_h and sai.auto_walk > 0.0, "entra caminando al pueblo")
	await _frames(120)
	var scene := get_tree().current_scene
	_check(scene != null and scene.scene_file_path.ends_with("level_06.tscn"), "después viene el nivel 6")
	var other: CharacterBody2D = scene.get_node("sai")
	_check(other.auto_walk > 0.0 or other.global_position.x > 60.0, "llega caminando al nivel 6")
	await _frames(90)
	_check(other.auto_walk == 0.0 and not scene.has_node("Fundido") and not GameManager.walking_in, "y ya lo maneja el jugador")


func _dir(d: float) -> void:
	for a in [["move_right", d], ["move_left", -d]]:
		if a[1] > 0.15:
			Input.action_press(a[0], a[1])
		else:
			Input.action_release(a[0])


func _gap(ahead: float) -> bool:
	var from := sai.global_position + Vector2(ahead, 0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 60), 1)
	var r := sai.get_world_2d().direct_space_state.intersect_ray(q)
	return r.is_empty() or r.collider is AnimatableBody2D


func _hay_ahead() -> bool:
	for h in get_tree().get_nodes_in_group("paja"):
		var d: float = h.global_position.x - sai.global_position.x
		if d > 20.0 and d < 34.0:
			return true
	return false


func _hay_below() -> Node2D:
	for h in get_tree().get_nodes_in_group("paja"):
		var d: Vector2 = sai.global_position - h.global_position
		if absf(d.x) < 34.0 and d.y < -20.0:
			return h
	return null


func _mill_near() -> Node2D:
	for m in get_tree().get_nodes_in_group("molinos"):
		var d: float = sai.global_position.x - m.global_position.x
		if d > -110.0 and d < 78.0:
			return m
	return null


func _plank_under(mill: Node2D) -> Node2D:
	for p in mill.planks:
		var d: Vector2 = sai.global_position - p.global_position
		if absf(d.x) < 25.0 and d.y > -14.0 and d.y < 0.0:
			return p
	return null


func _plank_coming(mill: Node2D) -> bool:
	for p in mill.planks:
		var d: Vector2 = p.global_position - mill.global_position
		if d.x < -20.0 and d.y > -26.0 and d.y < 2.0:
			return true
	return false


func _closest_plank(mill: Node2D) -> Node2D:
	var best: Node2D = mill.planks[0]
	for p in mill.planks:
		if p.global_position.distance_to(sai.global_position) < best.global_position.distance_to(sai.global_position):
			best = p
	return best


func _photos() -> void:
	for s in [["1_llegada", 9, 60], ["2_paja", 38, 26], ["3_molino", 97, 90], ["4_comerciante", 116, 60],
			["5_aldea", 160, 90], ["6_dos_molinos", 215, 120], ["7_acantilado", 256, 200], ["8_caballeros_oscuros", 278, 40], ["9_final", 376, 60], ["10_casas_en_llamas", 393, 60], ["11_arco_del_pueblo", 405, 60]]:
		_open()
		GameManager.play_music()
		var x: float = s[1] * 16.0 + 8.0
		var q := PhysicsRayQueryParameters2D.create(Vector2(x, -300), Vector2(x, 140), 1)
		await _frames(2)
		var r := sai.get_world_2d().direct_space_state.intersect_ray(q)
		sai.global_position = Vector2(x, r.position.y - 9.0)
		sai.invuln = 99.0
		if s[0] == "2_paja":
			sai.global_position.y -= 50.0
		level.get_node("sai/Camera2D").reset_smoothing()
		level.get_node("Ambiente").snap_to(x)
		await _frames(s[2])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shots.path_join(s[0] + ".png"))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok  " if ok else "  FALLO  ") + what)
	if not ok:
		fails += 1
