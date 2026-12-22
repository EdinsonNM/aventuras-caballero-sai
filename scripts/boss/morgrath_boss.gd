extends CharacterBody2D
## Morgrath el Nigromante, jefe final (salón del trono del castillo).
## Fase 1: lanza orbes verdes (se rompen con la espada; la onda de luz los
##   devuelve), se teletransporta en humo e invoca esqueletos.
## Fase 2 (2/3 de vida): usa el poder del cuarto fragmento: rayos que avisan
##   en el suelo e "inundación oscura" que cubre el suelo; hay que subirse a
##   las plataformas flotantes con doble salto o salto de pared.
## Fase 3 (1/3 de vida): se transforma en su forma final, más grande y rápida.
##   Un escudo oscuro para la espada: solo sus propios orbes, devueltos con la
##   onda de luz, lo rompen y lo dejan aturdido para atacarle.

signal hp_changed(hp: int, max_hp: int)
signal phase_changed(phase: int)
signal defeated

const SHEET_A := preload("res://assets/sprites/boss/morgrath_a.png")
const SHEET_B := preload("res://assets/sprites/boss/morgrath_b.png")
const ORB := preload("res://scripts/props/magic_orb.gd")
const BOLT := preload("res://scripts/castle/lightning_strike.gd")
const SKELETON := preload("res://scenes/enemies/skeleton.tscn")
const V := preload("res://scripts/boss/boss_voice.gd")
const SND := "res://assets/sounds/castle/"
const WHO := "Morgrath"
const COLOR := Color(0.65, 1.0, 0.5)
const TAUNTS := ["¡Mis orbes te encontrarán!", "¿Crees que puedes vencerme?", "¡Tu luz se apagará!", "¡Levantaos, siervos!", "Lumen será mío para siempre."]

@export var max_hp := 45
@export var arena_left := 0.0
@export var arena_right := 0.0
@export var floor_y := 0.0
@export var ceiling_y := -200.0

enum { SLEEP, IDLE, CAST, ORBS, TP_OUT, TP_IN, SUMMON, BOLTS, FLOOD_WARN, FLOOD, SWIPE_WINDUP, SWIPE, STUN, ROAR, DEAD }
var mode := SLEEP
var hp := 45
var phase := 1
var timer := 0.0
var dead := false
var facing := -1.0
var orbs_left := 0
var orb_timer := 0.0
var shielded := false
var hint_given := false
var taunt_cd := 5.0
var hurt_cd := 0.0
var last_attack := ""
var swipe_dir := -1.0

var sprite: AnimatedSprite2D
var hitbox: Area2D
var shape: CollisionShape2D
var aura: Node2D
var flood: Area2D
var platforms: Array = []


func _ready() -> void:
	add_to_group("jefes")
	hp = max_hp
	collision_layer = 4
	collision_mask = 0
	shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(26, 50)
	shape.shape = r
	shape.position = Vector2(0, -25)
	add_child(shape)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = _frames()
	add_child(sprite)
	hitbox = Area2D.new()
	hitbox.collision_layer = 0
	hitbox.collision_mask = 2
	var hs := CollisionShape2D.new()
	var hr := RectangleShape2D.new()
	hr.size = Vector2(22, 44)
	hs.shape = hr
	hs.position = Vector2(0, -22)
	hitbox.add_child(hs)
	add_child(hitbox)
	aura = Node2D.new()
	aura.set_script(preload("res://scripts/boss/morgrath_shield.gd"))
	aura.visible = false
	add_child(aura)
	if arena_left == 0.0 and arena_right == 0.0:
		arena_left = global_position.x - 320.0
		arena_right = global_position.x + 30.0
	if floor_y == 0.0:
		floor_y = global_position.y
	_play("idle")


func _frames() -> SpriteFrames:
	var f := SpriteFrames.new()
	f.remove_animation("default")
	var a := Vector2i(SHEET_A.get_width() / 4, SHEET_A.get_height())
	var b := Vector2i(SHEET_B.get_width() / 4, SHEET_B.get_height())
	_add(f, "idle", SHEET_A, a, [0], 1.0, true)
	_add(f, "cast", SHEET_A, a, [1], 1.0, false)
	_add(f, "summon", SHEET_A, a, [2], 1.0, false)
	_add(f, "hurt", SHEET_A, a, [3], 1.0, false)
	_add(f, "idle2", SHEET_B, b, [0], 1.0, true)
	_add(f, "cast2", SHEET_B, b, [1], 1.0, false)
	_add(f, "swipe2", SHEET_B, b, [2], 1.0, false)
	_add(f, "hurt2", SHEET_B, b, [3], 1.0, false)
	return f


func _add(f: SpriteFrames, anim: String, tex: Texture2D, cell: Vector2i, cols: Array, fps: float, loop: bool) -> void:
	f.add_animation(anim)
	f.set_animation_speed(anim, fps)
	f.set_animation_loop(anim, loop)
	for c in cols:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(c * cell.x, 0, cell.x, cell.y)
		f.add_frame(anim, at)


## Animación con los pies en el origen; en la fase 3 usa la forma final.
func _play(anim: String) -> void:
	var name := anim
	if phase == 3 and not anim.ends_with("2"):
		name = {"idle": "idle2", "cast": "cast2", "summon": "cast2", "hurt": "hurt2"}.get(anim, "idle2")
	if sprite.animation != name:
		sprite.play(name)
	var tex := sprite.sprite_frames.get_frame_texture(name, 0)
	sprite.position = Vector2(0, -tex.get_height() / 2.0 + (6.0 if phase == 3 else 1.0))
	sprite.flip_h = facing > 0.0


func _taunt(line := "") -> void:
	if taunt_cd <= 0.0 and (line != "" or randf() < 0.45):
		taunt_cd = 7.0
		V.say(self, WHO, line if line != "" else TAUNTS.pick_random(), COLOR, 1.6, false)


func _snd(file: String, db := -4.0, pitch := 1.0) -> void:
	V.sfx(self, SND + file + ".wav", db, pitch)


func awaken() -> void:
	if mode != SLEEP:
		return
	mode = ROAR
	timer = 3.0
	_play("cast")
	_snd("morgrath_risa", -2.0)
	Fx.puff(get_parent(), position + Vector2(0, -30), Color(0.5, 1.0, 0.4))
	V.say(self, WHO, "Así que tú eres el caballero que reúne los fragmentos... Bienvenido a mi castillo, Sai.", COLOR, 2.4)


func _physics_process(delta: float) -> void:
	taunt_cd -= delta
	hurt_cd -= delta
	if mode == SLEEP or mode == DEAD:
		return
	timer -= delta
	var p := _player()
	if p and mode in [IDLE, CAST, SUMMON, BOLTS, FLOOD_WARN, FLOOD]:
		facing = 1.0 if p.global_position.x > global_position.x else -1.0
		sprite.flip_h = facing > 0.0
	# Flota suave (fase 3 más).
	sprite.offset.y = sin(Time.get_ticks_msec() / 300.0) * (2.0 if phase == 3 else 1.0)
	_tick_orbs(delta)
	match mode:
		ROAR:
			if timer <= 0.0:
				mode = IDLE
				timer = 0.8
				_play("idle")
		IDLE:
			if timer <= 0.0:
				_choose()
		CAST:
			if timer <= 0.0:
				mode = IDLE
				timer = 1.4 - phase * 0.25
				_play("idle")
		TP_OUT:
			if timer <= 0.0:
				_reappear()
		TP_IN:
			if timer <= 0.0:
				mode = IDLE
				timer = 0.5
		SUMMON:
			if timer <= 0.0:
				mode = IDLE
				timer = 1.2
				_play("idle")
		BOLTS:
			if timer <= 0.0:
				mode = IDLE
				timer = 1.0
				_play("idle")
		FLOOD_WARN:
			if timer <= 0.0:
				mode = FLOOD
				timer = 2.8
				_flood_on(true)
		FLOOD:
			_flood_hurt()
			if timer <= 0.0:
				_flood_on(false)
				mode = IDLE
				timer = 1.0
				_play("idle")
		SWIPE_WINDUP:
			if timer <= 0.0:
				mode = SWIPE
				timer = 1.2
				_play("swipe2")
				_snd("picado", -2.0, 0.6)
		SWIPE:
			position.x += swipe_dir * 200.0 * delta
			if position.x < arena_left + 20.0 or position.x > arena_right - 20.0 or timer <= 0.0:
				position.x = clampf(position.x, arena_left + 20.0, arena_right - 20.0)
				mode = IDLE
				timer = 0.9
				_play("idle")
				Fx.shake(3.0, 0.2)
		STUN:
			if timer <= 0.0:
				shielded = true
				aura.visible = true
				mode = IDLE
				timer = 0.5
				_play("idle")
	_contact()


func _choose() -> void:
	var p := _player()
	if p == null:
		timer = 0.5
		return
	var options := ["orbs", "orbs", "teleport", "summon"]
	if phase >= 2:
		options = ["orbs", "bolts", "bolts", "flood", "teleport"]
	if phase == 3:
		options = ["orbs", "orbs", "bolts", "swipe", "teleport", "flood"]
	options.erase(last_attack)  # no repite el mismo ataque dos veces seguidas
	_choose_named(options.pick_random())


## Hace un ataque concreto ("orbs", "teleport", "summon", "bolts", "flood", "swipe").
func _choose_named(pick: String) -> void:
	var p := _player()
	if p == null:
		return
	last_attack = pick
	match pick:
		"orbs":
			mode = CAST
			orbs_left = 3 if phase == 1 else (4 if phase == 2 else 5)
			orb_timer = 0.35
			timer = orbs_left * (0.42 if phase < 3 else 0.32) + 0.4
			_play("cast")
			_snd("morgrath_orbe", -5.0)
			_taunt()
		"teleport":
			_teleport()
		"summon":
			if get_tree().get_nodes_in_group("esbirros").size() >= 3:
				last_attack = ""
				timer = 0.2
				return
			mode = SUMMON
			timer = 1.4
			_play("summon")
			_snd("morgrath_invoca", -3.0)
			_taunt("¡Levantaos, siervos!")
			for k in 2:
				var x := clampf(p.global_position.x + (k * 2 - 1) * 50.0, arena_left + 20.0, arena_right - 20.0)
				get_tree().create_timer(0.5 + k * 0.3, false).timeout.connect(_summon_skeleton.bind(x))
		"bolts":
			mode = BOLTS
			timer = 1.6
			_play("cast")
			_snd("morgrath_rayo", -5.0, 0.8)
			var xs := [p.global_position.x]
			for k in (2 if phase == 2 else 3):
				xs.append(randf_range(arena_left + 16.0, arena_right - 16.0))
			for x in xs:
				_bolt(clampf(x, arena_left + 10.0, arena_right - 10.0))
			_taunt()
		"flood":
			mode = FLOOD_WARN
			timer = 1.4
			_play("cast")
			_snd("morgrath_invoca", -3.0, 0.7)
			_taunt("¡El suelo es mío! ¡Sube si puedes!")
			_flood_warn()
		"swipe":
			mode = SWIPE_WINDUP
			timer = 0.7
			swipe_dir = signf(p.global_position.x - global_position.x)
			if swipe_dir == 0.0:
				swipe_dir = -1.0
			facing = swipe_dir
			_play("cast")
			_taunt("¡Te haré pedazos!")


func _tick_orbs(delta: float) -> void:
	if orbs_left <= 0:
		return
	orb_timer -= delta
	if orb_timer > 0.0:
		return
	orb_timer = 0.42 if phase < 3 else 0.32
	orbs_left -= 1
	var p := _player()
	if p == null:
		return
	var o := Area2D.new()
	o.set_script(ORB)
	o.speed = 95.0 if phase == 1 else (110.0 if phase == 2 else 125.0)
	o.radius = 4.0 if phase < 3 else 6.0
	o.color = Color(0.5, 1.0, 0.4) if phase < 3 else Color(0.75, 0.4, 1.0)
	get_parent().add_child(o)
	o.global_position = global_position + Vector2(facing * 16.0, -34.0 if phase < 3 else -50.0)
	var aim := p.global_position + Vector2(0, -8) - o.global_position
	o.launch(aim.rotated(randf_range(-0.12, 0.12)))
	_snd("hechizo", -10.0, 1.3)


func _teleport() -> void:
	mode = TP_OUT
	timer = 0.5
	_snd("teletransporte", -3.0)
	Fx.puff(get_parent(), position + Vector2(0, -30), Color(0.6, 0.3, 0.9))
	var t := create_tween()
	t.tween_property(sprite, "modulate:a", 0.0, 0.4)
	shape.set_deferred("disabled", true)
	hitbox.set_deferred("monitoring", false)


func _reappear() -> void:
	var p := _player()
	var x := randf_range(arena_left + 30.0, arena_right - 30.0)
	if p:
		# Lejos de Sai, para que no aparezca encima.
		for i in 12:
			x = randf_range(arena_left + 30.0, arena_right - 30.0)
			if absf(x - p.global_position.x) > 90.0 and absf(x - global_position.x) > 60.0:
				break
	position.x = x - get_parent().global_position.x if get_parent() is Node2D else x
	mode = TP_IN
	timer = 0.4
	Fx.puff(get_parent(), position + Vector2(0, -30), Color(0.6, 0.3, 0.9))
	var t := create_tween()
	t.tween_property(sprite, "modulate:a", 1.0, 0.3)
	shape.set_deferred("disabled", false)
	hitbox.set_deferred("monitoring", true)


func _summon_skeleton(x: float) -> void:
	if dead:
		return
	var s: Node2D = SKELETON.instantiate()
	s.add_to_group("esbirros")
	get_parent().add_child(s)
	s.global_position = Vector2(x, floor_y)
	s.set("start_direction", -1 if x > global_position.x else 1)
	Fx.puff(get_parent(), s.position + Vector2(0, -6), Color(0.5, 1.0, 0.4))
	Fx.dust(get_parent(), s.position, 8)


func _bolt(x: float) -> void:
	var b := Area2D.new()
	b.set_script(BOLT)
	b.period = 1.25
	b.offset = 0.0
	b.warn_time = 1.0
	b.height = floor_y - ceiling_y
	get_parent().add_child(b)
	b.global_position = Vector2(x, floor_y)
	get_tree().create_timer(1.5, false).timeout.connect(b.queue_free)


# ====== FASE 2: plataformas e inundación oscura ======

func _make_platforms() -> void:
	var w := arena_right - arena_left
	var spots := [[0.2, 56.0], [0.5, 66.0], [0.8, 56.0]]
	for s in spots:
		var pl := StaticBody2D.new()
		pl.add_to_group("plataformas_jefe")
		pl.collision_layer = 1
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(48, 8)
		cs.shape = r
		cs.position = Vector2(0, 4)
		cs.one_way_collision = true
		pl.add_child(cs)
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([Vector2(-24, 0), Vector2(24, 0), Vector2(20, 8), Vector2(-20, 8)])
		poly.color = Color("4a2a66")
		pl.add_child(poly)
		var top := Polygon2D.new()
		top.polygon = PackedVector2Array([Vector2(-24, 0), Vector2(24, 0), Vector2(24, 2), Vector2(-24, 2)])
		top.color = Color(0.75, 1.0, 0.55)
		pl.add_child(top)
		get_parent().add_child(pl)
		pl.global_position = Vector2(arena_left + w * s[0], floor_y - s[1])
		pl.modulate.a = 0.0
		pl.create_tween().tween_property(pl, "modulate:a", 1.0, 0.6)
		Fx.puff(get_parent(), pl.position, Color(0.6, 1.0, 0.5))
		platforms.append(pl)
	flood = Area2D.new()
	flood.collision_layer = 0
	flood.collision_mask = 2
	var fcs := CollisionShape2D.new()
	var fr := RectangleShape2D.new()
	fr.size = Vector2(w + 40, 16)
	fcs.shape = fr
	flood.add_child(fcs)
	flood.set_script(preload("res://scripts/boss/dark_flood.gd"))
	flood.width = w + 40
	get_parent().add_child(flood)
	flood.global_position = Vector2(arena_left + w / 2.0, floor_y - 8.0)
	flood.set_state(0)


func _flood_warn() -> void:
	if flood:
		flood.set_state(1)


func _flood_on(v: bool) -> void:
	if flood:
		flood.set_state(2 if v else 0)
	if v:
		_snd("llamarada", -6.0, 0.5)
		Fx.shake(2.0, 0.4)


func _flood_hurt() -> void:
	if flood == null:
		return
	for b in flood.get_overlapping_bodies():
		if b.is_in_group("jugador") and b.has_method("take_hit"):
			b.take_hit(1, b.global_position + Vector2(0, 10))


# ====== DAÑO ======

func _contact() -> void:
	if not hitbox.monitoring:
		return
	for b in hitbox.get_overlapping_bodies():
		if b.is_in_group("jugador") and b.has_method("take_hit"):
			b.take_hit(1, global_position)


func take_damage(amount: int, from_pos: Vector2) -> void:
	if dead or mode in [SLEEP, ROAR, TP_OUT]:
		return
	if shielded:
		Fx.hit_spark(get_parent(), position + Vector2(signf(from_pos.x - position.x) * 14.0, -40))
		_snd("escudo_bloquea", -6.0, 0.7)
		aura.call("flash")
		if not hint_given:
			hint_given = true
			V.say(self, WHO, "¡Tu espada no puede tocarme!", COLOR, 1.6)
			get_tree().create_timer(2.2, false).timeout.connect(func():
				V.say(self, "Sai", "¡Sus orbes! Si se los devuelvo con la onda de luz...", Color(0.6, 0.85, 1.0), 2.4))
		return
	if mode == STUN:
		amount *= 2
	_hurt(amount)


## Un orbe devuelto con la onda de luz: rompe el escudo y lo aturde.
func take_orb(amount: int) -> void:
	if dead or mode in [SLEEP, ROAR]:
		return
	if shielded:
		shielded = false
		aura.call("shatter")
		mode = STUN
		timer = 3.2
		orbs_left = 0
		_play("hurt")
		_snd("cristal_alba", -8.0, 1.5)
		V.say(self, WHO, "¡Aargh! ¡Mi propia magia!", COLOR, 1.4, false)
	_hurt(amount + 2)


func _hurt(amount: int) -> void:
	hp = maxi(0, hp - amount)
	hp_changed.emit(hp, max_hp)
	Fx.flash(sprite, Color(2.4, 3.0, 2.2), 0.12)
	if hurt_cd <= 0.0:
		hurt_cd = 0.25
		V.sfx(self, "jefe_dolor", -5.0, 1.25 if phase < 3 else 0.7)
	Fx.hit_spark(get_parent(), position + Vector2(randf_range(-8, 8), -30))
	if hp <= 0:
		_die()
	elif phase == 1 and hp <= max_hp * 2 / 3:
		_next_phase(2)
	elif phase == 2 and hp <= max_hp / 3:
		_next_phase(3)
	elif mode == IDLE:
		_play("hurt")
		get_tree().create_timer(0.25, false).timeout.connect(func():
			if mode == IDLE and not dead:
				_play("idle"))


func _next_phase(n: int) -> void:
	phase = n
	phase_changed.emit(n)
	mode = ROAR
	orbs_left = 0
	for o in get_tree().get_nodes_in_group("orbes"):
		o.queue_free()
	if flood:
		flood.set_state(0)
	Fx.shake(5.0, 0.8)
	Fx.explosion(get_parent(), position + Vector2(0, -30), 30.0, false)
	V.sfx(self, "cambio_fase", -2.0, 0.7)
	if n == 2:
		timer = 2.6
		_play("cast")
		V.say(self, WHO, "¡Basta de juegos! ¡Siente el poder del cuarto fragmento!", COLOR, 2.0)
		_make_platforms()
	else:
		timer = 3.4
		_snd("morgrath_transforma", -1.0)
		V.say(self, WHO, "¡NO! ¡El Cristal del Alba será MÍO! ¡Contempla mi verdadera forma!", COLOR, 2.2)
		var r := RectangleShape2D.new()
		r.size = Vector2(40, 70)
		shape.shape = r
		shape.position = Vector2(0, -35)
		(hitbox.get_child(0) as CollisionShape2D).shape.size = Vector2(36, 62)
		(hitbox.get_child(0) as CollisionShape2D).position = Vector2(0, -31)
		for i in 8:
			get_tree().create_timer(0.3 * i, false).timeout.connect(func():
				Fx.puff(get_parent(), position + Vector2(randf_range(-30, 30), randf_range(-70, -5)), Color(0.7, 0.3, 1.0)))
		get_tree().create_timer(2.2, false).timeout.connect(func():
			if dead:
				return
			_play("idle")
			shielded = true
			aura.visible = true
			aura.call("set_big", true)
			Fx.flash(sprite, Color(3, 2, 3.5), 0.3))


func _die() -> void:
	dead = true
	mode = DEAD
	orbs_left = 0
	shielded = false
	aura.visible = false
	collision_layer = 0
	hitbox.set_deferred("monitoring", false)
	if flood:
		flood.set_state(0)
	for o in get_tree().get_nodes_in_group("orbes"):
		o.queue_free()
	for e in get_tree().get_nodes_in_group("esbirros"):
		if e.has_method("die"):
			e.die()
	_play("hurt")
	Fx.shake(7.0, 1.2)
	V.sfx(self, "jefe_cae", -2.0, 0.6)
	V.say(self, WHO, "Imposible... vencido por un niño... la luz... otra vez...", COLOR, 2.6)
	for i in 10:
		get_tree().create_timer(0.18 * i, false).timeout.connect(func():
			Fx.puff(get_parent(), position + Vector2(randf_range(-30, 30), randf_range(-70, -5)), Color(0.6, 0.3, 0.9)))
	var t := create_tween()
	t.tween_interval(1.2)
	t.tween_property(sprite, "modulate", Color(0.6, 0.3, 0.9, 0.0), 1.4)
	for pl in platforms:
		if is_instance_valid(pl):
			pl.create_tween().tween_property(pl, "modulate:a", 0.0, 1.0)
			pl.get_child(0).set_deferred("disabled", true)
	await t.finished
	_snd("cristal_alba", -2.0)
	defeated.emit()


func _player() -> Node2D:
	return get_tree().get_first_node_in_group("jugador") as Node2D
