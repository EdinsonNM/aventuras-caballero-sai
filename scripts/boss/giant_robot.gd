extends CharacterBody2D
## Robot Gigante, jefe final del nivel 5: un torso enorme que sale del suelo,
## con dos puños sueltos (giant_robot_hand.gd). Todo avisa antes de golpear.
## Entre ataque y ataque se desliza de un lado a otro de la arena, por detrás
## de Sai: su cuerpo no hace daño y se puede cruzar por delante. Desde la
## fase 2 también dispara las bolas mientras se mueve.
## Fase 1: puñetazo desde arriba, abanico de bolas rojas (se rompen con la
##   espada y la onda de luz las devuelve) y láser de los ojos: una línea fina
##   sigue a Sai, se queda quieta y dispara ahí. Después del láser el reactor
##   se abre, sobrecalentado: recibe el doble de daño.
## Fase 2 (2/3 de vida): el puñetazo lanza ondas por el suelo y un puño barre
##   la arena de lado a lado (hay que saltarlo).
## Fase 3 (1/3 de vida): más rápido, golpea con los dos puños y tres láseres.
## Al cambiar de fase suelta una poción.
## Segunda forma: al vaciar la barra solo pierde los brazos y aparece otra.
##   Ya solo se le hace daño en la cabeza (giant_robot_head.gd), y solo
##   mientras está clavada en el suelo después de un cabezazo; entre uno y otro lanza misiles
##   (robot_missile.gd). A media barra da dos cabezazos seguidos con ondas.
##   Al vencerlo cae en silencio.

signal hp_changed(hp: int, max_hp: int)
signal phase_changed(phase: int)
signal defeated
## Empieza la segunda forma, con su propia barra de vida.
signal form_changed(title: String)

const DIR := "res://assets/sprites/boss/giant_robot/"
const TORSO := preload(DIR + "torso.png")
const CORE := preload(DIR + "core.png")
const HEAD := preload(DIR + "head.png")
const JAW := preload(DIR + "jaw.png")
const SEGMENT := preload(DIR + "segment.png")
const HAND := preload("res://scripts/boss/giant_robot_hand.gd")
const HEAD_PART := preload("res://scripts/boss/giant_robot_head.gd")
const MISSILE := preload("res://scripts/props/robot_missile.gd")
const ORB := preload("res://scripts/props/magic_orb.gd")
const WAVE := preload("res://scripts/props/shockwave.gd")
const POTION := preload("res://scenes/health_potion.tscn")
const V := preload("res://scripts/boss/boss_voice.gd")
const WHO := "Robot Gigante"
const COLOR := Color(1.0, 0.5, 0.42)
const TAUNTS := ["BIP. OBJETIVO: SAI.", "CABALLERO DETECTADO.", "FUERZA AL MÁXIMO.", "ESCAPAR: IMPOSIBLE."]
const BALL_COLOR := Color(1.0, 0.16, 0.14)
const WAVE_TONES := [Color("a8321e"), Color("ff9a3c"), Color("e05a28"), Color("ffe9b0")]
## Lo que el cuerpo asoma del suelo; antes de despertar está enterrado.
const BURIED := 215.0
const SEGMENTS := 14
## Distancia mínima entre el centro del robot y los bordes de la arena, y lo
## mínimo que se aparta del centro al cambiar de lado.
const MARGIN := 108.0
const MIN_SIDE := 40.0
const AIM_TIME := 0.85
const LOCK_TIME := 0.42
const BEAM_TIME := 0.3

@export var max_hp := 36
## Vida de la cabeza, en la segunda forma.
@export var head_hp := 26
## Límites (x global) de la zona donde pelea Sai; los pone el nivel.
@export var arena_left := 0.0
@export var arena_right := 0.0

enum { SLEEP, ROAR, IDLE, HANDS, SHOOT, LASER, HOT, DEAD, BREAK, BUTT, MISSILES }
var mode := SLEEP
var hp := 36
var phase := 1
var timer := 0.0
var dead := false
var last_attack := ""
var since_laser := 0
var volleys := 0
var beams := 0
var beam_state := 0  # 0 apunta, 1 fijo, 2 dispara
var beam_x := 0.0
var next_slam := 0.0
var hurt_cd := 0.0
var taunt_cd := 5.0
var smoke_t := 0.0
var sway := 0.0
var jaw_open := 0.0
var droop := 0.0
var hit_frame := -1
var goal_x := 0.0
var pace := 0.0
var form := 1
var butts := 0
var missiles := 0
var neck: Array = []
var first_hand: Node2D
var step_t := 0.0

var body: Node2D
var torso: Sprite2D
var core: Sprite2D
var head: CharacterBody2D
var skull: Sprite2D
var jaw: Sprite2D
var hands: Array = []
var arms: Array = []
var aim: Line2D
var beam: Line2D
var barrier: StaticBody2D


func _ready() -> void:
	add_to_group("jefes")
	hp = max_hp
	collision_layer = 0
	collision_mask = 0
	_shape(self, Vector2(84, 104), Vector2(0, -52))
	# Detrás del suelo: así sale de la tierra.
	body = Node2D.new()
	body.z_index = -1
	body.position.y = BURIED
	add_child(body)
	torso = _sprite(body, TORSO, Vector2(0, -47))
	core = _sprite(body, CORE, Vector2(0, -46), 3)
	head = CharacterBody2D.new()
	head.set_script(HEAD_PART)
	head.boss = self
	body.add_child(head)
	jaw = _sprite(head, JAW, Vector2(0, 11))
	skull = _sprite(head, HEAD, Vector2(0, -17), 3)
	for k in 9:
		var s := _sprite(self, SEGMENT, Vector2.ZERO)
		s.z_index = 2
		s.visible = false
		neck.append(s)
	for side in [-1, 1]:
		var links := []
		for k in SEGMENTS:
			var s := _sprite(self, SEGMENT, Vector2.ZERO)
			s.z_index = 2
			s.visible = false
			links.append(s)
		arms.append(links)
		var h := CharacterBody2D.new()
		h.set_script(HAND)
		h.boss = self
		h.home = Vector2(side * 98.0, -40)
		h.position = Vector2(side * 98.0, 70)
		h.visible = false
		h.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(h)
		hands.append(h)
	aim = _line(1.0, Color(1.0, 0.25, 0.2, 0.8))
	beam = _line(9.0, Color(1.0, 0.35, 0.25))
	var glow := _line(3.5, Color(1.0, 0.95, 0.85))
	glow.visible = true
	glow.reparent(beam)
	if arena_left == 0.0 and arena_right == 0.0:
		arena_left = global_position.x - 280.0
		arena_right = global_position.x + 120.0
	goal_x = global_position.x
	# Pared invisible en el borde derecho: no se sale sin vencer al robot.
	barrier = StaticBody2D.new()
	barrier.collision_layer = 0
	barrier.top_level = true
	_shape(barrier, Vector2(16, 400), Vector2(8, -200))
	add_child(barrier)
	barrier.global_position = Vector2(arena_right, global_position.y)


func _sprite(parent: Node, tex: Texture2D, pos: Vector2, frames := 1) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = frames
	s.position = pos
	parent.add_child(s)
	return s


func _shape(parent: Node, size: Vector2, pos: Vector2) -> void:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = pos
	parent.add_child(cs)


func _line(width: float, color: Color) -> Line2D:
	var l := Line2D.new()
	l.width = width
	l.default_color = color
	l.z_index = 6
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.visible = false
	add_child(l)
	return l


# ====== ENTRADA ======

## Tiembla el suelo, salen los puños y detrás el robot entero.
func awaken() -> void:
	if mode != SLEEP:
		return
	mode = ROAR
	timer = 4.2
	hp_changed.emit(hp, max_hp)
	collision_layer = 4
	barrier.collision_layer = 1
	Fx.shake(3.0, 3.0)
	V.sfx(self, "terremoto", -3.0, 0.8)
	for i in 2:
		get_tree().create_timer(0.7 + 0.45 * i, false).timeout.connect(_punch_out.bind(i))
	var t := create_tween()
	t.tween_interval(1.5)
	t.tween_callback(func():
		V.sfx(self, "robot_despierta", -2.0)
		V.sfx(self, "terremoto", -3.0, 0.7))
	t.tween_property(body, "position:y", 0.0, 1.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(func():
		skull.frame = 1
		Fx.shake(5.0, 0.4)
		V.sfx(self, "robot_alarma", -4.0)
		V.say(self, WHO, "BIP... BIP... INTRUSO EN LA PRADERA. ¡APLASTAR!", COLOR, 1.6))


func _punch_out(i: int) -> void:
	if dead:
		return
	var h: Node2D = hands[i]
	h.visible = true
	h.process_mode = Node.PROCESS_MODE_INHERIT
	h.go_home()
	for k in 3:
		Fx.debris(get_parent(), position + Vector2(h.position.x + k * 14 - 14, -4), Color(0.5, 0.36, 0.22))
	Fx.shake(5.0, 0.3)
	V.sfx(self, "golpe_suelo", -3.0)


# ====== CADA CUADRO ======

func _physics_process(delta: float) -> void:
	timer -= delta
	hurt_cd -= delta
	taunt_cd -= delta
	if mode == SLEEP or dead:
		return
	if body.position.y > 20.0:
		if randf() < 0.3:
			Fx.dust(get_parent(), position + Vector2(randf_range(-70, 70), 0), 3)
	_walk(delta)
	match mode:
		ROAR:
			if timer <= 0.0:
				_idle()
		IDLE:
			if timer <= 0.0 and arrived():
				_choose()
		HANDS:
			next_slam -= delta
			if last_attack == "double" and next_slam <= 0.0 and next_slam > -10.0:
				next_slam = -100.0
				_far_hand().slam(_rate())
			if not hands[0].busy() and not hands[1].busy():
				_idle()
		SHOOT:
			jaw_open = 1.0
			if timer <= 0.0:
				if volleys > 0:
					_volley()
				else:
					_idle()
		LASER:
			_tick_laser()
		BREAK:
			if timer <= 0.0:
				_idle()
		BUTT:
			if not head.busy():
				butts -= 1
				if butts > 0:
					head.butt(_rate())
				else:
					_idle()
		MISSILES:
			if timer <= 0.0:
				if missiles > 0:
					_launch()
				else:
					_idle()
		HOT:
			if randf() < 0.25:
				Fx.puff(get_parent(), position + Vector2(randf_range(-20, 20), -50), Color(1, 0.95, 0.9, 0.7))
			if timer <= 0.0:
				_idle()


func _process(delta: float) -> void:
	if mode == SLEEP:
		return
	sway += delta
	jaw_open = move_toward(jaw_open, 0.0, delta * 3.0)
	droop = move_toward(droop, 1.0 if mode == HOT or dead else 0.0, delta * 4.0)
	if not head.busy():
		head.position = head.REST_POS + Vector2(sin(sway * 1.1) * 2.0, sin(sway * 2.0) * 1.5 + droop * 12.0)
		head.rotation = droop * 0.12
	_place_neck()
	jaw.position.y = 11.0 + 7.0 * maxf(jaw_open, droop * 0.6)
	core.position.x = 0.0
	if mode == HOT:
		core.position.x = randf_range(-0.8, 0.8)
	if form == 1:
		for i in 2:
			_place_arm(i)
	# Las chimeneas echan más humo cuanto más dañado está.
	smoke_t -= delta
	if smoke_t <= 0.0 and body.position.y < 20.0:
		smoke_t = [0.7, 0.35, 0.18][phase - 1]
		var c: Color = [Color(0.8, 0.8, 0.85, 0.5), Color(0.4, 0.38, 0.45, 0.7), Color(1.0, 0.45, 0.2, 0.8)][phase - 1]
		for x in [-52, 52]:
			Fx.puff(get_parent(), position + body.position + Vector2(x, -122), c)


## Cuello de eslabones que se estira cuando la cabeza ataca.
func _place_neck() -> void:
	var a := body.position + Vector2(0, -108)
	var b: Vector2 = body.position + head.position + Vector2(0, -20)
	var out: bool = head.position.distance_to(head.REST_POS) > 24.0
	for k in neck.size():
		neck[k].visible = out
		var t := (k + 0.5) / neck.size()
		neck[k].position = (a.lerp(b, t) + Vector2(0, -34.0 * sin(t * PI))).round()


## Eslabones en curva desde el hombro hasta el puño.
func _place_arm(i: int) -> void:
	var h: Node2D = hands[i]
	var side := -1.0 if i == 0 else 1.0
	var a := body.position + Vector2(side * 63.0, -80)
	var b: Vector2 = h.position + Vector2(0, -44)
	var mid := (a + b) / 2.0 + Vector2(side * 16.0, 26.0 if b.y > a.y - 30.0 else -10.0)
	for k in SEGMENTS:
		var t := (k + 1.0) / (SEGMENTS + 1.0)
		var s: Sprite2D = arms[i][k]
		s.visible = h.visible and body.position.y < 90.0
		s.position = a.lerp(mid, t).lerp(mid.lerp(b, t), t).round()


# ====== ATAQUES ======

func _rate() -> float:
	if form == 2:
		return 1.15 if _fury() else 1.0
	return [1.0, 1.12, 1.3][phase - 1]


func _idle() -> void:
	mode = IDLE
	timer = [1.1, 0.85, 0.6][phase - 1]
	skull.frame = 1
	core.frame = 0
	aim.visible = false
	beam.visible = false
	if arrived():
		_new_goal()


## Siempre cambia de lado: de la mitad derecha a la izquierda y al revés.
func _new_goal() -> void:
	var middle := (arena_left + arena_right) / 2.0
	if global_position.x > middle:
		goal_x = randf_range(arena_left + MARGIN, middle - MIN_SIDE)
	else:
		goal_x = randf_range(middle + MIN_SIDE, arena_right - MARGIN)


func arrived() -> bool:
	return absf(goal_x - global_position.x) < 1.0


## Se desliza hacia su nuevo sitio. Solo con los puños en casa: así no se
## arrastran los que están clavados en el suelo.
func _walk(delta: float) -> void:
	var can := mode == IDLE or (mode == SHOOT and phase >= 2)
	var top: float = [95.0, 115.0, 140.0][phase - 1]
	var gap := goal_x - global_position.x
	var want := 0.0
	if can and not arrived():
		want = signf(gap) * minf(top, absf(gap) * 4.0 + 12.0)
	pace = move_toward(pace, want, 420.0 * delta)
	if not can:
		pace = 0.0
	var move := pace * delta
	if absf(move) > absf(gap):
		move = gap
	global_position.x += move
	body.rotation = lerpf(body.rotation, pace * 0.0006, 1.0 - exp(-8.0 * delta))
	step_t -= delta
	if absf(pace) > 30.0 and step_t <= 0.0:
		step_t = 0.28
		Fx.shake(1.2, 0.1)
		V.sfx(self, "robot_servo", -14.0, 0.7)
		for k in 3:
			Fx.dust(get_parent(), position + Vector2(signf(pace) * 30.0 + k * 10 - 10, 0), 3)


## Puño del lado de Sai, y el otro.
func _near_hand() -> Node2D:
	return hands[0] if player_x() < 0.0 else hands[1]


func _far_hand() -> Node2D:
	return hands[1] if first_hand == hands[0] else hands[0]


func _fury() -> bool:
	return form == 2 and hp <= max_hp / 2


func _choose() -> void:
	if form == 2:
		start_attack("missiles" if last_attack == "butt" else "butt")
		return
	var pool: Array = [["slam", "balls"], ["slam", "balls", "sweep"], ["double", "balls", "sweep"]][phase - 1].duplicate()
	pool.erase(last_attack)
	# El láser llega siempre cada tres o cuatro ataques: es la oportunidad
	# de hacerle mucho daño.
	since_laser += 1
	if since_laser >= 3:
		pool = ["laser"]
	start_attack(pool.pick_random())


func start_attack(what: String) -> void:
	last_attack = what
	match what:
		"slam", "double":
			mode = HANDS
			first_hand = _near_hand()
			first_hand.slam(_rate())
			next_slam = 1.0 / _rate()
		"sweep":
			mode = HANDS
			# Sale del borde más lejano a Sai, para que dé tiempo a verlo.
			var middle := (arena_left + arena_right) / 2.0 - global_position.x
			first_hand = hands[1] if player_x() < middle else hands[0]
			first_hand.sweep(_rate(), -1.0 if first_hand == hands[1] else 1.0)
		"balls":
			mode = SHOOT
			volleys = [2, 2, 3][phase - 1]
			if phase >= 2:
				_new_goal()
			timer = 0.75
			skull.frame = 2
			V.sfx(self, "res://assets/sounds/robot_carga.wav", -5.0, 0.7)
		"laser":
			mode = LASER
			since_laser = 0
			beams = phase
			_start_aim()
		"butt":
			mode = BUTT
			butts = 2 if _fury() else 1
			skull.frame = 2
			head.butt(_rate())
		"missiles":
			mode = MISSILES
			missiles = 7 if _fury() else 5
			timer = 0.7
			skull.frame = 2
			V.sfx(self, "robot_alarma", -8.0, 1.2)
	if form == 1 and taunt_cd <= 0.0 and randf() < 0.5:
		taunt_cd = 8.0
		V.say(self, WHO, TAUNTS.pick_random(), COLOR, 1.4, false)


## Abanico de bolas rojas desde la boca, hacia Sai.
func _volley() -> void:
	volleys -= 1
	timer = 0.95 / _rate() if volleys > 0 else 0.5
	jaw_open = 1.0
	var from := position + body.position + Vector2(0, -98)
	var to := Vector2(player_x(), -10)
	var base := (position + to - from).angle()
	var n: int = [3, 3, 5][phase - 1]
	for k in n:
		var o := Area2D.new()
		o.set_script(ORB)
		o.color = BALL_COLOR
		o.speed = 92.0 + phase * 8.0
		o.radius = 5.0
		o.life = 5.0
		get_parent().add_child(o)
		o.position = from
		o.launch(Vector2.from_angle(base + (k - (n - 1) / 2.0) * 0.3))
	V.sfx(self, "res://assets/sounds/robot_disparo.wav", -2.0, 0.65)
	Fx.puff(get_parent(), from, Color(1.0, 0.6, 0.4))


func _start_aim() -> void:
	beam_state = 0
	timer = AIM_TIME / _rate()
	skull.frame = 2
	V.sfx(self, "robot_apunta", -6.0)


func _tick_laser() -> void:
	var eyes := head.position + body.position + Vector2(-16, -9)
	match beam_state:
		0:
			beam_x = reach_x(player_x())
			aim.default_color.a = 0.75
			aim.width = 1.0
			if timer <= 0.0:
				beam_state = 1
				timer = LOCK_TIME
		1:
			aim.width = 2.0
			aim.default_color.a = 1.0 if int(timer * 24.0) % 2 == 0 else 0.35
			if timer <= 0.0:
				beam_state = 2
				timer = BEAM_TIME
				V.sfx(self, "robot_laser", -2.0)
				Fx.shake(5.0, 0.3)
				Fx.explosion(get_parent(), position + Vector2(beam_x, -4), 26.0, false)
		2:
			_beam_hits(eyes)
			beam.width = 9.0 * clampf(timer / BEAM_TIME * 2.0, 0.2, 1.0)
			if timer <= 0.0:
				beams -= 1
				beam.visible = false
				if beams > 0:
					_start_aim()
				else:
					_overheat()
					return
	# Un rayo por ojo, que se juntan en el suelo.
	var pts := PackedVector2Array([eyes, Vector2(beam_x, 0), eyes + Vector2(32, 0)])
	aim.points = pts
	aim.visible = beam_state < 2
	beam.points = pts
	beam.get_child(0).points = pts
	beam.visible = beam_state == 2


func _beam_hits(eyes: Vector2) -> void:
	var p := _player()
	if p == null:
		return
	var at := p.global_position - global_position
	var near := Geometry2D.get_closest_point_to_segment(at, eyes, Vector2(beam_x, 0))
	if at.distance_to(near) < 11.0 or (absf(at.x - beam_x) < 22.0 and at.y > -24.0):
		p.take_hit(1, global_position + Vector2(beam_x, 0))


## Reactor abierto y cabeza caída: es el momento de atacar.
func _overheat() -> void:
	mode = HOT
	timer = [3.0, 2.7, 2.4][phase - 1]
	core.frame = 2
	skull.frame = 0
	aim.visible = false
	V.sfx(self, "robot_vapor", -3.0)
	V.say(self, WHO, "ALERTA... SOBRECALENTADO...", COLOR, 1.4, false)


## Un misil por la chimenea. Uno de cada dos cae donde está Sai; los demás,
## repartidos por la arena.
func _launch() -> void:
	missiles -= 1
	timer = 0.42 / _rate() if missiles > 0 else 1.6
	var side := -1.0 if missiles % 2 == 0 else 1.0
	var x := player_x() if missiles % 2 == 0 else randf_range(reach_x(-INF), reach_x(INF))
	var m := Area2D.new()
	m.set_script(MISSILE)
	m.target = Vector2(global_position.x + reach_x(x), global_position.y)
	m.top_y = global_position.y - 215.0
	m.warn_time = 0.85 / _rate()
	get_parent().add_child(m)
	m.position = position + Vector2(side * 52.0, -128)
	V.sfx(self, "robot_misil", -5.0)
	Fx.puff(get_parent(), m.position, Color(1.0, 0.7, 0.4))


## La cabeza ha golpeado el suelo.
func on_butt(x: float) -> void:
	skull.frame = 1
	if _fury():
		_waves(x, 40.0)


## Un puño ha golpeado el suelo.
func on_slam(x: float) -> void:
	if phase >= 2:
		_waves(x, 28.0)


func _waves(x: float, apart: float) -> void:
	if dead:
		return
	for d in [-1.0, 1.0]:
		var w := Area2D.new()
		w.set_script(WAVE)
		w.dir = d
		w.speed = 120.0 + 15.0 * phase
		w.tones = WAVE_TONES
		w.min_x = arena_left - 10.0
		w.max_x = arena_right + 10.0
		get_parent().add_child(w)
		w.position = position + Vector2(x + d * apart, 0)


func _player() -> Node2D:
	return get_tree().get_first_node_in_group("jugador") as Node2D


## X de Sai vista desde el robot.
func player_x() -> float:
	var p := _player()
	return p.global_position.x - global_position.x if p else -120.0


## Recorta una x (vista desde el robot) a la zona donde pelea Sai.
func reach_x(x: float) -> float:
	return clampf(x, arena_left - global_position.x + 16.0, arena_right - global_position.x - 16.0)


## Un puño no cae encima del otro: se aparta hacia el lado del robot.
func free_x(hand: Node2D, x: float) -> float:
	for h in hands:
		if h != hand and h.mode in [h.HOLD, h.FALL, h.STUCK] and absf(h.position.x - x) < 50.0:
			return h.position.x + (50.0 if h.position.x + 50.0 < arena_right - global_position.x - 16.0 else -50.0)
	return x


# ====== DAÑO ======

func take_damage(amount: int, from_pos: Vector2) -> void:
	hit(amount, torso, from_pos)


## Bola devuelta con la onda de luz.
func take_orb(amount: int) -> void:
	hit(amount + 1, skull, global_position)


## Golpe en el cuerpo o en un puño. Un mismo golpe que toca varias piezas a
## la vez cuenta una sola vez.
func hit(amount: int, piece: Sprite2D, _from_pos: Vector2) -> bool:
	if dead or mode in [SLEEP, ROAR, BREAK] or hit_frame == Engine.get_physics_frames():
		return false
	hit_frame = Engine.get_physics_frames()
	if form == 2 and head.mode != head.STUCK:
		# En el aire los golpes rebotan.
		Fx.hit_spark(get_parent(), position + body.position + head.position)
		if hurt_cd <= 0.0:
			hurt_cd = 0.2
			V.sfx(self, "res://assets/sounds/escudo_golpe.wav", -5.0)
		return false
	if mode == HOT:
		amount *= 2
	hp = maxi(0, hp - amount)
	hp_changed.emit(hp, max_hp)
	Fx.flash(piece, Color(3.0, 2.4, 2.2), 0.1)
	if mode == HOT:
		Fx.flash(core, Color(3, 3, 3), 0.1)
	if hurt_cd <= 0.0:
		hurt_cd = 0.2
		V.sfx(self, "robot_golpe", -5.0)
	if hp <= 0:
		if form == 1:
			_lose_arms()
		else:
			_die()
	elif form == 2:
		return true
	elif phase == 1 and hp <= max_hp * 2 / 3:
		_next_phase(2)
	elif phase == 2 and hp <= max_hp / 3:
		_next_phase(3)
	return true


func _next_phase(n: int) -> void:
	phase = n
	phase_changed.emit(n)
	_idle()
	mode = ROAR
	timer = 2.0
	last_attack = ""
	since_laser = 0
	_clear_shots()
	for h in hands:
		h.go_home()
	body.modulate = Color(1.0, 0.92, 0.9) if n == 2 else Color(1.12, 0.8, 0.76)
	Fx.shake(5.0, 0.8)
	for k in 4:
		get_tree().create_timer(0.18 * k, false).timeout.connect(func():
			Fx.explosion(get_parent(), position + Vector2(randf_range(-60, 60), randf_range(-110, -40)), 20.0, false))
	V.sfx(self, "robot_alarma", -3.0, 0.9 if n == 2 else 1.15)
	V.say(self, WHO, "DAÑO DETECTADO. ¡MÁS POTENCIA!" if n == 2 else "¡PELIGRO! ¡PELIGRO! ¡MODO FURIA!", COLOR, 1.5)
	_drop_potion()


## Una ayuda para Sai, en mitad de la arena.
func _drop_potion() -> void:
	var potion: Node2D = POTION.instantiate()
	potion.position = Vector2((arena_left + arena_right) / 2.0 - get_parent().global_position.x, position.y - 2.0)
	get_parent().add_child.call_deferred(potion)
	Fx.puff(get_parent(), potion.position, Color(1.0, 0.6, 0.7))


func _clear_shots() -> void:
	for g in ["orbes", "ondas_choque", "misiles"]:
		for o in get_tree().get_nodes_in_group(g):
			o.queue_free()


## Se le caen los brazos, pero no está vencido: segunda barra de vida.
func _lose_arms() -> void:
	_idle()
	form = 2
	mode = BREAK
	timer = 3.6
	last_attack = "missiles"
	goal_x = global_position.x
	collision_layer = 0
	_clear_shots()
	skull.frame = 0
	Fx.shake(6.0, 1.2)
	V.sfx(self, "robot_apagado", -4.0, 1.3)
	for i in 2:
		hands[i].drop()
		var links: Array = arms[i]
		for k in links.size():
			var s: Sprite2D = links[k]
			var t := s.create_tween().set_parallel()
			t.tween_property(s, "position", Vector2(s.position.x + randf_range(-14, 14), -8), 0.35 + 0.03 * k).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_property(s, "modulate:a", 0.0, 0.5).set_delay(1.4)
		hands[i].create_tween().tween_property(hands[i], "modulate:a", 0.0, 0.6).set_delay(1.6)
	for k in 6:
		get_tree().create_timer(0.14 * k, false).timeout.connect(func():
			Fx.explosion(get_parent(), position + Vector2((-64 if k % 2 == 0 else 64) + randf_range(-14, 14), randf_range(-100, -70)), 24.0, false)
			V.sfx(self, "res://assets/sounds/explosion.wav", -7.0, randf_range(0.7, 1.0)))
	await get_tree().create_timer(2.0, false).timeout
	max_hp = head_hp
	hp = head_hp
	form_changed.emit(WHO + ": ¡la cabeza!")
	hp_changed.emit(hp, max_hp)
	head.expose()
	skull.frame = 1
	V.sfx(self, "robot_despierta", -4.0, 1.4)
	V.sfx(self, "robot_alarma", -3.0, 1.15)
	V.say(self, WHO, "¡MIS BRAZOS! ¡AÚN TENGO MI CABEZA!", COLOR, 1.5)
	_drop_potion()


## Explota por partes y se hunde en la tierra, sin decir nada.
func _die() -> void:
	dead = true
	mode = DEAD
	get_tree().call_group("dialogo_jefe", "hush")
	_clear_shots()
	aim.visible = false
	beam.visible = false
	collision_layer = 0
	head.break_down()
	skull.frame = 0
	core.frame = 2
	Fx.shake(6.0, 1.6)
	V.sfx(self, "robot_apagado", -1.0)
	for i in 12:
		get_tree().create_timer(0.17 * i, false).timeout.connect(func():
			Fx.explosion(get_parent(), position + body.position + Vector2(randf_range(-75, 75), randf_range(-150, -20)), randf_range(18.0, 34.0), false)
			V.sfx(self, "res://assets/sounds/explosion.wav", -7.0, randf_range(0.6, 1.0)))
	await get_tree().create_timer(1.5, false).timeout
	var t := create_tween().set_parallel()
	t.tween_property(body, "position:y", BURIED, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(body, "rotation", 0.1, 1.8)
	for s in neck:
		t.tween_property(s, "modulate:a", 0.0, 0.3)
	await t.finished
	Fx.shake(5.0, 0.4)
	body.visible = false
	barrier.queue_free()
	defeated.emit()
