extends EnemyBase
## Dron con brazo robótico (solo en la Pradera Dorada). Vuela hasta ponerse
## encima de Sai, enciende el ojo y abre la garra (aviso) y deja caer el brazo.
## Si lo atrapa lo levanta: Sai se suelta pulsando varias veces saltar o
## atacar, y si no, la garra le aprieta y le quita un corazón. Si falla, la
## garra se clava en el suelo y el dron queda bajo e indefenso un momento.

enum Mode { FLY, AIM, DROP, HOLD, STUCK, BACK }

const CLAW := preload("res://assets/sprites/enemies/drone_claw.png")
const LINK := preload("res://assets/sprites/enemies/drone_link.png")
const SND_AIM := preload("res://assets/sounds/robot_resorte.wav")
const SND_DROP := preload("res://assets/sounds/robot_estira.wav")
const SND_CATCH := preload("res://assets/sounds/dron_pinza.wav")
const SND_BOOM := preload("res://assets/sounds/explosion.wav")
const LINKS := 24
const LINK_STEP := 5.0
## Aviso: primero todavía sigue a Sai y al final se queda quieto.
const AIM_TIME := 0.65
const AIM_LOCK := 0.3
const DROP_SPEED := 330.0
const BACK_SPEED := 170.0
const HOLD_TIME := 1.9
const STUCK_TIME := 1.2
## Largo del brazo recogido, con Sai colgando y como máximo.
const REST_LEN := 5.0
const HOLD_LEN := 30.0
const MAX_LEN := 118.0
## La boca de la garra queda un poco más abajo que su centro.
const GRIP := 7.0

@export var sight := 170.0
## Altura a la que vuela sobre Sai y cuánto se aleja de su sitio.
@export var height := 58.0
@export var leash := 120.0
@export var chase_speed := 100.0
@export var rest := 1.3

var mode := Mode.FLY
var mode_t := 0.0
var cd := 0.6
var arm_len := REST_LEN
var drop_len := 0.0
var home := Vector2.ZERO
var ground_y := 0.0
var prey: Node2D
var t := 0.0
var links: Array[Sprite2D] = []
var claw: Sprite2D


func _ready() -> void:
	uses_gravity = false
	turns_at_edges = false
	super._ready()
	home = global_position
	ground_y = home.y + height
	t = randf() * TAU
	for i in LINKS:
		var link := Sprite2D.new()
		link.texture = LINK
		link.z_index = -1
		add_child(link)
		links.append(link)
	claw = Sprite2D.new()
	claw.texture = CLAW
	claw.hframes = 2
	claw.z_index = 3  # por delante de Sai cuando lo agarra
	add_child(claw)


func ai(delta: float) -> void:
	t += delta
	mode_t += delta
	cd = maxf(cd - delta, 0.0)
	match mode:
		Mode.FLY:
			_fly(delta)
		Mode.AIM:
			_aim(delta)
		Mode.DROP:
			_drop(delta)
		Mode.HOLD:
			_hold(delta)
		Mode.STUCK:
			_stuck(delta)
		Mode.BACK:
			play_anim("walk")
			_steer(Vector2(global_position.x, _cruise_y()), 80.0, delta)
			arm_len = move_toward(arm_len, REST_LEN, BACK_SPEED * delta)
			if arm_len <= REST_LEN:
				_set_mode(Mode.FLY)


func _set_mode(m: Mode) -> void:
	mode = m
	mode_t = 0.0


# ====== VUELO ======

func _fly(delta: float) -> void:
	play_anim("walk")
	var p := get_player()
	if p == null or not _sees(p):
		_steer(home + Vector2(sin(t * 0.7) * 44.0, sin(t * 2.2) * 5.0), speed, delta)
		return
	if p.is_on_floor():
		ground_y = p.global_position.y
	_steer(Vector2(_over(p), _cruise_y() + sin(t * 3.0) * 3.0), chase_speed, delta)
	var over := absf(p.global_position.x - global_position.x) < 14.0
	if cd <= 0.0 and over and p.global_position.y > global_position.y + 30.0 and _floor_below() > 0.0:
		_set_mode(Mode.AIM)
		_sfx(SND_AIM, -8.0, 1.3)


func _steer(target: Vector2, top: float, delta: float) -> void:
	var want := ((target - global_position) * 5.0).limit_length(top)
	velocity = velocity.move_toward(want, 420.0 * delta)


## El sitio encima de Sai, sin alejarse demasiado de su casa.
func _over(p: Node2D) -> float:
	return clampf(p.global_position.x, home.x - leash, home.x + leash)


func _cruise_y() -> float:
	return clampf(ground_y - height, home.y - 70.0, home.y + 50.0)


func _sees(p: Node2D) -> bool:
	var d := p.global_position - global_position
	if absf(d.x) > sight or absf(d.y) > 150.0 or absf(p.global_position.x - home.x) > leash + 60.0:
		return false
	return _ray(global_position + Vector2(0, -6), p.global_position).is_empty()


func _ray(a: Vector2, b: Vector2) -> Dictionary:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(a, b, 1))


## Distancia hasta el suelo, o 0 si debajo hay un barranco.
func _floor_below() -> float:
	var hit := _ray(global_position, global_position + Vector2(0, MAX_LEN + GRIP))
	return 0.0 if hit.is_empty() else hit.position.y - global_position.y


# ====== EL BRAZO ======

func _aim(delta: float) -> void:
	play_anim("aim")
	arm_len = move_toward(arm_len, REST_LEN + 6.0, 20.0 * delta)
	var p := get_player()
	if p and mode_t < AIM_TIME - AIM_LOCK:
		_steer(Vector2(_over(p), global_position.y), 60.0, delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, 500.0 * delta)
	if mode_t < AIM_TIME:
		return
	var floor_d := _floor_below()
	if floor_d <= 0.0:
		_set_mode(Mode.BACK)
		return
	drop_len = maxf(floor_d - GRIP, REST_LEN)
	velocity = Vector2.ZERO
	_set_mode(Mode.DROP)
	_sfx(SND_DROP, -4.0)


func _drop(delta: float) -> void:
	velocity = Vector2.ZERO
	arm_len = move_toward(arm_len, drop_len, DROP_SPEED * delta)
	var p := get_player()
	if p and p.has_method("grab"):
		var d: Vector2 = p.global_position - grip()
		if absf(d.x) < 13.0 and absf(d.y) < 13.0 and p.grab(self):
			prey = p
			_set_mode(Mode.HOLD)
			_sfx(SND_CATCH, -3.0)
			return
	if arm_len >= drop_len:
		_set_mode(Mode.STUCK)
		Fx.dust(get_parent(), global_position + Vector2(0, arm_len + GRIP), 5)
		_sfx(SND_CATCH, -9.0, 0.7)


## Punto donde cuelga Sai, en coordenadas globales.
func grip() -> Vector2:
	return global_position + Vector2(0, arm_len + GRIP)


func _hold(delta: float) -> void:
	play_anim("aim")
	if prey == null or not is_instance_valid(prey) or prey.holder != self:
		_let_go()
		return
	arm_len = move_toward(arm_len, HOLD_LEN, 90.0 * delta)
	# Sube un poco con él, tambaleándose por el peso.
	velocity = Vector2(sin(mode_t * 22.0) * 10.0, -45.0 if mode_t < 0.35 else 0.0)
	if mode_t >= HOLD_TIME:
		prey.take_hit(contact_damage, global_position)
		_let_go()


## Suelta a Sai (si aún lo tiene) y recoge el brazo.
func _let_go() -> void:
	if prey and is_instance_valid(prey) and prey.holder == self:
		prey.let_go()
	prey = null
	velocity = Vector2.ZERO
	cd = rest
	_set_mode(Mode.BACK)


## La garra se clava y el brazo, al encogerse, tira del dron hacia abajo.
func _stuck(delta: float) -> void:
	play_anim("hurt")
	var low := maxf(arm_len - 1.0, 0.0)
	velocity = Vector2(sin(mode_t * 30.0) * 8.0, minf(low * 6.0, 120.0))
	arm_len = maxf(arm_len - velocity.y * delta, 1.0)
	if mode_t >= STUCK_TIME:
		cd = rest
		_set_mode(Mode.BACK)


func _process(_delta: float) -> void:
	var top := Vector2(0, -3)
	claw.visible = not dead
	claw.position = Vector2(0, arm_len)
	claw.frame = 1 if mode == Mode.HOLD or mode == Mode.STUCK or mode == Mode.FLY else 0
	if mode == Mode.AIM:
		claw.position.x = randf_range(-0.7, 0.7)
	for i in LINKS:
		var y := top.y + i * LINK_STEP
		links[i].visible = not dead and y < arm_len - 4.0
		links[i].position = Vector2(0, y)


# ====== COMBATE ======

## Clavado en el suelo no hace daño: es el momento de golpearlo.
func _check_player_contact() -> void:
	if mode != Mode.STUCK and mode != Mode.HOLD:
		super._check_player_contact()


func take_damage(amount: int, from_pos: Vector2) -> void:
	if dead:
		return
	_let_go()
	super.take_damage(amount, from_pos)
	if not dead:
		play_anim("hurt")


func die() -> void:
	if dead:
		return
	_let_go()
	uses_gravity = true  # cae a plomo con las hélices rotas
	_sfx(SND_BOOM, -8.0)
	Fx.debris(get_parent(), position + claw.position, Color(0.6, 0.64, 0.75))
	for k in 3:
		Fx.puff(get_parent(), position + Vector2(k * 8 - 8, -8 - k % 2 * 6), Color(1.0, 0.55, 0.25))
	super.die()


func _exit_tree() -> void:
	if prey and is_instance_valid(prey) and prey.holder == self:
		prey.let_go()


func _sfx(s: AudioStream, db: float, pitch := 1.0) -> void:
	var a := AudioStreamPlayer2D.new()
	a.stream = s
	a.volume_db = db
	a.pitch_scale = pitch
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)
