extends Node
## Prueba del jefe de las Cuevas Púrpura y del salto de pared:
## - al entrar al santuario se cierra el muro y despierta el Gólem Guardián;
## - hace llover cristales, golpea si Sai está cerca y embiste (fase 2+);
##   al chocar contra la pared queda aturdido y recibe el doble de daño;
## - fases 2 y 3 a 2/3 y 1/3 de vida; en la 3 llama bichos de cristal;
## - al vencerlo aparece el fragmento 3, que da el salto de pared;
## - salto de pared: solo con la habilidad, desliza lento y salta hacia fuera.
##   godot --headless --fixed-fps 60 --path . res://tools/tests/guardian_test.tscn

var level: Node2D
var fails := 0


func _ready() -> void:
	GameManager.current_level = 2
	GameManager.level_flags.clear()
	GameManager.checkpoint_position = null
	GameManager.lives = 99
	GameManager.abilities["wall_jump"] = false
	level = load("res://scenes/levels/level_03.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	_check(GameManager.has_ability("charged_attack"), "el nivel 3 da el ataque cargado")
	var sai: CharacterBody2D = level.get_node("sai")
	var arena: Node2D = level.get_node("Santuario")
	var boss: CharacterBody2D = arena.get_node("GolemGuardian")
	var wall: StaticBody2D = arena.get_node("Muro")
	var res := {"shards": 0, "hits": 0}
	GameManager.health_changed.connect(func(v, _m): if v < GameManager.MAX_HEALTH: res.hits += 1)

	sai.global_position = arena.global_position + Vector2(90, -12)
	await _frames(40)
	_check(arena.started, "se activa la pelea al entrar al santuario")
	_check(not wall.get_node("CollisionShape2D").disabled, "se cierra el muro a la espalda")
	_check(arena.bar_layer.visible and arena.bar_label.text.contains("Gólem"), "barra de vida del Gólem Guardián")
	var dlg := get_tree().get_first_node_in_group("dialogo_jefe")
	_check(dlg != null and dlg.is_talking() and "Morgrath" in dlg.current_text(), "el Gólem habla al empezar la pelea")
	var snd := 0
	for n in get_tree().current_scene.get_children():
		if n is AudioStreamPlayer and n.playing:
			snd += 1
	_check(snd > 0, "suena su rugido")
	while boss.mode == boss.ROAR:
		await get_tree().physics_frame
	# (el terremoto es al azar: se espera hasta que llueva al menos una vez)
	var raining := -1
	for i in 1200:
		_heal()
		res.shards = maxi(res.shards, _count_shards())
		if res.shards > 0 and raining < 0:
			raining = i
		if raining >= 0 and i - raining > 90:
			break
		await get_tree().physics_frame
	_check(res.shards > 0, "hace llover cristales (%d a la vez)" % res.shards)
	_check(res.hits > 0, "los cristales hacen daño a Sai (%d golpes)" % res.hits)
	# Cerca: golpe al suelo.
	var slammed := false
	for i in 300:
		_heal()
		sai.global_position = boss.global_position + Vector2(-50, -12)
		if boss.mode == boss.SLAM:
			slammed = true
			break
		await get_tree().physics_frame
	_check(slammed, "golpea el suelo si Sai está cerca")
	# Terremoto: aviso en el suelo y ondas de cristal que hay que saltar.
	sai.global_position = arena.global_position + Vector2(120, -12)
	await _frames(5)
	var warned := false
	var waves := 0
	boss._quake_windup()
	for i in 60:
		if boss.warn and boss.warn.visible:
			warned = true
		await get_tree().physics_frame
	_check(warned, "antes del terremoto el suelo brilla para avisar")
	for i in 30:
		waves = maxi(waves, get_tree().get_nodes_in_group("ondas_choque").size())
		await get_tree().physics_frame
	_check(waves >= 2, "el terremoto lanza ondas de cristal por el suelo (%d)" % waves)
	# Quieto en el suelo: le hacen daño.
	GameManager.reset_health()
	sai.invuln = 0.0
	var h0 := GameManager.health
	for i in 150:
		await get_tree().physics_frame
	_check(GameManager.health < h0, "si Sai se queda en el suelo la onda le hace daño")
	# Saltando a tiempo: la esquiva.
	for i in 200:
		_heal()
		await get_tree().physics_frame
		if boss.mode == boss.IDLE:
			break
	GameManager.reset_health()
	sai.invuln = 0.0
	sai.global_position = arena.global_position + Vector2(120, -12)
	await _frames(20)
	h0 = GameManager.health
	boss._quake_windup()
	var jumped := 0
	for i in 200:
		for w in get_tree().get_nodes_in_group("ondas_choque"):
			var d: float = (w.global_position.x - sai.global_position.x) * -w.dir
			if d > 10.0 and d < 26.0 and sai.is_on_floor() and not w.done:
				Input.action_press("jump")
				jumped += 1
		if not sai.is_on_floor():
			pass
		elif Input.is_action_pressed("jump"):
			pass
		await get_tree().physics_frame
		if sai.velocity.y > 0.0:
			Input.action_release("jump")
	Input.action_release("jump")
	_check(jumped > 0 and GameManager.health == h0, "con un salto simple se esquiva la onda")
	# Fase 2.
	sai.global_position = arena.global_position + Vector2(120, -12)
	boss.take_damage(boss.hp - boss.max_hp * 2 / 3 + 1, sai.global_position)
	await _frames(10)
	_check(boss.phase == 2, "a 2/3 de vida pasa a la fase 2")
	# Embestida contra la pared -> aturdido.
	var charged := false
	var stunned := false
	for i in 900:
		_heal()
		if boss.mode == boss.CHARGE:
			charged = true
		if boss.mode == boss.STUN:
			stunned = true
			break
		await get_tree().physics_frame
	_check(charged, "en la fase 2 embiste")
	_check(stunned, "al chocar con la pared queda aturdido")
	if stunned:
		var hp0: int = boss.hp
		boss.take_damage(1, boss.global_position + Vector2(-20, 0))
		_check(hp0 - boss.hp == 2, "aturdido recibe el doble de daño (%d)" % (hp0 - boss.hp))
	# Fase 3.
	boss.take_damage(boss.hp - boss.max_hp / 3 + 1, sai.global_position)
	await _frames(120)
	_check(boss.phase == 3, "a 1/3 de vida pasa a la fase 3")
	var bugs := get_tree().get_nodes_in_group("enemigos").filter(func(e): return str(e.get_script().resource_path).ends_with("crystal_bug.gd") and e.global_position.distance_to(boss.global_position) < 400)
	_check(bugs.size() >= 2, "en la fase 3 llama bichos de cristal (%d)" % bugs.size())
	# Derrota.
	boss.take_damage(999, sai.global_position)
	await _frames(240)
	_check(boss.dead, "el Gólem Guardián cae")
	_check(arena.get_node_or_null("Fragment") != null, "aparece el fragmento 3")
	_check(wall.get_node("CollisionShape2D").disabled, "se abre el muro")
	_check(GameManager.LEVELS.size() >= 3 and GameManager.LEVELS[2].ability == "wall_jump", "el fragmento 3 da el salto de pared")
	_check(GameManager.STORIES.has("after_level_03") and GameManager.STORIES["after_level_03"].size() >= 3, "historia después del nivel 3")
	for page in GameManager.STORIES.get("after_level_03", []):
		if page.has("image"):
			_check(ResourceLoader.exists(page.image), "ilustración %s" % page.image.get_file())
	level.queue_free()
	await _frames(2)

	# ===== Salto de pared en una sala de prueba =====
	var room := Node2D.new()
	add_child(room)
	_box(room, Vector2(0, 100), Vector2(400, 20))   # suelo
	_box(room, Vector2(150, -100), Vector2(20, 400))  # pared derecha
	var sai2: CharacterBody2D = load("res://scenes/sai.tscn").instantiate()
	room.add_child(sai2)
	await _frames(2)
	for with_ability in [false, true]:
		GameManager.abilities["wall_jump"] = with_ability
		sai2.global_position = Vector2(128, -60)
		sai2.velocity = Vector2.ZERO
		Input.action_press("move_right")
		var slid := false
		var min_fall := 999.0
		for i in 40:
			await get_tree().physics_frame
			if sai2.wall_slide:
				slid = true
				min_fall = minf(min_fall, sai2.velocity.y)
		var fall_v := sai2.velocity.y
		Input.action_press("jump")
		await _frames(3)
		Input.action_release("jump")
		var vx := sai2.velocity.x
		var vy := sai2.velocity.y
		Input.action_release("move_right")
		if with_ability:
			_check(slid and fall_v <= 56.0, "con el fragmento 3 se desliza lento por la pared (%.0f)" % fall_v)
			_check(vx < -100.0 and vy < -150.0, "y salta hacia fuera de la pared (vx=%.0f vy=%.0f)" % [vx, vy])
		else:
			_check(not slid, "sin el fragmento 3 no se agarra a la pared")
		await _frames(60)
	print("RESULTADO: ", "OK" if fails == 0 else "%d fallos" % fails)
	get_tree().quit(0 if fails == 0 else 1)


func _box(parent: Node, pos: Vector2, size: Vector2) -> void:
	var b := StaticBody2D.new()
	b.collision_layer = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	b.add_child(cs)
	b.position = pos
	parent.add_child(b)


func _heal() -> void:
	if GameManager.health < GameManager.MAX_HEALTH:
		GameManager.reset_health()


func _count_shards() -> int:
	var n := 0
	for c in level.get_node("Santuario").get_children():
		if c.get_script() and str(c.get_script().resource_path).ends_with("crystal_shard.gd"):
			n += 1
	return n


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print(("OK    " if ok else "FALLO ") + what)
	if not ok:
		fails += 1
