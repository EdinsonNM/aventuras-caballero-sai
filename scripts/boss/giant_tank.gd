extends CharacterBody2D
## Tanque Gigante, jefe del nivel 6. Rompe el muro por la izquierda y se queda
## en ese lado de la pantalla; Sai pelea a su derecha. Su blindaje aguanta la
## espada, las flechas y la onda de luz: solo le hacen daño sus propios
## disparos cuando Sai se los devuelve de un golpe.
## Fase 1: balas del cañón (tank_shell.gd, de una en una) y bombas con mecha
##   (tank_bomb.gd), que devueltas hacen el doble de daño.
## Fase 2 (2/3 de vida): más balas y bombas, y un pisotón que manda una onda
##   por el suelo. La onda no se devuelve: se salta.
## Fase 3 (1/3 de vida): todo más rápido y dos ondas.
## Al cambiar de fase suelta una poción.

signal hp_changed(hp: int, max_hp: int)
signal phase_changed(phase: int)
signal defeated

const DIR := "res://assets/sprites/boss/giant_tank/"
const TANK := preload(DIR + "tank.png")
const CANNON := preload(DIR + "cannon.png")
const EYES := preload(DIR + "eyes.png")
const DRIVER := preload("res://assets/sprites/enemies/tank_driver.png")
const SHELL := preload("res://scripts/props/tank_shell.gd")
const BOMB := preload("res://scripts/props/tank_bomb.gd")
const WAVE := preload("res://scripts/props/shockwave.gd")
const POTION := preload("res://scenes/health_potion.tscn")
const V := preload("res://scripts/boss/boss_voice.gd")
const WHO := "Tanque Gigante"
const COLOR := Color(1.0, 0.72, 0.4)
const SAI_COLOR := Color(0.6, 0.85, 1.0)
const TAUNTS := ["¡FUEGO!", "¡APUNTEN AL CABALLERO!", "¡ESTE PUEBLO ES NUESTRO!", "¡CARGANDO OTRA BALA!"]
const WAVE_TONES := [Color("6a5a4a"), Color("d8b070"), Color("a88450"), Color("fff0c8")]
## De dónde sale rodando, visto desde su sitio.
const START := -260.0
const CANNON_POS := Vector2(87, -14)
const MUZZLE := Vector2(122, -15)
const TUBES := [Vector2(14, -122), Vector2(30, -122)]
## Borde delantero: de ahí no pasa Sai.
const FRONT := 112.0

@export var max_hp := 14
## Límites (x global) de la zona donde pelea Sai; los pone el nivel.
@export var arena_left := 0.0
@export var arena_right := 0.0

enum { SLEEP, ENTER, IDLE, SHELLS, BOMBS, STOMP, ROAR, DEAD }
var mode := SLEEP
var hp := 14
var phase := 1
var timer := 0.0
var dead := false
var last_attack := ""
var bag := []
var shots_left := 0
var lobbed := 0
var home_x := 0.0
var speed := 0.0
var tread := 0.0
var recoil := 0.0
var charge := 0.0
var clank_cd := 0.0
var clanks := 0
var taunt_cd := 6.0
var smoke_t := 0.0
var life_t := 0.0
var lifted := false

var body: Node2D
var hull: Sprite2D
var cannon: Sprite2D
var eyes: Sprite2D
var driver: Sprite2D
var front: StaticBody2D
var barrier: StaticBody2D


func _ready() -> void:
	add_to_group("jefes")
	hp = max_hp
	collision_layer = 0
	collision_mask = 0
	_shape(self, Vector2(196, 100), Vector2(13, -50))
	body = Node2D.new()
	body.z_index = 2
	add_child(body)
	driver = _sprite(DRIVER, Vector2(-20, -118), 4)
	driver.z_index = -1
	hull = _sprite(TANK, Vector2(0, -68), 4)
	hull.vframes = 3
	eyes = _sprite(EYES, Vector2(58, -58), 3)
	cannon = _sprite(CANNON, CANNON_POS, 3)
	home_x = global_position.x
	if arena_left == 0.0 and arena_right == 0.0:
		arena_left = home_x + FRONT
		arena_right = home_x + 350.0
	# Paredes invisibles: el morro del tanque y el borde derecho.
	front = _wall(Vector2(home_x + FRONT - 8.0, global_position.y))
	barrier = _wall(Vector2(arena_right + 8.0, global_position.y))
	body.visible = false
	global_position.x = home_x + START


func _sprite(tex: Texture2D, pos: Vector2, frames: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = frames
	s.position = pos
	body.add_child(s)
	return s


func _shape(parent: Node, size: Vector2, pos: Vector2) -> void:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = pos
	parent.add_child(cs)


func _wall(at: Vector2) -> StaticBody2D:
	var w := StaticBody2D.new()
	w.collision_layer = 0
	w.top_level = true
	_shape(w, Vector2(16, 400), Vector2(0, -200))
	add_child(w)
	w.global_position = at
	return w


# ====== ENTRADA ======

## Tiembla el suelo y el tanque rompe el muro que se acaba de cerrar.
func awaken() -> void:
	if mode != SLEEP:
		return
	mode = ENTER
	timer = 1.1
	hp_changed.emit(hp, max_hp)
	barrier.collision_layer = 1
	Fx.shake(2.5, 1.2)
	V.sfx(self, "terremoto", -4.0, 0.9)


func _enter(delta: float) -> void:
	if timer > 0.0:
		return
	if not body.visible:
		body.visible = true
		V.sfx(self, "embestida", -2.0, 0.7)
		V.sfx(self, "robot_despierta", -5.0, 0.8)
	var before := global_position.x + FRONT
	var gap := home_x - global_position.x
	speed = minf(230.0, gap * 3.0 + 14.0)
	global_position.x += minf(speed * delta, gap)
	_break_wall(before)
	# Quien esté en medio es empujado, sin daño.
	var p := _player()
	if p and p.global_position.x < global_position.x + FRONT + 8.0:
		p.global_position.x = global_position.x + FRONT + 8.0
	if gap < 0.5:
		global_position.x = home_x
		speed = 0.0
		front.collision_layer = 1
		collision_layer = 4  # recibe las balas devueltas (y para los golpes)
		Fx.shake(4.0, 0.3)
		V.say(self, WHO, "¡ALTO AHÍ! ¡NADIE SALVARÁ ESTE PUEBLO!", COLOR, 1.8)
		V.say(self, "Sai", "¡Qué blindaje! Si le devuelvo sus disparos con la espada...", SAI_COLOR, 2.4)
		_idle()
		timer = 2.2


## El muro de la arena salta en pedazos cuando el morro lo toca.
func _break_wall(before: float) -> void:
	var arena := get_parent()
	var wall: Node2D = arena.get("wall")
	if wall == null or not wall.visible:
		return
	if before < wall.global_position.x and global_position.x + FRONT >= wall.global_position.x:
		wall.visible = false
		Fx.shake(7.0, 0.5)
		V.sfx(self, "choque_pared", 0.0, 0.8)
		for k in 7:
			Fx.debris(arena, wall.position + Vector2(8, -10 - k * 20), Color(0.55, 0.48, 0.5))


# ====== CADA CUADRO ======

func _physics_process(delta: float) -> void:
	timer -= delta
	clank_cd -= delta
	taunt_cd -= delta
	if dead:
		return
	match mode:
		ENTER:
			_enter(delta)
		IDLE:
			if timer <= 0.0:
				_choose()
		ROAR:
			if timer <= 0.0:
				_idle()
		SHELLS:
			charge = clampf(1.0 - timer / 0.45, 0.0, 1.0)
			if timer <= 0.0:
				if shots_left > 0:
					_fire()
				else:
					_idle()
		BOMBS:
			if timer <= 0.0:
				if shots_left > 0:
					_lob()
				else:
					_idle()
		STOMP:
			_stomp()


func _process(delta: float) -> void:
	if mode == SLEEP or dead:
		return
	life_t += delta
	recoil = move_toward(recoil, 0.0, delta * 40.0)
	tread += speed * delta / 2.5
	hull.frame = (phase - 1) * 4 + posmod(int(tread), 4)
	eyes.frame = 1 if mode in [SHELLS, STOMP, ROAR] or phase == 3 else 0
	cannon.position = CANNON_POS - Vector2(recoil, 0)
	cannon.frame = 0
	if mode == SHELLS and shots_left > 0 and charge > 0.0:
		cannon.frame = 1 if charge < 0.6 else 2
	# Motor en marcha: vibra, y el piloto se asoma y se esconde un poco.
	if mode != STOMP:
		body.position.y = -absf(sin(life_t * 9.0)) * (1.6 if speed > 5.0 else 0.7)
	driver.frame = 2 if mode == ROAR else int(life_t * 3.0) % 2
	smoke_t -= delta
	if smoke_t <= 0.0:
		smoke_t = [0.5, 0.28, 0.14][phase - 1]
		var c: Color = [Color(0.6, 0.6, 0.66, 0.5), Color(0.35, 0.33, 0.4, 0.7), Color(1.0, 0.45, 0.2, 0.8)][phase - 1]
		Fx.puff(get_parent(), position + Vector2(-78, -92), c)
		if phase > 1:
			Fx.puff(get_parent(), position + Vector2(randf_range(-20, 14), randf_range(-94, -66)), c)


# ====== ATAQUES ======

func _rate() -> float:
	return [1.0, 1.15, 1.35][phase - 1]


func _idle() -> void:
	mode = IDLE
	timer = [1.3, 1.0, 0.75][phase - 1]
	charge = 0.0
	lifted = false
	body.rotation = 0.0


func _choose() -> void:
	# Usa todos sus ataques antes de repetir, y nunca el mismo dos veces.
	if bag.is_empty():
		bag = ["shells", "bombs"] if phase == 1 else ["shells", "bombs", "stomp"]
		bag.shuffle()
		if bag[0] == last_attack:
			bag.reverse()
	start_attack(bag.pop_front())


func start_attack(what: String) -> void:
	last_attack = what
	match what:
		"shells":
			mode = SHELLS
			shots_left = phase + 1
			timer = 0.9
			V.sfx(self, "res://assets/sounds/robot_carga.wav", -5.0, 0.6)
		"bombs":
			mode = BOMBS
			lobbed = 0
			shots_left = [2, 3, 3][phase - 1]
			timer = 0.5
			V.sfx(self, "robot_servo", -5.0, 0.8)
		"stomp":
			mode = STOMP
			shots_left = 1 if phase == 2 else 2
			timer = 0.7
			V.sfx(self, "robot_alarma", -8.0, 0.8)
	if taunt_cd <= 0.0 and randf() < 0.5:
		taunt_cd = 9.0
		V.say(self, WHO, TAUNTS.pick_random(), COLOR, 1.3, false)


## Bala recta, a la altura de Sai.
func _fire() -> void:
	shots_left -= 1
	timer = 1.25 / _rate() if shots_left > 0 else 0.6
	charge = 0.0
	recoil = 12.0
	var s := Area2D.new()
	s.set_script(SHELL)
	s.boss = self
	s.speed = 105.0 * _rate()
	get_parent().add_child(s)
	s.position = position + MUZZLE
	s.launch(Vector2.RIGHT)
	Fx.shake(2.5, 0.15)
	Fx.puff(get_parent(), s.position, Color(1.0, 0.7, 0.4))
	V.sfx(self, "res://assets/sounds/robot_disparo.wav", -2.0, 0.55)


## Bomba por un tubo: la primera cae cerca de Sai y las otras, apartadas.
func _lob() -> void:
	var x: float = _reach(player_x() + [0.0, 62.0, -62.0][lobbed % 3])
	lobbed += 1
	shots_left -= 1
	timer = 0.5 / _rate() if shots_left > 0 else 2.3
	var b := Area2D.new()
	b.set_script(BOMB)
	b.boss = self
	b.from = global_position + TUBES[shots_left % 2] + Vector2(0, 4)
	b.target = Vector2(x, global_position.y)
	b.fly_time = 1.05 / _rate()
	b.fuse = 1.7 / _rate()
	get_parent().add_child(b)
	recoil = 4.0
	Fx.puff(get_parent(), position + TUBES[shots_left % 2], Color(1.0, 0.75, 0.45))
	V.sfx(self, "robot_misil", -6.0, 0.8)


## Levanta el morro (aviso) y lo deja caer: una onda por el suelo.
func _stomp() -> void:
	if not lifted:
		var k := clampf(1.0 - timer / 0.7, 0.0, 1.0)
		body.rotation = -0.13 * sin(k * PI / 2.0)
		body.position.y = -4.0 * k
		if timer > 0.0:
			return
		lifted = true
		shots_left -= 1
		body.rotation = 0.0
		body.position.y = 0.0
		timer = 0.55 if shots_left > 0 else 1.1
		Fx.shake(5.0, 0.3)
		V.sfx(self, "golpe_suelo", -1.0, 0.8)
		var w := Area2D.new()
		w.set_script(WAVE)
		w.dir = 1.0
		w.speed = 135.0 * _rate()
		w.tones = WAVE_TONES
		w.max_x = arena_right
		w.add_to_group("disparos_tanque")
		get_parent().add_child(w)
		w.position = position + Vector2(FRONT + 6.0, 0)
	elif timer <= 0.0:
		if shots_left > 0:
			lifted = false
			timer = 0.7
		else:
			_idle()


func _player() -> Node2D:
	return get_tree().get_first_node_in_group("jugador") as Node2D


func player_x() -> float:
	var p := _player()
	return p.global_position.x if p else (arena_left + arena_right) / 2.0


func _reach(x: float) -> float:
	return clampf(x, arena_left + 24.0, arena_right - 20.0)


## A dónde vuelan los disparos devueltos (global): la cara.
func weak_point() -> Vector2:
	return global_position + Vector2(66, -52)


# ====== DAÑO ======

## Espada, flechas y onda de luz: rebotan en el blindaje.
func take_damage(_amount: int, from_pos: Vector2) -> void:
	if dead or clank_cd > 0.0:
		return
	clank_cd = 0.25
	clanks += 1
	Fx.hit_spark(get_parent(), Vector2(position.x + FRONT - 14.0, from_pos.y - get_parent().global_position.y))
	V.sfx(self, "res://assets/sounds/escudo_golpe.wav", -5.0, 0.8)
	if clanks % 4 == 0:
		V.say(self, "Sai", "¡No le hago nada! Tengo que devolverle sus disparos.", SAI_COLOR, 1.8, false)


## Un disparo suyo, devuelto.
func take_orb(amount: int) -> void:
	if dead or mode in [SLEEP, ENTER]:
		return
	hp = maxi(0, hp - amount)
	hp_changed.emit(hp, max_hp)
	for s: Sprite2D in [hull, cannon]:
		Fx.flash(s, Color(3.0, 2.4, 2.2), 0.12)
	Fx.explosion(get_parent(), weak_point() - get_parent().global_position, 24.0, false)
	Fx.shake(3.0, 0.2)
	V.sfx(self, "robot_golpe", -2.0, 0.8)
	recoil = 8.0
	if hp <= 0:
		_die()
	elif phase == 1 and hp <= max_hp * 2 / 3:
		_next_phase(2)
	elif phase == 2 and hp <= max_hp / 3:
		_next_phase(3)


func _next_phase(n: int) -> void:
	phase = n
	phase_changed.emit(n)
	_clear_shots()
	_idle()
	mode = ROAR
	timer = 1.9
	last_attack = ""
	bag.clear()
	Fx.shake(5.0, 0.7)
	for k in 4:
		get_tree().create_timer(0.18 * k, false).timeout.connect(func():
			Fx.explosion(get_parent(), position + Vector2(randf_range(-60, 60), randf_range(-100, -50)), 18.0, false))
	V.sfx(self, "robot_alarma", -3.0, 0.8 if n == 2 else 1.0)
	V.say(self, WHO, "¡MI TANQUE! ¡A TODA POTENCIA!" if n == 2 else "¡ESTO SE CALIENTA! ¡FUEGO, FUEGO!", COLOR, 1.5)
	_drop_potion()


## Una ayuda para Sai, en mitad de la arena.
func _drop_potion() -> void:
	var potion: Node2D = POTION.instantiate()
	potion.position = Vector2((arena_left + arena_right) / 2.0 - get_parent().global_position.x, position.y - 2.0)
	get_parent().add_child.call_deferred(potion)
	Fx.puff(get_parent(), potion.position, Color(1.0, 0.6, 0.7))


func _clear_shots() -> void:
	for o in get_tree().get_nodes_in_group("disparos_tanque"):
		o.queue_free()


## Explota por partes, el piloto sale volando y queda el tanque roto.
func _die() -> void:
	dead = true
	mode = DEAD
	get_tree().call_group("dialogo_jefe", "hush")
	_clear_shots()
	set_deferred("collision_layer", 0)
	hull.frame = 8
	cannon.frame = 0
	eyes.frame = 2
	body.rotation = 0.0
	Fx.shake(6.0, 1.6)
	V.sfx(self, "robot_apagado", -1.0, 0.8)
	driver.frame = 3
	driver.z_index = 5
	var fly := driver.create_tween().set_parallel()
	fly.tween_property(driver, "position", Vector2(-120, -420), 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).set_delay(0.5)
	fly.tween_property(driver, "rotation", -14.0, 1.3).set_delay(0.5)
	for i in 11:
		get_tree().create_timer(0.17 * i, false).timeout.connect(func():
			Fx.explosion(get_parent(), position + Vector2(randf_range(-80, 80), randf_range(-115, -15)), randf_range(18.0, 34.0), false)
			V.sfx(self, "res://assets/sounds/explosion.wav", -7.0, randf_range(0.6, 1.0)))
	var t := create_tween()
	t.tween_interval(1.7)
	t.tween_property(cannon, "position", CANNON_POS + Vector2(4, 5), 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(cannon, "rotation", 0.12, 0.25)
	t.parallel().tween_property(body, "modulate", Color(0.5, 0.46, 0.5), 0.6)
	await t.finished
	barrier.queue_free()
	defeated.emit()
