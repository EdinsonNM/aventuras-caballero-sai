extends CharacterBody2D
## Dragón Mecánico, jefe del nivel 7. Pelea en una azotea bajo la tormenta;
## solo la cabeza (dragon_part.gd) recibe daño, el cuerpo es blindaje.
## Primera forma, volando:
##   - bolas de fuego (dragon_fireball.gd), que la espada apaga;
##   - baja y echa fuego a ras del suelo: hay que subirse a algo. Al terminar
##     descansa con la cabeza abajo;
##   - cruza la azotea volando, por abajo o por arriba (franja roja de aviso);
##   - llama a los rayos: caen donde está la marca y el último, como es de
##     metal, le da a él, que cae mareado un buen rato.
## Segunda forma: al vaciar la barra pierde las alas y aparece otra. A pie,
##   muerde (y se le clavan los dientes), salta de lado a lado con ondas de
##   choque, echa fuego y sigue llamando a los rayos.
## Tercera forma: al vaciar la segunda enciende los propulsores y rompe la
##   azotea (dragon_sky.gd). La pelea sigue en el aire: Sai se cuelga de las
##   cuerdas de unos globos y salta de ahí a pegarle en la cabeza. El dragón
##   lanza bolas, quema la cuerda donde está Sai y embiste por abajo o por
##   arriba; tras quemar o embestir se recalienta y deja la cabeza a mano.
## Suelta una poción en cada cambio. Las posiciones son locales a la arena.

signal hp_changed(hp: int, max_hp: int)
signal phase_changed(phase: int)
signal defeated
## Empieza la segunda forma, con su propia barra de vida.
signal form_changed(title: String)

const DIR := "res://assets/sprites/boss/dragon/"
const HEAD := preload(DIR + "head.png")
const BODY := preload(DIR + "body.png")
const WING := preload(DIR + "wing.png")
const NECK := preload(DIR + "neck.png")
const TAIL := preload(DIR + "tail.png")
const LEG := preload(DIR + "leg.png")
const PART := preload("res://scripts/boss/dragon_part.gd")
const BALL := preload("res://scripts/props/dragon_fireball.gd")
const STRIKE := preload("res://scripts/castle/lightning_strike.gd")
const WAVE := preload("res://scripts/props/shockwave.gd")
const POTION := preload("res://scenes/health_potion.tscn")
const SKY := preload("res://scripts/boss/dragon_sky.gd")
const V := preload("res://scripts/boss/boss_voice.gd")
const WHO := "Dragón Mecánico"
const COLOR := Color(1.0, 0.6, 0.45)
const SAI_COLOR := Color(0.6, 0.85, 1.0)
const ROAR := "res://assets/sounds/boss/dragon_rugido.wav"
const FLAME := "res://assets/sounds/castle/llamarada.wav"

## Puntos del dibujo respecto al centro del cuerpo, mirando a la derecha.
const NECK_AT := Vector2(38, -13)
const TAIL_AT := Vector2(-42, 0)
const WING_AT := Vector2(0, -20)
const HIPS := [Vector2(26, 14), Vector2(-18, 14)]
const MOUTH := Vector2(46, 4)
const RINGS := 7
const TAIL_RINGS := 8
## Altura del centro del cuerpo cuando está de pie, y volando.
const STAND_Y := -46.0
const HOVER_Y := -112.0
## Cabeza: en alto, y a ras del suelo.
const HEAD_UP := Vector2(74, -46)
const HEAD_LOW := Vector2(84, 28)
## Lo que se acerca a los bordes de la arena.
const EDGE := 52.0
## Con los pies más arriba de esto el fuego del suelo no quema.
const FIRE_TOP := -40.0
const DIVE_LOW := -42.0
const DIVE_HIGH := -114.0
## En el aire: embestida por abajo o por arriba, y altura a la que descansa.
const SKY_LOW := -26.0
const SKY_HIGH := -128.0
const SKY_REST_Y := -88.0
## Mareado se recupera antes si ya ha recibido este daño.
const STUN_LIMIT := 11

@export var max_hp := 26
@export var rage_hp := 32
@export var sky_hp := 18
## Límites de la arena (x local); los pone el nivel.
@export var arena_left := 8.0
@export var arena_right := 376.0

enum { SLEEP, ENTER, HOVER, BALLS, FIRE_GO, FIRE_WARN, FIRE, REST, DIVE_GO, DIVE_WARN, DIVE,
	STORM_GO, STORM, FALL, STUN, ROAR_UP, BREAK, STAND, WALK, BITE_WARN, BITE, STUCK, LEAP_WARN, LEAP,
	RISE, SMASH, AIM, SCORCH, TIRED, DEAD }
## Quieto en el suelo y sin peligro: el momento de pegarle.
const OPEN := [REST, STUN, STUCK, BREAK, RISE, SMASH, DEAD, SLEEP]

var mode := SLEEP
var hp := 26
var phase := 1
var form := 1
var timer := 0.0
var dead := false
var face := -1
var last_attack := ""
var bag := []
var shots_left := 0
var strikes := 0
var dives := 0
var dive_y := DIVE_LOW
var stun_taken := 0
var clank_cd := 0.0
var clanks := 0
var hinted := false
var calmed := false
var leap_from := Vector2.ZERO
var leap_to := Vector2.ZERO
var life_t := 0.0
var flap_t := 0.0
var smoke_t := 0.0
## Punto (local, mirando a la derecha) donde está y a donde va la nuca.
var head_at := HEAD_UP
var head_goal := HEAD_UP
var head_speed := 7.0
var flame := 0.0

var body: Node2D
var torso: Sprite2D
var head: Sprite2D
var wings: Array[Node2D] = []
var rings: Array[Sprite2D] = []
var tail: Array[Sprite2D] = []
var legs: Array[Sprite2D] = []
var part: CharacterBody2D
var warning: Polygon2D
var fire: Node2D
var barrier: StaticBody2D
## Solo en la tercera forma: los globos, y la cuerda que va a quemar.
var sky: Node2D
var rope: Node2D


func _ready() -> void:
	add_to_group("jefes")
	hp = max_hp
	collision_layer = 0
	collision_mask = 0
	z_index = 3
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(86, 46)
	cs.shape = r
	add_child(cs)
	body = Node2D.new()
	add_child(body)
	_wing(-2)
	for i in TAIL_RINGS:
		tail.append(_sprite(NECK))
		tail[i].scale = Vector2.ONE * lerpf(1.0, 0.55, float(i) / TAIL_RINGS)
	tail.append(_sprite(TAIL))
	for at: Vector2 in HIPS:
		var l := _sprite(LEG)
		l.hframes = 2
		l.position = at + Vector2(3, 14)
		legs.append(l)
	torso = _sprite(BODY)
	torso.vframes = 2
	_wing(1)
	for i in RINGS:
		rings.append(_sprite(NECK))
	head = _sprite(HEAD)
	head.hframes = 4
	head.offset = Vector2(22, -4)
	part = CharacterBody2D.new()
	part.set_script(PART)
	part.boss = self
	add_child(part)
	# Franja roja que avisa de por dónde va a pasar o a quemar.
	warning = Polygon2D.new()
	warning.color = Color(1.0, 0.2, 0.12, 0.24)
	warning.visible = false
	warning.z_index = -2
	get_parent().add_child.call_deferred(warning)
	fire = Node2D.new()
	fire.z_index = 2
	fire.draw.connect(_draw_fire)
	add_child(fire)
	body.visible = false
	position = Vector2(arena_right + 160.0, -210.0)


func _sprite(tex: Texture2D) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	body.add_child(s)
	return s


## El ala se abre hacia atrás: el dibujo va del revés.
func _wing(z: int) -> void:
	var w := Node2D.new()
	w.position = WING_AT + (Vector2(10, -3) if z < 0 else Vector2.ZERO)
	w.scale.x = -1.0
	if z < 0:
		w.modulate = Color(0.62, 0.6, 0.72)
	var s := Sprite2D.new()
	s.texture = WING
	s.hframes = 5
	s.position = Vector2(44, -8)
	w.add_child(s)
	body.add_child(w)
	wings.append(w)


# ====== ENTRADA ======

func awaken() -> void:
	if mode != SLEEP:
		return
	barrier = StaticBody2D.new()
	barrier.collision_layer = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(16, 500)
	cs.shape = r
	barrier.add_child(cs)
	barrier.position = Vector2(arena_right + 8.0, -200)
	get_parent().add_child.call_deferred(barrier)
	mode = ENTER
	timer = 0.9
	body.visible = true
	hp_changed.emit(hp, max_hp)
	Fx.shake(2.5, 1.0)
	V.sfx(self, ROAR, -2.0, 0.85)


# ====== CADA CUADRO ======

func _rate() -> float:
	if form == 3:
		return 1.15
	return 1.3 if phase == 2 or form == 2 else 1.0


func _physics_process(delta: float) -> void:
	timer -= delta
	clank_cd -= delta
	if mode == SLEEP or dead:
		return
	life_t += delta
	match mode:
		ENTER:
			if timer <= 0.0 and _go(Vector2(_side_x(1), HOVER_Y), 260.0, delta):
				V.sfx(self, ROAR, 0.0)
				Fx.shake(4.0, 0.5)
				V.say(self, WHO, "¡GRRAAAOR! ¡INTRUSO EN LOS TECHOS!", COLOR, 1.7)
				V.say(self, "Sai", "¡Un dragón de metal! Tengo que darle en la cabeza.", SAI_COLOR, 2.2)
				collision_layer = 4
				part.collision_layer = 4
				_ready_up(2.0)
		HOVER:
			_look()
			_go(Vector2(_side_x(_side()), HOVER_Y + sin(life_t * 2.6) * 6.0), 90.0 if form == 1 else 170.0, delta)
			if timer <= 0.0:
				_choose()
		STAND:
			_look()
			if timer <= 0.0:
				_choose()
		BALLS:
			_balls()
		FIRE_GO:
			if _go(Vector2(_side_x(_side()), STAND_Y), 190.0, delta):
				_fire_warn()
		FIRE_WARN:
			flame = 0.0
			if timer <= 0.0:
				mode = FIRE
				timer = 1.5
				warning.visible = false
				Fx.shake(3.0, 1.2)
				V.sfx(self, FLAME, 0.0, 0.75)
				V.sfx(self, FLAME, -3.0, 0.55)
		FIRE:
			flame = move_toward(flame, 1.0, delta * 4.0)
			_burn()
			if timer <= 0.0:
				mode = REST
				timer = 1.9 / _rate()
				V.sfx(self, "robot_vapor", -4.0)
		REST:
			flame = move_toward(flame, 0.0, delta * 5.0)
			if timer <= 0.0:
				_ready_up(0.9)
		DIVE_GO:
			if _go(Vector2(_side_x(_side()) + _side() * 190.0, -150.0), 300.0, delta):
				_dive_warn()
		DIVE_WARN:
			if timer <= 0.0:
				mode = DIVE
				warning.visible = false
				position.y = dive_y
				V.sfx(self, "res://assets/sounds/castle/picado.wav", 0.0, 0.7)
		DIVE:
			_dive(delta)
		STORM_GO:
			var at := Vector2(clampf(position.x, arena_left + 110.0, arena_right - 110.0), -140.0 if form == 1 else STAND_Y)
			if form == 2 or _go(at, 170.0, delta):
				_storm_start()
		STORM:
			_storm()
		FALL:
			velocity.y += 900.0 * delta
			position.y = minf(position.y + velocity.y * delta, STAND_Y)
			if position.y >= STAND_Y:
				_stun()
		STUN:
			if randf() < 0.3:
				Fx.hit_spark(get_parent(), position + Vector2(randf_range(-40, 40), randf_range(-30, 20)))
			if timer <= 0.0:
				_recover()
		ROAR_UP:
			if timer <= 0.0:
				_ready_up(0.5)
		BREAK:
			position.y = move_toward(position.y, STAND_Y, 260.0 * delta)
		RISE:
			velocity.y = move_toward(velocity.y, -420.0, 700.0 * delta)
			position += velocity * delta
		SMASH:
			_smash(delta)
		AIM:
			_aim(delta)
		SCORCH:
			_scorch(delta)
		TIRED:
			_look()
			if _go(Vector2(_side_x(_side()), SKY_REST_Y), 240.0, delta):
				mode = REST
				timer = 3.0
				V.sfx(self, "robot_vapor", -4.0)
		WALK:
			_walk(delta)
		BITE_WARN:
			if timer <= 0.0:
				_bite()
		BITE:
			_bite_hits()
			if timer <= 0.0:
				_bite_end()
		STUCK:
			if timer <= 0.0:
				_ready_up(0.7)
		LEAP_WARN:
			if timer <= 0.0:
				mode = LEAP
				timer = 0.85
				leap_from = position
				leap_to = Vector2(_side_x(-_side()), STAND_Y)
				V.sfx(self, "embestida", -2.0, 1.1)
		LEAP:
			var k := clampf(1.0 - timer / 0.85, 0.0, 1.0)
			position = leap_from.lerp(leap_to, k) - Vector2(0, sin(k * PI) * 92.0)
			if k >= 1.0:
				_land()
	head_at = head_at.lerp(head_goal, 1.0 - exp(-head_speed * delta))
	part.position = Vector2((head_at.x + 24.0) * face, head_at.y - 2.0)
	_contact()


func _process(delta: float) -> void:
	if mode == SLEEP:
		return
	_draw_body(delta)
	fire.queue_redraw()


## Vuela hacia un punto; true al llegar.
func _go(at: Vector2, top: float, delta: float) -> bool:
	velocity = velocity.lerp(((at - position) * 4.0).limit_length(top), 1.0 - exp(-7.0 * delta))
	position += velocity * delta
	return position.distance_to(at) < 9.0


## En qué lado de la arena está: -1 izquierda, 1 derecha.
func _side() -> int:
	return 1 if position.x > (arena_left + arena_right) / 2.0 else -1


func _side_x(side: int) -> float:
	return arena_right - EDGE if side > 0 else arena_left + EDGE


func _look() -> void:
	face = -_side()


func _player() -> Node2D:
	return get_tree().get_first_node_in_group("jugador") as Node2D


## Sai, en coordenadas de la arena.
func _prey() -> Vector2:
	var p := _player()
	return p.global_position - get_parent().global_position if p else Vector2(arena_left, -8)


func mouth() -> Vector2:
	return position + Vector2((head_at.x + MOUTH.x) * face, head_at.y + MOUTH.y)


# ====== ATAQUES ======

## Vuelve a su postura y espera antes del siguiente ataque.
func _ready_up(wait: float) -> void:
	mode = STAND if form == 2 else HOVER
	timer = wait / _rate()
	head_goal = HEAD_UP
	head_speed = 7.0
	flame = 0.0
	warning.visible = false
	velocity = Vector2.ZERO


func _choose() -> void:
	# Al azar, pero usa todos sus ataques antes de repetir.
	if bag.is_empty():
		match form:
			1: bag = ["balls", "fire", "dive", "storm"]
			2: bag = ["bite", "leap", "fire", "storm", "bite", "leap"]
			3: bag = ["scorch", "dive", "balls"]
		bag.shuffle()
		if bag[0] == last_attack:
			bag.reverse()
	start_attack(bag.pop_front())


func start_attack(what: String) -> void:
	last_attack = what
	match what:
		"balls":
			mode = BALLS
			shots_left = 3 if phase == 1 or form == 3 else 5
			timer = 0.7
			V.sfx(self, "robot_apunta", -5.0, 0.7)
		"fire":
			mode = FIRE_GO
			if form == 2:
				_fire_warn()
		"dive":
			mode = DIVE_GO
			dives = 2 if form == 3 else phase
			V.sfx(self, ROAR, -4.0, 1.2)
		"scorch":
			mode = AIM
			timer = 1.2
			rope = sky.near(_prey())
			V.sfx(self, "res://assets/sounds/robot_carga.wav", -4.0, 0.7)
		"storm":
			mode = STORM_GO
		"bite":
			mode = WALK
			timer = 2.6
		"leap":
			mode = LEAP_WARN
			timer = 0.7 / _rate()
			head_goal = Vector2(66, 6)
			V.sfx(self, "robot_servo", -4.0, 0.7)


func _balls() -> void:
	var goal := (_prey() - position) * Vector2(face, 1)
	head_goal = Vector2(78, clampf(goal.y * 0.35, -46.0, 0.0))
	if timer > 0.0:
		return
	if shots_left <= 0:
		_ready_up(1.3)
		return
	shots_left -= 1
	timer = 0.75 / _rate() if shots_left > 0 else 0.5
	var b := Area2D.new()
	b.set_script(BALL)
	b.speed = 125.0 * _rate()
	b.position = mouth()
	get_parent().add_child(b)
	b.launch(_prey() - b.position)
	head_at.x -= 10.0
	Fx.puff(get_parent(), mouth(), Color(1.0, 0.7, 0.35))
	V.sfx(self, FLAME, -6.0, 1.3)


func _strip(from_x: float, to_x: float, top: float, bottom: float) -> void:
	warning.polygon = PackedVector2Array([Vector2(from_x, top), Vector2(to_x, top), Vector2(to_x, bottom), Vector2(from_x, bottom)])
	warning.visible = true


func _fire_warn() -> void:
	_look()
	mode = FIRE_WARN
	timer = 1.15 / _rate()
	head_goal = HEAD_LOW
	_strip(arena_left, arena_right, -30.0, -1.0)
	V.sfx(self, "res://assets/sounds/robot_carga.wav", -4.0, 0.7)


## Todo el suelo, desde la boca hasta el otro lado.
func _burn() -> void:
	if flame < 0.5:
		return
	var p := _prey()
	if (p.x - mouth().x) * face > -14.0 and p.y > FIRE_TOP:
		_player().take_hit(1, position + get_parent().global_position)


func _dive_warn() -> void:
	mode = DIVE_WARN
	timer = 1.0 / _rate()
	dive_y = ([DIVE_LOW, DIVE_HIGH] if form == 1 else [SKY_LOW, SKY_HIGH]).pick_random()
	_strip(arena_left, arena_right, dive_y - 32.0, dive_y + 34.0)
	head_goal = Vector2(82, -4)
	V.sfx(self, "robot_alarma", -7.0, 1.2)


func _dive(delta: float) -> void:
	velocity = Vector2(face * (400.0 * _rate() if form == 1 else 380.0), 0)
	position += velocity * delta
	if form == 1 and dive_y == DIVE_LOW and position.x > arena_left and position.x < arena_right:
		Fx.dust(get_parent(), Vector2(position.x, 0), 3)
	var out := arena_right + 150.0 if face > 0 else arena_left - 150.0
	if (position.x - out) * face < 0.0:
		return
	dives -= 1
	face = -face
	if dives > 0:
		_dive_warn()
	elif form == 3:
		_tire()
	else:
		position.y = HOVER_Y
		_ready_up(1.6)


func _storm_start() -> void:
	mode = STORM
	_look()
	head_goal = Vector2(56, -64)
	strikes = 4 if phase == 1 and form == 1 else 6
	timer = 1.0
	V.sfx(self, ROAR, 0.0, 0.9)
	Fx.shake(4.0, 0.8)
	if not hinted:
		V.say(self, WHO, "¡RAYOS! ¡OBEDEZCAN!", COLOR, 1.3)


func _storm() -> void:
	if timer > 0.0:
		return
	if strikes > 0:
		# Uno sí y uno no va a por Sai.
		var x := _prey().x if strikes % 2 == 0 else randf_range(arena_left + 20.0, arena_right - 20.0)
		strikes -= 1
		_strike(Vector2(clampf(x, arena_left + 12.0, arena_right - 12.0), 0), 0.95 / _rate())
		timer = 0.55 / _rate() if strikes > 0 else 1.5
		return
	# El último lo atrae él: es de metal.
	_strike(position + Vector2(0, -20), 0.05)
	Fx.shake(6.0, 0.5)
	for s: Sprite2D in [torso, head]:
		Fx.flash(s, Color(3, 3, 4), 0.4)
	V.sfx(self, "robot_apagado", -3.0, 1.3)
	flame = 0.0
	velocity = Vector2.ZERO
	mode = FALL
	if not hinted:
		hinted = true
		V.say(self, "Sai", "¡Es de metal, los rayos le caen a él! ¡Ahora, a la cabeza!", SAI_COLOR, 2.2)


func _strike(at: Vector2, warn: float) -> void:
	var s := Area2D.new()
	s.set_script(STRIKE)
	s.once = true
	s.warn_time = warn
	s.height = 260.0
	s.position = at
	get_parent().add_child(s)


func _stun() -> void:
	mode = STUN
	timer = 3.6
	stun_taken = 0
	head_goal = HEAD_LOW + Vector2(4, 0)
	head_speed = 12.0
	Fx.shake(6.0, 0.4)
	V.sfx(self, "golpe_suelo", 0.0, 0.8)
	for i in 7:
		Fx.dust(get_parent(), Vector2(position.x - 48 + i * 16, 0), 3)


func _recover() -> void:
	mode = ROAR_UP
	timer = 0.7
	head_goal = HEAD_UP
	V.sfx(self, ROAR, -3.0, 1.1)


# ------ en el aire ------

## Recalentado: vuelve a su lado con la cabeza a la altura de las cuerdas.
func _tire() -> void:
	mode = TIRED
	flame = 0.0
	warning.visible = false
	head_goal = HEAD_LOW + Vector2(0, 8)
	head_speed = 5.0


## Franja roja en la cuerda donde está Sai: hay que saltar a otra.
func _aim(delta: float) -> void:
	_look()
	_go(Vector2(_side_x(_side()), HOVER_Y), 90.0, delta)
	if not is_instance_valid(rope):
		_ready_up(0.5)
		return
	var x := rope.position.x
	_strip(x - 15.0, x + 15.0, rope.position.y - 4.0, rope.position.y + rope.length + 16.0)
	_head_to(rope.position + Vector2(0, 40))
	if timer <= 0.0:
		mode = SCORCH
		timer = 0.8
		warning.visible = false
		rope.burn()
		Fx.shake(3.0, 0.7)
		V.sfx(self, FLAME, 0.0, 0.75)


func _scorch(delta: float) -> void:
	flame = move_toward(flame, 1.0, delta * 6.0)
	var at := rope.position
	_head_to(at + Vector2(0, 40))
	var p := _prey()
	if flame > 0.6 and absf(p.x - at.x) < 17.0 and p.y > at.y and p.y < at.y + rope.length + 20.0:
		_player().take_hit(1, position + get_parent().global_position)
	if timer <= 0.0:
		_tire()


## Estira el cuello hacia un punto de la arena sin llegar a tocarlo.
func _head_to(at: Vector2) -> void:
	var d := (at - position) * Vector2(face, 1)
	head_goal = Vector2(clampf(d.x - 70.0, 60.0, 88.0), clampf(d.y - 12.0, -40.0, 34.0))


# ------ a pie ------

func _walk(delta: float) -> void:
	var p := _prey()
	if absf(p.x - position.x) > 30.0:
		face = 1 if p.x > position.x else -1
	var gap := absf(p.x - position.x)
	if gap < 128.0 or timer <= 0.0:
		mode = BITE_WARN
		timer = 0.62 / _rate()
		head_goal = Vector2(44, -34)
		V.sfx(self, "robot_servo", -3.0, 1.2)
		return
	position.x = clampf(position.x + face * 85.0 * delta, arena_left + EDGE, arena_right - EDGE)
	if fmod(life_t, 0.4) < delta:
		Fx.shake(2.0, 0.1)
		V.sfx(self, "golpe_suelo", -12.0, 1.3)


func _bite() -> void:
	mode = BITE
	timer = 0.3
	head_speed = 26.0
	var p := _prey() - position
	head_goal = Vector2(clampf(p.x * face - 24.0, 66.0, 112.0), clampf(p.y, -62.0, HEAD_LOW.y))
	V.sfx(self, "embestida", -3.0, 1.5)


func _bite_hits() -> void:
	var d := _prey() - (position + part.position)
	if absf(d.x) < 34.0 and absf(d.y) < 24.0:
		_player().take_hit(1, position + get_parent().global_position)


func _bite_end() -> void:
	mode = STUCK
	timer = 1.5 / _rate()
	V.sfx(self, "choque_pared", -4.0, 1.4)
	Fx.shake(3.0, 0.2)
	head_goal = Vector2(head_goal.x, HEAD_LOW.y)
	Fx.debris(get_parent(), Vector2(mouth().x, -4), Color(0.6, 0.6, 0.66))


func _land() -> void:
	position = leap_to
	Fx.shake(6.0, 0.4)
	V.sfx(self, "golpe_suelo", 0.0, 0.7)
	for dir in [-1.0, 1.0]:
		var w := Area2D.new()
		w.set_script(WAVE)
		w.dir = dir
		w.speed = 165.0
		w.tones = [Color("c23a2a"), Color("ff9a3a"), Color("e8662c"), Color("ffe9a8")]
		w.min_x = get_parent().global_position.x + arena_left
		w.max_x = get_parent().global_position.x + arena_right
		w.position = Vector2(position.x + dir * 40.0, 0)
		get_parent().add_child(w)
	face = -_side()
	_ready_up(1.5)


## El cuerpo solo hace daño cuando se mueve o está en guardia en el suelo.
func _contact() -> void:
	if mode in OPEN or mode in [ENTER, HOVER, BALLS, DIVE_GO, DIVE_WARN, STORM_GO, FALL, ROAR_UP]:
		return
	if mode in [AIM, SCORCH, TIRED] or form == 1 and mode == STORM:
		return
	var half := Vector2(86, 37) if mode == DIVE else Vector2(38, 26)
	var d := _prey() - position
	if absf(d.x) < half.x and absf(d.y) < half.y:
		_player().take_hit(1, position + get_parent().global_position)


# ====== DAÑO ======

## Golpes en el cuerpo: rebotan.
func take_damage(_amount: int, from_pos: Vector2) -> void:
	if dead or clank_cd > 0.0 or mode in [SLEEP, ENTER]:
		return
	clank_cd = 0.3
	clanks += 1
	Fx.hit_spark(get_parent(), from_pos - get_parent().global_position)
	V.sfx(self, "res://assets/sounds/escudo_golpe.wav", -5.0, 0.8)
	if clanks % 5 == 0:
		V.say(self, "Sai", "¡El cuerpo es muy duro! ¡A la cabeza!", SAI_COLOR, 1.6, false)


func hit_head(amount: int, _from_pos: Vector2) -> void:
	if dead or mode in [SLEEP, ENTER, BREAK, RISE, SMASH]:
		return
	hp = maxi(0, hp - amount)
	hp_changed.emit(hp, max_hp)
	clank_cd = 0.3
	Fx.flash(head, Color(3.0, 2.4, 2.2), 0.12)
	Fx.hit_spark(get_parent(), position + part.position)
	Fx.shake(2.5, 0.15)
	V.sfx(self, "robot_golpe", -2.0, 1.0)
	if hp <= 0:
		if form == 1:
			_lose_wings()
		elif form == 2:
			_take_off()
		else:
			_die()
		return
	if mode == STUN:
		stun_taken += amount
		if stun_taken >= STUN_LIMIT:
			_recover()
	if form == 1 and phase == 1 and hp <= max_hp / 2:
		phase = 2
		phase_changed.emit(2)
		bag.clear()
		V.say(self, WHO, "¡MÁS FUEGO! ¡MÁS RAYOS!", COLOR, 1.4)
		_drop_potion()
	elif form > 1 and not calmed and hp <= max_hp / 2:
		calmed = true
		_drop_potion()


func _clear_shots() -> void:
	for g in ["fuego_dragon", "ondas_choque"]:
		for o in get_tree().get_nodes_in_group(g):
			o.queue_free()
	for c in get_parent().get_children():
		if c.get_script() == STRIKE:
			c.queue_free()


## Las alas salen volando y cae a la azotea: segunda barra de vida.
func _lose_wings() -> void:
	_clear_shots()
	_ready_up(0.0)
	form = 2
	mode = BREAK
	bag.clear()
	head_goal = HEAD_LOW
	Fx.shake(6.0, 1.0)
	V.sfx(self, "robot_apagado", -3.0, 1.2)
	V.say(self, WHO, "¡MIS ALAS! ¡GRRR...!", COLOR, 1.4)
	for k in 6:
		get_tree().create_timer(0.14 * k, false).timeout.connect(func():
			Fx.explosion(get_parent(), position + Vector2(randf_range(-40, 40), randf_range(-40, 0)), 22.0, false)
			V.sfx(self, "res://assets/sounds/explosion.wav", -7.0, randf_range(0.7, 1.0)))
	for i in wings.size():
		var t := create_tween()
		t.tween_interval(0.3 + 0.25 * i)
		t.tween_property(wings[i], "position", Vector2(-150 - 60 * i, -260), 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(wings[i], "rotation", 5.0 + i, 1.2)
		t.tween_callback(wings[i].hide)
	await get_tree().create_timer(2.3, false).timeout
	max_hp = rage_hp
	hp = rage_hp
	form_changed.emit(WHO + ": ¡sin alas!")
	hp_changed.emit(hp, max_hp)
	head_goal = HEAD_UP
	V.sfx(self, ROAR, 1.0, 0.8)
	Fx.shake(5.0, 0.7)
	V.say(self, "Sai", "¡Ya no puede volar! ¡Cuidado con los dientes!", SAI_COLOR, 1.8)
	_drop_potion()
	# De vuelta a su lado antes de seguir.
	leap_from = position
	leap_to = Vector2(_side_x(_side()), STAND_Y)
	_ready_up(1.6)
	create_tween().tween_property(self, "position:x", leap_to.x, 0.9)


## Tercera barra: enciende los propulsores, sube y se deja caer contra la
## azotea, que se rompe. Mientras tanto llegan los globos.
func _take_off() -> void:
	_clear_shots()
	_ready_up(0.0)
	form = 3
	mode = BREAK
	calmed = false
	bag.clear()
	head_goal = HEAD_LOW
	Fx.shake(6.0, 1.0)
	V.sfx(self, "robot_apagado", -3.0, 1.1)
	V.say(self, WHO, "¡SI YO CAIGO... TÚ CAES CONMIGO!", COLOR, 1.7)
	sky = SKY.new()
	sky.name = "Cielo"
	sky.arena_left = arena_left
	sky.arena_right = arena_right
	get_parent().add_child(sky)
	await get_tree().create_timer(1.3, false).timeout
	mode = RISE
	velocity = Vector2.ZERO
	head_goal = HEAD_UP
	V.sfx(self, ROAR, 0.0, 0.9)
	V.sfx(self, "robot_misil", 0.0, 0.6)
	Fx.shake(4.0, 0.8)
	V.say(self, "Sai", "¡Vienen los globos del pueblo! ¡A las cuerdas!", SAI_COLOR, 2.0)
	await get_tree().create_timer(1.9, false).timeout
	mode = SMASH
	position = Vector2((arena_left + arena_right) / 2.0 - face * 20.0, -330.0)
	velocity = Vector2(0, 500)
	head_goal = Vector2(82, 20)


func _smash(delta: float) -> void:
	var was := position.y
	position += velocity * delta
	if was < STAND_Y and position.y >= STAND_Y:
		sky.break_roof()
		Fx.shake(8.0, 0.9)
		V.sfx(self, "golpe_suelo", 2.0, 0.6)
		V.sfx(self, "res://assets/sounds/castle/derrumbe.wav", 0.0)
	if position.y < 330.0:
		return
	# Sale otra vez por un lado, volando con los propulsores.
	hp = sky_hp
	max_hp = sky_hp
	form_changed.emit(WHO + ": ¡a propulsión!")
	hp_changed.emit(hp, max_hp)
	position = Vector2(arena_right + 150.0, 40.0)
	V.sfx(self, ROAR, 1.0, 0.8)
	_drop_potion(-88.0)
	_drop_potion(88.0)
	_ready_up(2.4)


func _drop_potion(dx := 0.0) -> void:
	var potion: Node2D = POTION.instantiate()
	potion.position = Vector2((arena_left + arena_right) / 2.0 + dx, -2.0 if form < 3 else -66.0)
	get_parent().add_child.call_deferred(potion)
	Fx.puff(get_parent(), potion.position, Color(1.0, 0.6, 0.7))


func _die() -> void:
	dead = true
	mode = DEAD
	flame = 0.0
	warning.visible = false
	get_tree().call_group("dialogo_jefe", "hush")
	_clear_shots()
	set_deferred("collision_layer", 0)
	part.set_deferred("collision_layer", 0)
	Fx.shake(6.0, 1.6)
	V.sfx(self, "robot_apagado", 0.0, 0.7)
	for i in 11:
		get_tree().create_timer(0.17 * i, false).timeout.connect(func():
			Fx.explosion(get_parent(), position + Vector2(randf_range(-60, 60), randf_range(-40, 35)), randf_range(16.0, 32.0), false)
			V.sfx(self, "res://assets/sounds/explosion.wav", -7.0, randf_range(0.6, 1.0)))
	var t := create_tween()
	# El último rayo de la tormenta lo derriba y se pierde en la niebla.
	_strike(position + Vector2(0, -20), 0.05)
	t.tween_property(self, "head_at", Vector2(84, 34), 0.5)
	t.parallel().tween_property(body, "modulate", Color(0.46, 0.44, 0.52), 0.9)
	t.tween_interval(0.5)
	t.tween_property(self, "position:y", 340.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	body.visible = false
	sky.calm = true
	barrier.queue_free()
	V.say(self, "Sai", "¡Lo logré! ¡Y la tormenta se va!", SAI_COLOR, 2.2)
	defeated.emit()


# ====== DIBUJO ======

func _draw_body(delta: float) -> void:
	body.scale.x = face
	var ground := position.y > STAND_Y - 6.0 and form < 3
	var walk := mode == WALK
	torso.frame = 1 if phase == 2 or form == 2 else 0
	torso.position.y = 0.0 if not ground else sin(life_t * (12.0 if walk else 3.0)) * 1.2
	body.rotation = lerpf(body.rotation, face * (0.14 if mode == LEAP_WARN else 0.0), 0.2)
	for i in legs.size():
		legs[i].frame = 0 if ground else 1
		var step := sin(life_t * 14.0 + i * PI) if walk else 0.0
		legs[i].position = HIPS[i] + Vector2(3 + step * 5.0, 14 - maxf(step, 0.0) * 3.0)
	# Alas: aletea al volar, planea al cruzar y las deja caer mareado.
	if form == 1:
		var f := 0
		if mode in [STUN, FALL]:
			f = 4
		elif mode in [DIVE, FIRE_WARN, FIRE, REST]:
			f = 1
		else:
			flap_t += delta * (9.0 if mode in [DIVE_GO, STORM, ENTER] else 6.5)
			f = [0, 1, 2, 3, 4, 3, 2, 1][int(flap_t) % 8]
			torso.position.y = -2.0 + f
		for w in wings:
			(w.get_child(0) as Sprite2D).frame = f
	# Cuello: una curva de la espalda a la nuca.
	var a := NECK_AT + Vector2(0, torso.position.y)
	var c := Vector2(lerpf(a.x, head_at.x, 0.45), minf(a.y, head_at.y) - 16.0)
	for i in RINGS:
		var k := float(i) / (RINGS - 1)
		rings[i].position = a.lerp(c, k).lerp(c.lerp(head_at, k), k)
	head.position = head_at + (Vector2(randf_range(-1, 1), randf_range(-1, 1)) if mode in [FIRE, BITE_WARN] else Vector2.ZERO)
	head.rotation = clampf((head_at.y - 10.0) * 0.004, -0.3, 0.12)
	if mode in [STUN, DEAD, BREAK]:
		head.frame = 3
	elif mode in [FIRE_WARN, FIRE, AIM, SCORCH] or mode == BALLS and timer < 0.35:
		head.frame = 2
	elif mode in [STORM, BITE_WARN, BITE, DIVE, ROAR_UP, ENTER]:
		head.frame = 1
	else:
		head.frame = 0
	# Cola: ondula, y en el suelo no lo atraviesa.
	var prev := TAIL_AT
	for i in TAIL_RINGS + 1:
		var wave := sin(life_t * 3.0 - i * 0.6) * (2.0 + i * 1.5)
		var at := TAIL_AT + Vector2(-9.0 * i, i * (2.2 if ground else -0.6) + wave)
		at.y = minf(at.y, STAND_Y * -1.0 - 6.0)
		tail[i].position = at
		if i == TAIL_RINGS:
			tail[i].position.x -= 6.0
			tail[i].rotation = clampf((prev - at).angle(), -0.6, 0.6)
		prev = at
	smoke_t -= delta
	if smoke_t <= 0.0 and (phase == 2 or form == 2):
		smoke_t = 0.2
		Fx.puff(get_parent(), position + Vector2(randf_range(-30, 30), -26), Color(0.4, 0.38, 0.46, 0.5))
	if warning.visible:
		warning.modulate.a = 0.6 + 0.4 * sin(life_t * 28.0)


## La llamarada: círculos que crecen desde la boca hasta el otro lado.
func _draw_fire() -> void:
	if form == 3 and mode != BREAK and not dead:
		_draw_jets()
	if flame <= 0.02:
		return
	var from := mouth() - position
	if mode == SCORCH:
		_draw_scorch(from)
		return
	var far := (arena_right if face > 0 else arena_left) - position.x
	var reach := absf(far - from.x) * flame
	for layer in [[1.0, Color("d63e24")], [0.72, Color("ff862a")], [0.45, Color("ffcc54")], [0.2, Color("fffac8")]]:
		var x := 0.0
		var i := 0
		while x < reach:
			var k := x / 300.0
			var r: float = (7.0 + minf(k * 40.0, 11.0) + sin(life_t * 31.0 + i * 1.9) * 2.6) * layer[0]
			var y: float = minf(from.y + sin(life_t * 23.0 - i * 0.9) * 3.0, -position.y - r * 0.8)
			fire.draw_circle(Vector2(from.x + face * x, y).round(), r, Color(layer[1], 0.9 if layer[0] < 1.0 else 0.75))
			x += 9.0
			i += 1


## Propulsores de los pies y del lomo.
func _draw_jets() -> void:
	var push := 1.5 if mode in [RISE, DIVE] else 1.0
	for at: Vector2 in [HIPS[0] + Vector2(2, 28), HIPS[1] + Vector2(2, 28), Vector2(-48, 4)]:
		var dir := Vector2(0, 1) if at.x > -40.0 else Vector2(-face, 0.2)
		for k in 6:
			var r := (6.5 - k) * (0.85 + 0.25 * sin(life_t * 40.0 + k * 2.0 + at.x))
			var c: Color = [Color("fffac8"), Color("ffcc54"), Color("ff862a"), Color("ff862a"), Color("d63e24"), Color("d63e24")][k]
			fire.draw_circle((Vector2(at.x * face, at.y) + dir * k * 5.0 * push).round(), maxf(r, 1.0), Color(c, 0.9 - k * 0.1))


## Chorro de fuego desde la boca hasta la cuerda, que arde de arriba abajo.
func _draw_scorch(from: Vector2) -> void:
	var at := rope.position - position
	var goal := at + Vector2(0, 40)
	for layer in [[1.0, Color("d63e24")], [0.7, Color("ff862a")], [0.4, Color("ffcc54")]]:
		for i in 14:
			var k := i / 13.0
			if k <= flame:
				fire.draw_circle(from.lerp(goal, k).round() + Vector2(0, sin(life_t * 25.0 - i) * 2.0), (5.0 + k * 7.0) * layer[0], Color(layer[1], 0.85))
		if flame > 0.6:
			for i in 9:
				fire.draw_circle((at + Vector2(sin(life_t * 21.0 + i * 1.7) * 4.0, i * 9.0)).round(), 11.0 * layer[0], Color(layer[1], 0.8))
