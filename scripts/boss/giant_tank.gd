extends CharacterBody2D
## Tanque Gigante, jefe del nivel 6. Llega por la derecha y se queda en ese
## lado; Sai pelea a su izquierda, con tres andamios para subirse
## (scaffold.gd).
## Primera forma: el blindaje aguanta la espada, las flechas y la onda de luz.
##   Solo le hacen daño sus balas (tank_shell.gd) y bombas (tank_bomb.gd) cuando
##   Sai se las devuelve. Al azar también estira el cañón a ras del suelo (se
##   esquiva saltando o subido) y las ruedas, que caen de arriba abajo
##   (giant_tank_wheel.gd). A media barra todo va más rápido.
## Segunda forma: al vaciar la barra sale volando la cabina con el piloto y
##   aparece otra. El tanque, solo y furioso, cruza la arena de lado a lado
##   para atropellar a Sai. La primera embestida rompe los andamios bajos y
##   deja el más alto, que es donde ponerse a salvo. Al chocar se queda
##   atascado: entonces la espada sí le hace daño. A media barra embiste dos
##   veces seguidas.
## Suelta una poción en cada cambio.

signal hp_changed(hp: int, max_hp: int)
signal phase_changed(phase: int)
signal defeated
## Empieza la segunda forma, con su propia barra de vida.
signal form_changed(title: String)

const DIR := "res://assets/sprites/boss/giant_tank/"
const TANK := preload(DIR + "tank.png")
const TURRET := preload(DIR + "turret.png")
const PIPE := preload(DIR + "pipe.png")
const CANNON := preload(DIR + "cannon.png")
const EYES := preload(DIR + "eyes.png")
const DRIVER := preload("res://assets/sprites/enemies/tank_driver.png")
const SHELL := preload("res://scripts/props/tank_shell.gd")
const BOMB := preload("res://scripts/props/tank_bomb.gd")
const WHEEL_PART := preload("res://scripts/boss/giant_tank_wheel.gd")
const POTION := preload("res://scenes/health_potion.tscn")
const V := preload("res://scripts/boss/boss_voice.gd")
const WHO := "Tanque Gigante"
const COLOR := Color(1.0, 0.72, 0.4)
const SAI_COLOR := Color(0.6, 0.85, 1.0)
const TAUNTS := ["¡FUEGO!", "¡APUNTEN AL CABALLERO!", "¡ESTE PUEBLO ES NUESTRO!", "¡CARGANDO OTRA BALA!"]
## De dónde sale rodando, visto desde su sitio.
const START := 270.0
const CANNON_POS := Vector2(87, -14)
const MUZZLE := Vector2(122, -15)
const TUBES := [Vector2(14, -122), Vector2(30, -122)]
const SLOTS := [Vector2(21, -18), Vector2(-9, -18), Vector2(-39, -18)]
## Borde delantero, con el cañón fuera y con el cañón metido.
const FRONT := 112.0
const SHORT := 96.0
## Cañón estirado: aviso, largo máximo y altura a la que ya no da.
const PUNCH_WARN := 0.8
const PUNCH_HOLD := 0.45
const PUNCH_TOP := -30.0
## Atropello: lo que asoma el casco sin cabina y velocidad.
const HULL_TOP := -72.0
const REV_TIME := 1.15
const STUN_TIME := 2.8

## Vida de la primera forma y de la segunda.
@export var max_hp := 10
@export var rage_hp := 24
## Límites (x global) de la arena entera; los pone el nivel.
@export var arena_left := 0.0
@export var arena_right := 0.0

enum { SLEEP, ENTER, IDLE, SHELLS, BOMBS, PUNCH, WHEELS, ROAR, BREAK, REV, CHARGE, STUN, DEAD }
var mode := SLEEP
var hp := 10
var phase := 1
var form := 1
var timer := 0.0
var dead := false
## Hacia dónde mira: -1 izquierda, 1 derecha.
var face := -1
var last_attack := ""
var bag := []
var shots_left := 0
var lobbed := 0
var home_x := 0.0
var speed := 0.0
var tread := 0.0
var recoil := 0.0
var charge := 0.0
## Lo que está estirado el cañón.
var reach := 0.0
var charges := 0
var crashes := 0
## Ya soltó la poción de media barra en la segunda forma.
var calmed := false
var clank_cd := 0.0
var clanks := 0
var taunt_cd := 6.0
var smoke_t := 0.0
var life_t := 0.0

var body: Node2D
var hull: Sprite2D
var turret: Node2D
var cabin: Sprite2D
var cannon: Sprite2D
var pipes: Array[Sprite2D] = []
var eyes: Sprite2D
var driver: Sprite2D
var warning: Polygon2D
var wheels: Array[Node2D] = []
var hit_shape: CollisionShape2D
var front: StaticBody2D
var barrier: StaticBody2D


func _ready() -> void:
	add_to_group("jefes")
	hp = max_hp
	collision_layer = 0
	collision_mask = 0
	hit_shape = _shape(self, Vector2(196, 100), Vector2(13 * face, -50))
	body = Node2D.new()
	body.z_index = 2
	body.scale.x = face
	add_child(body)
	hull = _sprite(TANK, Vector2(0, -68), 4)
	hull.vframes = 3
	turret = Node2D.new()
	turret.position = Vector2(-12, -76)
	turret.z_index = 1
	body.add_child(turret)
	driver = _sprite(DRIVER, Vector2(-8, -43), 4, turret)
	cabin = _sprite(TURRET, Vector2(12, 8), 2, turret)
	eyes = _sprite(EYES, Vector2(58, -58), 3)
	for k in 17:
		var s := _sprite(PIPE, Vector2.ZERO, 1)
		s.visible = false
		pipes.append(s)
	cannon = _sprite(CANNON, CANNON_POS, 3)
	for at in SLOTS:
		var w := Node2D.new()
		w.set_script(WHEEL_PART)
		w.boss = self
		w.slot = at
		add_child(w)
		wheels.append(w)
	home_x = global_position.x
	if arena_left == 0.0 and arena_right == 0.0:
		arena_left = home_x - 352.0
		arena_right = home_x + 51.0
	# Franja roja que avisa del cañonazo estirado.
	warning = Polygon2D.new()
	var far := arena_left - home_x
	warning.polygon = PackedVector2Array([Vector2(-FRONT, -27), Vector2(far, -27), Vector2(far, -2), Vector2(-FRONT, -2)])
	warning.color = Color(1.0, 0.2, 0.12, 0.22)
	warning.z_index = 1
	warning.visible = false
	add_child(warning)
	# Paredes invisibles: el morro del tanque y el borde derecho.
	front = _wall(Vector2(home_x - FRONT + 8.0, global_position.y))
	barrier = _wall(Vector2(arena_right + 8.0, global_position.y))
	body.visible = false
	global_position.x = home_x + START


## Un punto del tanque, dibujado mirando a la derecha, según hacia dónde mira.
func side(v: Vector2) -> Vector2:
	return Vector2(v.x * face, v.y)


func _sprite(tex: Texture2D, pos: Vector2, frames: int, parent: Node = null) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = frames
	s.position = pos
	(parent if parent else body).add_child(s)
	return s


func _shape(parent: Node, size: Vector2, pos: Vector2) -> CollisionShape2D:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = pos
	parent.add_child(cs)
	return cs


func _wall(at: Vector2) -> StaticBody2D:
	var w := StaticBody2D.new()
	w.collision_layer = 0
	w.top_level = true
	_shape(w, Vector2(16, 400), Vector2(0, -200))
	add_child(w)
	w.global_position = at
	return w


# ====== ENTRADA ======

## Tiembla el suelo y el tanque llega rodando por la derecha.
func awaken() -> void:
	if mode != SLEEP:
		return
	mode = ENTER
	timer = 1.0
	hp_changed.emit(hp, max_hp)
	Fx.shake(2.5, 1.2)
	V.sfx(self, "terremoto", -4.0, 0.9)


func _enter(delta: float) -> void:
	if timer > 0.0:
		return
	if not body.visible:
		body.visible = true
		V.sfx(self, "embestida", -2.0, 0.7)
		V.sfx(self, "robot_despierta", -5.0, 0.8)
	var gap := global_position.x - home_x
	speed = minf(230.0, gap * 3.0 + 14.0)
	global_position.x -= minf(speed * delta, gap)
	# Quien esté en medio es empujado, sin daño.
	var p := _player()
	if p and p.global_position.x > global_position.x - FRONT - 8.0:
		p.global_position.x = global_position.x - FRONT - 8.0
	if gap < 0.5:
		global_position.x = home_x
		speed = 0.0
		front.collision_layer = 1
		barrier.collision_layer = 1
		collision_layer = 4  # recibe las balas devueltas (y para los golpes)
		Fx.shake(4.0, 0.3)
		V.say(self, WHO, "¡ALTO AHÍ! ¡NADIE SALVARÁ ESTE PUEBLO!", COLOR, 1.8)
		V.say(self, "Sai", "¡Qué blindaje! Si le devuelvo sus disparos con la espada...", SAI_COLOR, 2.4)
		_idle()
		timer = 2.2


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
		PUNCH:
			_punch(delta)
		WHEELS:
			if timer <= 0.0:
				if shots_left > 0:
					_send_wheel()
				elif not wheels.any(func(w): return w.busy()):
					_idle()
		BREAK:
			if timer <= 0.0:
				_rev(REV_TIME)
		REV:
			if timer <= 0.0:
				_launch_charge()
		CHARGE:
			_charge(delta)
		STUN:
			if randf() < 0.3:
				Fx.puff(get_parent(), position + side(Vector2(randf_range(-50, 20), -78)), Color(1.0, 0.95, 0.9, 0.7))
			if timer <= 0.0:
				charges = 2 if hp <= max_hp / 2 else 1
				_rev(REV_TIME)


func _process(delta: float) -> void:
	if mode == SLEEP or dead:
		return
	life_t += delta
	recoil = move_toward(recoil, 0.0, delta * 40.0)
	tread += (speed if mode != REV else 200.0) * delta / 2.5
	body.scale.x = face
	hull.frame = (2 if form == 2 else phase - 1) * 4 + posmod(int(tread), 4)
	cabin.frame = phase - 1
	eyes.frame = 2 if mode == STUN else (1 if form == 2 or phase == 2 or mode in [SHELLS, PUNCH, ROAR] else 0)
	_draw_cannon(delta)
	# Motor en marcha: vibra, y el piloto se asoma y se esconde un poco.
	body.position = Vector2(0, -absf(sin(life_t * 9.0)) * (1.6 if speed > 5.0 else 0.7))
	if mode == REV:
		# Coge impulso: se echa atrás y tiembla.
		body.position.x = -face * 7.0 * clampf(1.0 - timer / 0.6, 0.0, 1.0) + randf_range(-1.2, 1.2)
	body.rotation = lerpf(body.rotation, face * 0.03 if mode == CHARGE else 0.0, 0.2)
	if form == 1:
		driver.frame = 2 if mode == ROAR else int(life_t * 3.0) % 2
	smoke_t -= delta
	if smoke_t <= 0.0:
		var hot := form == 2
		smoke_t = 0.07 if mode in [REV, CHARGE] else (0.16 if hot else [0.5, 0.25][phase - 1])
		var c := Color(1.0, 0.45, 0.2, 0.8) if hot else ([Color(0.6, 0.6, 0.66, 0.5), Color(0.35, 0.33, 0.4, 0.7)][phase - 1] as Color)
		Fx.puff(get_parent(), position + side(Vector2(-78, -78)), c)
		if hot:
			Fx.puff(get_parent(), position + side(Vector2(randf_range(-40, 20), -78)), c)


## El cañón: cargando, retrocediendo, estirado o metido (segunda forma).
func _draw_cannon(delta: float) -> void:
	cannon.frame = 0
	if mode == SHELLS and shots_left > 0 and charge > 0.0:
		cannon.frame = 1 if charge < 0.6 else 2
	var goal := CANNON_POS.x - recoil + reach
	if mode == PUNCH and reach <= 0.0:
		goal -= 14.0 * clampf(1.0 - timer / PUNCH_WARN, 0.0, 1.0)
	if form == 2:
		goal = move_toward(cannon.position.x, 67.0, 60.0 * delta)
	cannon.position = Vector2(goal, CANNON_POS.y)
	for k in pipes.size():
		pipes[k].visible = reach > k * 16.0
		pipes[k].position = Vector2(cannon.position.x - 30.0 - k * 16.0, CANNON_POS.y)


# ====== ATAQUES ======

func _rate() -> float:
	return [1.0, 1.25][phase - 1]


func _idle() -> void:
	mode = IDLE
	timer = [1.2, 0.8][phase - 1]
	charge = 0.0
	reach = 0.0
	warning.visible = false


func _choose() -> void:
	# Al azar, pero usa todos sus ataques antes de repetir.
	if bag.is_empty():
		bag = ["shells", "bombs", "punch", "wheels"]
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
			shots_left = phase + 1
			timer = 0.5
			V.sfx(self, "robot_servo", -5.0, 0.8)
		"punch":
			mode = PUNCH
			timer = PUNCH_WARN / _rate()
			warning.visible = true
			V.sfx(self, "robot_apunta", -4.0, 0.8)
		"wheels":
			mode = WHEELS
			shots_left = phase + 1
			timer = 0.4
			V.sfx(self, "robot_servo", -5.0, 0.8)
	if taunt_cd <= 0.0 and randf() < 0.5:
		taunt_cd = 9.0
		V.say(self, WHO, TAUNTS.pick_random(), COLOR, 1.3, false)


## Bala a la altura de Sai. Si se ha subido a un andamio, sale apuntada por
## los tubos de arriba: así siempre le llega de frente y la puede devolver.
func _fire() -> void:
	shots_left -= 1
	timer = 1.25 / _rate() if shots_left > 0 else 0.6
	charge = 0.0
	var p := _player()
	var high: bool = p != null and p.global_position.y < global_position.y - 30.0
	if not high:
		recoil = 12.0
	var s := Area2D.new()
	s.set_script(SHELL)
	s.boss = self
	s.speed = 105.0 * _rate()
	get_parent().add_child(s)
	s.position = position + side(TUBES[1] if high else MUZZLE)
	s.launch(p.global_position - s.global_position if high else Vector2(-1, 0))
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
	b.from = global_position + side(TUBES[shots_left % 2]) + Vector2(0, 4)
	b.target = Vector2(x, global_position.y)
	b.fly_time = 1.05 / _rate()
	b.fuse = 1.7 / _rate()
	get_parent().add_child(b)
	recoil = 4.0
	Fx.puff(get_parent(), position + side(TUBES[shots_left % 2]), Color(1.0, 0.75, 0.45))
	V.sfx(self, "robot_misil", -6.0, 0.8)


## El cañón se estira de golpe a ras del suelo, hasta el otro lado.
func _punch(delta: float) -> void:
	warning.modulate.a = 0.6 + 0.4 * sin(life_t * 30.0)
	if timer > 0.0 and warning.visible:
		return
	var full := home_x - FRONT - arena_left - 6.0
	if warning.visible:
		warning.visible = false
		timer = PUNCH_HOLD
		reach = 1.0
		Fx.shake(4.0, 0.25)
		V.sfx(self, "res://assets/sounds/robot_estira.wav", -1.0, 0.6)
		V.sfx(self, "embestida", -5.0, 1.2)
	elif timer > 0.0:
		reach = minf(reach + 900.0 * delta, full)
		_punch_hits()
	else:
		reach -= 420.0 * delta
		_punch_hits()
		if reach <= 0.0:
			_idle()


func _punch_hits() -> void:
	var p := _player()
	if p and p.global_position.x > global_position.x - FRONT - reach - 5.0 and p.global_position.y > global_position.y + PUNCH_TOP:
		p.take_hit(1, p.global_position + Vector2(12, 0))


## Una rueda: la primera va a donde está Sai y las otras, a cualquier sitio.
func _send_wheel() -> void:
	var x := player_x()
	if shots_left <= phase:
		x = randf_range(_reach(-INF), _reach(INF))
	shots_left -= 1
	timer = 0.65 / _rate() if shots_left > 0 else 0.3
	wheels[shots_left].strike(_reach(x), _rate())


# ====== ATROPELLO (SEGUNDA FORMA) ======

func _left_stop() -> float:
	return arena_left + SHORT


func _right_stop() -> float:
	return arena_right - SHORT


## Se gira hacia el otro lado y acelera en el sitio: es el aviso.
func _rev(time: float) -> void:
	mode = REV
	timer = time
	speed = 0.0
	face = -1 if global_position.x > (arena_left + arena_right) / 2.0 else 1
	V.sfx(self, "embestida", -5.0, 0.6)


func _launch_charge() -> void:
	mode = CHARGE
	charges -= 1
	speed = 60.0
	V.sfx(self, "embestida", 0.0, 0.9)


func _charge(delta: float) -> void:
	speed = minf(speed + 700.0 * delta, 330.0)
	var stop := _left_stop() if face < 0 else _right_stop()
	global_position.x = move_toward(global_position.x, stop, speed * delta)
	if randf() < 0.6:
		Fx.dust(get_parent(), position + side(Vector2(-80, 0)), 4)
	for a in get_tree().get_nodes_in_group("andamios"):
		if absf(a.global_position.x - global_position.x) < SHORT + a.width / 2.0:
			a.smash()
	var p := _player()
	if p and absf(p.global_position.x - global_position.x) < SHORT and p.global_position.y > global_position.y + HULL_TOP:
		p.take_hit(1, global_position)
	if global_position.x == stop:
		_crash()


func _crash() -> void:
	speed = 0.0
	crashes += 1
	Fx.shake(7.0, 0.45)
	V.sfx(self, "choque_pared", 0.0, 0.8)
	for k in 4:
		Fx.debris(get_parent(), position + side(Vector2(SHORT, -10 - k * 18)), Color(0.55, 0.48, 0.5))
	if charges > 0:
		_rev(0.75)
		return
	mode = STUN
	timer = STUN_TIME
	V.sfx(self, "robot_vapor", -3.0)
	if crashes == 1:
		V.say(self, "Sai", "¡Se atascó! ¡Ahora sí le duele la espada!", SAI_COLOR, 1.8)


func _player() -> Node2D:
	return get_tree().get_first_node_in_group("jugador") as Node2D


func player_x() -> float:
	var p := _player()
	return p.global_position.x if p else (arena_left + arena_right) / 2.0


func _reach(x: float) -> float:
	return clampf(x, arena_left + 20.0, home_x - FRONT - 24.0)


## A dónde vuelan los disparos devueltos (global): la cara.
func weak_point() -> Vector2:
	return global_position + side(Vector2(66, -52))


# ====== DAÑO ======

## Espada, flechas y onda de luz: rebotan en el blindaje, salvo cuando está
## atascado después de atropellar.
func take_damage(amount: int, from_pos: Vector2) -> void:
	if dead:
		return
	if mode == STUN:
		_hurt(amount, Vector2(clampf(from_pos.x, global_position.x - 80.0, global_position.x + 80.0), clampf(from_pos.y, global_position.y - 70.0, global_position.y - 12.0)))
		return
	if clank_cd > 0.0:
		return
	clank_cd = 0.25
	clanks += 1
	var edge := signf(from_pos.x - global_position.x) * (SHORT - 4.0)
	Fx.hit_spark(get_parent(), Vector2(position.x + edge, from_pos.y - get_parent().global_position.y))
	V.sfx(self, "res://assets/sounds/escudo_golpe.wav", -5.0, 0.8)
	if clanks % 4 == 0 and form == 1:
		V.say(self, "Sai", "¡No le hago nada! Tengo que devolverle sus disparos.", SAI_COLOR, 1.8, false)


## Un disparo suyo, devuelto.
func take_orb(amount: int) -> void:
	if dead or form == 2 or mode in [SLEEP, ENTER]:
		return
	recoil = 8.0
	Fx.explosion(get_parent(), weak_point() - get_parent().global_position, 24.0, false)
	_hurt(amount, weak_point())


func _hurt(amount: int, at: Vector2) -> void:
	hp = maxi(0, hp - amount)
	hp_changed.emit(hp, max_hp)
	for s: Sprite2D in [hull, cannon]:
		Fx.flash(s, Color(3.0, 2.4, 2.2), 0.12)
	Fx.hit_spark(get_parent(), at - get_parent().global_position)
	Fx.shake(3.0, 0.2)
	V.sfx(self, "robot_golpe", -2.0, 0.8)
	if hp <= 0:
		if form == 1:
			_lose_cabin()
		else:
			_die()
	elif form == 1 and phase == 1 and hp <= max_hp / 2:
		_next_phase()
	elif form == 2 and not calmed and hp <= max_hp / 2:
		calmed = true
		_drop_potion()


func _next_phase() -> void:
	phase = 2
	phase_changed.emit(2)
	_stop_attacks()
	mode = ROAR
	timer = 1.9
	last_attack = ""
	bag.clear()
	Fx.shake(5.0, 0.7)
	V.sfx(self, "robot_alarma", -3.0, 0.8)
	V.say(self, WHO, "¡MI TANQUE! ¡A TODA POTENCIA!", COLOR, 1.5)
	_drop_potion()


func _stop_attacks() -> void:
	_clear_shots()
	_idle()
	for w in wheels:
		w.stop()


## Sale volando la cabina con el piloto: segunda barra de vida.
func _lose_cabin() -> void:
	_stop_attacks()
	form = 2
	mode = BREAK
	timer = 4.6
	charges = 1
	front.collision_layer = 0
	(hit_shape.shape as RectangleShape2D).set_deferred("size", Vector2(SHORT * 2.0, 76))
	hit_shape.set_deferred("position", Vector2(0, -38))
	Fx.shake(6.0, 1.0)
	V.sfx(self, "robot_apagado", -4.0, 1.3)
	V.say(self, WHO, "¡NOOO! ¡MI CABINA!", COLOR, 1.2)
	driver.frame = 2
	for k in 6:
		get_tree().create_timer(0.13 * k, false).timeout.connect(func():
			Fx.explosion(get_parent(), position + side(Vector2(randf_range(-50, 30), randf_range(-90, -70))), 22.0, false)
			V.sfx(self, "res://assets/sounds/explosion.wav", -7.0, randf_range(0.7, 1.0)))
	var t := create_tween()
	t.tween_property(turret, "position:y", -84.0, 0.7)
	t.tween_property(turret, "position", Vector2(-210, -330), 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(turret, "rotation", -5.0, 1.1)
	t.tween_callback(func(): turret.visible = false)
	await get_tree().create_timer(2.2, false).timeout
	max_hp = rage_hp
	hp = rage_hp
	form_changed.emit(WHO + ": ¡sin conductor!")
	hp_changed.emit(hp, max_hp)
	Fx.shake(5.0, 0.6)
	V.sfx(self, "robot_alarma", -2.0, 0.7)
	V.say(self, WHO, "¡GRRR! ¡ATROPELLAR! ¡ATROPELLAR!", COLOR, 1.2)
	V.say(self, "Sai", "¡Se volvió loco! ¡Arriba, al andamio más alto!", SAI_COLOR, 1.8)
	_drop_potion()


## Una ayuda para Sai, en la mitad izquierda de la arena.
func _drop_potion() -> void:
	var potion: Node2D = POTION.instantiate()
	potion.position = Vector2((arena_left + home_x - FRONT) / 2.0 - get_parent().global_position.x, position.y - 2.0)
	get_parent().add_child.call_deferred(potion)
	Fx.puff(get_parent(), potion.position, Color(1.0, 0.6, 0.7))


func _clear_shots() -> void:
	for o in get_tree().get_nodes_in_group("disparos_tanque"):
		o.queue_free()


## Explota por partes y queda el tanque roto.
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
	body.position = Vector2.ZERO
	Fx.shake(6.0, 1.6)
	V.sfx(self, "robot_apagado", -1.0, 0.8)
	for i in 11:
		get_tree().create_timer(0.17 * i, false).timeout.connect(func():
			Fx.explosion(get_parent(), position + Vector2(randf_range(-80, 80), randf_range(-75, -10)), randf_range(18.0, 34.0), false)
			V.sfx(self, "res://assets/sounds/explosion.wav", -7.0, randf_range(0.6, 1.0)))
	var t := create_tween()
	t.tween_interval(1.7)
	t.tween_property(cannon, "position:y", CANNON_POS.y + 5.0, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(cannon, "rotation", 0.12, 0.25)
	t.parallel().tween_property(body, "modulate", Color(0.5, 0.46, 0.5), 0.6)
	await t.finished
	barrier.queue_free()
	defeated.emit()
