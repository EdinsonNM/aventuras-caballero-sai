extends CharacterBody2D
## Sai, el caballero. Movimiento con aceleración, coyote time y jump buffer,
## salto variable, doble salto (habilidad), dash, combo de 2 golpes, ataque
## aéreo, pisotón, 3 corazones con retroceso e invencibilidad breve.

const RUN_SPEED := 95.0
const ACCEL := 1000.0
const AIR_ACCEL := 650.0
const FRICTION := 1100.0
const JUMP_VELOCITY := -300.0
const JUMP_CUT := 0.45
const MAX_FALL := 420.0
const COYOTE_TIME := 0.1
const JUMP_BUFFER_TIME := 0.12
const DASH_SPEED := 240.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 0.45
const INVULN_TIME := 1.2
const HURT_TIME := 0.3
## Distancia del centro del sprite a los pies (para el squash & stretch).
const FEET := 8.25

enum State { NORMAL, ATTACK, DASH, HURT, DEAD, SWING, RIDE, HELD, ZIP, FLOAT }

## En el suelo el viento empuja mucho menos que en el aire.
const WIND_ON_FLOOR := 0.3

## Pulsaciones de saltar o atacar para soltarse de una garra.
const ESCAPE_PRESSES := 4
## Ataque cargado (segundo fragmento): mantener J y soltar.
const CHARGE_TIME := 0.7
## Salto de pared (tercer fragmento): deslizarse por una pared y saltar desde ella.
const WALL_SLIDE_SPEED := 55.0
const WALL_JUMP_PUSH := 165.0
const WALL_LOCK_TIME := 0.16
## A caballo: galopa solo hacia la derecha; se salta y se ataca sin parar.
const RIDE_ACCEL := 220.0
const RIDE_JUMP := -345.0
## Un toque corto también basta para pasar un obstáculo.
const RIDE_JUMP_CUT := 0.7
const RIDE_ATTACK := {"time": 0.3, "from": 0.02, "to": 0.2, "pos": Vector2(18, -20), "size": Vector2(38, 44), "damage": 2}
## Colgado del globo: llega por los dos lados.
const FLOAT_ATTACK := {"time": 0.3, "from": 0.02, "to": 0.2, "pos": Vector2(22, -4), "size": Vector2(44, 44), "damage": 2}
## Lo rápido que se agarra al globo (después va siempre pegado a él).
const BOARD_SPEED := 600.0
const LIGHT_WAVE := preload("res://scripts/light_wave.gd")

## Arco del comerciante: tensa, suelta la flecha en "release" y descansa.
const ARROW := preload("res://scripts/arrow.gd")
const SHOT := {"time": 0.34, "release": 0.12}
## attack_step mientras dispara (1 a 3 son los golpes de espada).
const SHOT_STEP := 4
## Hojas de Sai con el arco en la mano, por animación.
const BOW_SHEETS := {
	"default": preload("res://assets/sprites/sai_arco/descansando.png"),
	"caminando": preload("res://assets/sprites/sai_arco/caminando.png"),
	"saltando": preload("res://assets/sprites/sai_arco/saltando.png"),
	"cayendo": preload("res://assets/sprites/sai_arco/saltando.png"),
	"peleando": preload("res://assets/sprites/sai_arco/peleando.png"),
}

## Mangual del comerciante: más lento que la espada, pero llega el doble de
## lejos y rompe escudos. Es un golpe más de ATTACKS.
const FLAIL := preload("res://scripts/flail.gd")
const FLAIL_STEP := 5
const RIDE_FLAIL := {"time": 0.46, "from": 0.14, "to": 0.32, "pos": Vector2(30, -20), "size": Vector2(60, 44), "damage": 2}
## Hojas de Sai con el mangual en la mano, por animación.
const FLAIL_SHEETS := {
	"default": preload("res://assets/sprites/sai_mangual/descansando.png"),
	"caminando": preload("res://assets/sprites/sai_mangual/caminando.png"),
	"saltando": preload("res://assets/sprites/sai_mangual/saltando.png"),
	"cayendo": preload("res://assets/sprites/sai_mangual/saltando.png"),
	"peleando": preload("res://assets/sprites/sai_mangual/peleando.png"),
}

## Capa de los orbes y bolas que la espada puede romper.
const ORB_LAYER := 64

## Datos de cada golpe: duración, ventana activa, forma del área y empuje.
const ATTACKS := {
	1: {"time": 0.24, "from": 0.03, "to": 0.16, "pos": Vector2(10, -3), "size": Vector2(16, 18), "lunge": 40.0, "damage": 1},
	2: {"time": 0.30, "from": 0.05, "to": 0.20, "pos": Vector2(12, -2), "size": Vector2(22, 16), "lunge": 150.0, "damage": 2},
	3: {"time": 0.26, "from": 0.02, "to": 0.20, "pos": Vector2(8, 4), "size": Vector2(22, 22), "lunge": 0.0, "damage": 1},
	FLAIL_STEP: {"time": 0.46, "from": 0.14, "to": 0.32, "pos": Vector2(24, 0), "size": Vector2(48, 24), "lunge": 30.0, "damage": 2},
}

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
var state := State.NORMAL
var facing := 1

var coyote := 0.0
var jump_buffer := 0.0
var used_double_jump := false
var jump_cut_done := false

var dash_timer := 0.0
var dash_cooldown := 0.0
var air_dash_used := false
var ghost_timer := 0.0

var attack_step := 0
var attack_timer := 0.0
var combo_queued := false
var hit_this_swing: Array = []
var arrow_shot := false

var sword_frames: SpriteFrames
var bow_frames: SpriteFrames
var flail_frames: SpriteFrames
## La bola y la cadena mientras dura el golpe de mangual.
var flail: Node2D = null

var invuln := 0.0
var hurt_timer := 0.0

var charge := 0.0
var charge_ready := false

var wall_slide := false
var wall_dir := 0.0  # -1 pared a la izquierda, 1 a la derecha
var wall_lock := 0.0
## Vagoneta en la que va montado (las cuevas): no se camina, solo se salta.
var cart: Node2D = null

## Caballo que monta ahora (scripts/ride/horse.gd), o el globo en el que va
## (scripts/descent/balloon.gd).
var horse: Node2D = null

## La garra que lo tiene atrapado, y cuántas veces ha forcejeado.
var holder: Node2D
var struggle := 0

## Tirolina por la que se desliza (scripts/props/zipline.gd).
var zip: Node2D = null
## Camina solo hacia ese lado, sin hacer caso a los botones (entrar en un
## pueblo): parte de la velocidad normal, con signo; 0 = manda el jugador.
var auto_walk := 0.0
## Empuje del viento en este cuadro; lo pone wind_zone.gd.
var wind := 0.0

var vine: Node2D = null
var swing_len := 40.0
var swing_angle := 0.0
var swing_vel := 0.0
var vine_cooldown := 0.0

var squash := Vector2.ONE
var was_on_floor := true
var fall_speed := 0.0
var run_dust_timer := 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_area: Area2D = $AttackArea
@onready var attack_shape: CollisionShape2D = get_node("AttackArea/attack-collision")
@onready var base_scale: Vector2 = sprite.scale
@onready var base_pos: Vector2 = sprite.position

var sfx := {}


func _ready() -> void:
	add_to_group("jugador")
	collision_layer = 2
	collision_mask = 1
	attack_area.collision_layer = 0
	attack_area.collision_mask = 4 | ORB_LAYER
	attack_area.monitoring = true
	attack_shape.shape = attack_shape.shape.duplicate()
	attack_shape.disabled = true
	sprite.sprite_frames.set_animation_loop("peleando", false)
	sword_frames = sprite.sprite_frames
	bow_frames = _make_weapon_frames(BOW_SHEETS, SHOT.time)
	flail_frames = _make_weapon_frames(FLAIL_SHEETS, ATTACKS[FLAIL_STEP].time)
	GameManager.weapon_changed.connect(_update_weapon_frames)
	_update_weapon_frames()
	sprite.play("default")
	var aura := Node2D.new()
	aura.name = "Escudo"
	aura.set_script(preload("res://scripts/shield_aura.gd"))
	add_child(aura)
	_add_sfx("jump", "res://assets/sounds/jump.wav", -6.0)
	_add_sfx("hurt", "res://assets/sounds/hurt.wav", 0.0)
	_add_sfx("swing", "res://assets/sounds/tap.wav", -4.0)
	_add_sfx("hit", "res://assets/sounds/explosion.wav", -12.0)
	_add_sfx("bow", "res://assets/sounds/arco.wav", -4.0)
	_add_sfx("flail", "res://assets/sounds/mangual.wav", -4.0)
	_add_sfx("dash", "res://assets/sounds/power_up.wav", -16.0)


func _add_sfx(key: String, path: String, db: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.volume_db = db
	add_child(p)
	sfx[key] = p


func _play(key: String, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = sfx.get(key)
	if p:
		p.pitch_scale = pitch * randf_range(0.95, 1.05)
		p.play()


func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	match state:
		State.NORMAL:
			_state_normal(delta)
		State.ATTACK:
			_state_attack(delta)
		State.DASH:
			_state_dash(delta)
		State.HURT:
			_state_hurt(delta)
		State.RIDE:
			_state_ride(delta)
		State.HELD:
			_state_held(delta)
		State.SWING:
			_state_swing(delta)
			_update_visuals(delta)
			return
		State.ZIP:
			_state_zip(delta)
			_update_visuals(delta)
			return
		State.FLOAT:
			_state_float(delta)
			_update_visuals(delta)
			return
		State.DEAD:
			velocity.y = minf(velocity.y + gravity * delta, MAX_FALL)
	if state != State.DEAD:
		_move_with_wind()
		_after_move()
	else:
		position += velocity * delta
	_update_visuals(delta)


## El viento mueve a Sai sin cambiar su propia velocidad.
func _move_with_wind() -> void:
	var push := wind
	wind = 0.0
	if state in [State.DASH, State.HELD, State.RIDE]:
		push = 0.0
	elif is_on_floor():
		push *= WIND_ON_FLOOR
	velocity.x += push
	move_and_slide()
	if not is_on_wall():
		velocity.x -= push


func _tick_timers(delta: float) -> void:
	coyote = maxf(coyote - delta, 0.0)
	jump_buffer = maxf(jump_buffer - delta, 0.0)
	dash_cooldown = maxf(dash_cooldown - delta, 0.0)
	invuln = maxf(invuln - delta, 0.0)
	vine_cooldown = maxf(vine_cooldown - delta, 0.0)
	wall_lock = maxf(wall_lock - delta, 0.0)
	if Input.is_action_just_pressed("switch_weapon"):
		_switch_weapon()
	_tick_charge(delta)
	if is_on_floor():
		coyote = COYOTE_TIME
		used_double_jump = false
		air_dash_used = false
	if Input.is_action_just_pressed("jump"):
		jump_buffer = JUMP_BUFFER_TIME


# ====== ESTADOS ======

func _state_normal(delta: float) -> void:
	_apply_gravity(delta)
	if auto_walk != 0.0:
		facing = 1 if auto_walk > 0.0 else -1
		_run(auto_walk, delta)
		_update_animation()
		return
	var dir := Input.get_axis("move_left", "move_right")
	if cart and is_instance_valid(cart) and cart.carrying(self):
		dir = 0.0
		velocity.x = 0.0 if is_on_floor() else cart.ride_speed()
	elif wall_lock > 0.0:
		dir = 0.0
		velocity.x = move_toward(velocity.x, 0.0, 120.0 * delta)
	else:
		_run(dir, delta)
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1
	_update_wall_slide(dir)
	_try_jump()
	if Input.is_action_just_released("jump") and velocity.y < 0.0 and not jump_cut_done:
		velocity.y *= JUMP_CUT
		jump_cut_done = true
	if Input.is_action_just_pressed("dash"):
		_try_dash()
	elif Input.is_action_just_pressed("attack"):
		if _bow_ready():
			_start_shot()
		elif GameManager.weapon == GameManager.Weapon.FLAIL:
			_start_attack(FLAIL_STEP)
		else:
			_start_attack(1 if is_on_floor() else 3)
	# Si acaba de atacar o de hacer dash, ese dibujo ya está puesto.
	if state == State.NORMAL:
		_update_animation()


func _state_attack(delta: float) -> void:
	attack_timer += delta
	if attack_step == SHOT_STEP:
		_state_shot(delta)
		return
	var data: Dictionary = ATTACKS[attack_step]
	if attack_step == 3:
		# En el aire Sai queda un instante suspendido.
		velocity.y = minf(velocity.y + gravity * 0.45 * delta, MAX_FALL)
		var dir := Input.get_axis("move_left", "move_right")
		velocity.x = move_toward(velocity.x, dir * RUN_SPEED, AIR_ACCEL * delta)
	elif attack_step == FLAIL_STEP and not is_on_floor():
		_apply_gravity(delta)
		_run(Input.get_axis("move_left", "move_right"), delta)
	else:
		_apply_gravity(delta)
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * 0.8 * delta)
	if Input.is_action_just_pressed("attack") and attack_step == 1 and attack_timer > 0.06:
		combo_queued = true
	if Input.is_action_just_pressed("jump") and (is_on_floor() or coyote > 0.0):
		_end_attack()
		_try_jump()
		return
	var active: bool = attack_timer >= data.from and attack_timer <= data.to
	if attack_step == FLAIL_STEP:
		_fit_flail(data)
	attack_shape.disabled = not active
	if active:
		_check_attack_hits(data)
	if attack_timer >= data.time:
		if combo_queued and is_on_floor():
			_start_attack(2)
		else:
			_end_attack()


func _state_dash(delta: float) -> void:
	dash_timer -= delta
	velocity = Vector2(facing * DASH_SPEED, 0.0)
	ghost_timer -= delta
	if ghost_timer <= 0.0:
		ghost_timer = 0.03
		_spawn_ghost()
	if dash_timer <= 0.0 or is_on_wall():
		state = State.NORMAL
		velocity.x = facing * RUN_SPEED


func _state_hurt(delta: float) -> void:
	hurt_timer -= delta
	_apply_gravity(delta)
	velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
	if hurt_timer <= 0.0:
		state = State.NORMAL


# ====== LIANAS ======

func can_grab_vine() -> bool:
	return state == State.NORMAL and not is_on_floor() and vine_cooldown <= 0.0


func grab_vine(v: Node2D) -> void:
	vine = v
	v.attached = self
	var d := global_position - v.global_position
	swing_len = clampf(d.length(), 24.0, v.length)
	swing_angle = atan2(d.x, d.y)
	# La velocidad que traía se convierte en balanceo.
	swing_vel = clampf(velocity.x / swing_len, -3.5, 3.5)
	state = State.SWING
	used_double_jump = false
	air_dash_used = false
	squash = Vector2(0.85, 1.15)
	sprite.play("saltando")


func _state_swing(delta: float) -> void:
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1
	# Péndulo: gravedad, impulso del jugador y un poco de roce.
	swing_vel += (-gravity / swing_len * sin(swing_angle) + dir * 3.2) * delta
	swing_vel *= 1.0 - 0.25 * delta
	swing_angle = clampf(swing_angle + swing_vel * delta, -1.35, 1.35)
	var prev := global_position
	global_position = vine.global_position + Vector2(sin(swing_angle), cos(swing_angle)) * swing_len
	velocity = (global_position - prev) / maxf(delta, 0.001)
	sprite.rotation = -swing_angle * 0.5
	if Input.is_action_just_pressed("jump"):
		release_vine(true)
	elif vine.is_in_group("globos") and Input.is_action_just_pressed("attack"):
		# De las cuerdas de los globos se suelta dando un espadazo.
		release_vine()
		velocity.y = -130.0
		_start_attack(3)


func release_vine(jump := false) -> void:
	if vine == null:
		return
	vine.release()
	vine = null
	vine_cooldown = 0.35
	state = State.NORMAL
	sprite.rotation = 0.0
	var tangent := Vector2(cos(swing_angle), -sin(swing_angle)) * swing_vel * swing_len
	velocity = tangent
	if jump:
		velocity.y = minf(velocity.y, 0.0) - 230.0
		velocity.x += facing * 40.0
		jump_cut_done = true
		_play("jump")
		squash = Vector2(0.75, 1.3)


# ====== TIROLINA ======

func grab_zip(z: Node2D) -> void:
	zip = z
	state = State.ZIP
	facing = 1 if z.direction().x >= 0.0 else -1
	used_double_jump = false
	air_dash_used = false
	jump_buffer = 0.0
	squash = Vector2(0.85, 1.15)
	sprite.play("saltando")


func _state_zip(delta: float) -> void:
	var prev := global_position
	var arrived: bool = zip.slide(self, delta)
	velocity = (global_position - prev) / maxf(delta, 0.001)
	if Input.is_action_just_pressed("jump"):
		release_zip(-250.0)
	elif arrived:
		release_zip(-120.0)


## Se suelta de la tirolina con un salto y conserva el impulso.
func release_zip(jump_speed := 0.0) -> void:
	if zip == null:
		return
	zip.release()
	zip = null
	vine_cooldown = 0.5
	state = State.NORMAL
	jump_buffer = 0.0
	velocity = Vector2(facing * RUN_SPEED, jump_speed)
	jump_cut_done = true
	if jump_speed < 0.0:
		_play("jump")


# ====== ATRAPADO POR UNA GARRA ======

## Quien lo agarra debe tener grip(), el punto donde cuelga Sai. Devuelve
## false si ahora no se le puede atrapar (dash, recién golpeado...).
func grab(by: Node2D) -> bool:
	if invuln > 0.0 or state not in [State.NORMAL, State.ATTACK]:
		return false
	_end_attack()
	holder = by
	struggle = 0
	state = State.HELD
	sprite.play("cayendo")
	_play("hurt", 1.3)
	Fx.shake(2.0, 0.12)
	_notice("¡Pulsa saltar!")
	return true


func let_go() -> void:
	holder = null
	jump_buffer = 0.0
	sprite.rotation = 0.0
	if state == State.HELD:
		state = State.NORMAL
		velocity = Vector2.ZERO


func _state_held(delta: float) -> void:
	if not is_instance_valid(holder):
		let_go()
		return
	velocity = ((holder.grip() - global_position) / maxf(delta, 0.001)).limit_length(260.0)
	sprite.rotation = move_toward(sprite.rotation, 0.0, 3.0 * delta)
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("attack"):
		struggle += 1
		sprite.rotation = 0.35 if struggle % 2 else -0.35
		squash = Vector2(1.2, 0.85)
		_play("swing", 1.4)
		if struggle >= ESCAPE_PRESSES:
			let_go()
			invuln = 0.6
			velocity = Vector2(0, -120)
			jump_cut_done = true
			_play("jump")


# ====== A CABALLO ======

func is_riding() -> bool:
	return state == State.RIDE


func mount(h: Node2D) -> void:
	if vine:
		release_vine()
	_end_attack()
	horse = h
	state = State.RIDE
	facing = 1
	jump_buffer = 0.0
	attack_area.scale.x = 1.0
	$Escudo.cover_horse(true)
	sprite.play("saltando")


## Baja de un salto por delante del caballo.
func dismount() -> void:
	if state != State.RIDE:
		return
	_end_attack()
	horse = null
	$Escudo.cover_horse(false)
	state = State.NORMAL
	velocity = Vector2(RUN_SPEED, -190.0)
	wall_lock = 0.4  # conserva el impulso para caer al lado, no encima
	jump_cut_done = true
	_play("jump")


func _state_ride(delta: float) -> void:
	_apply_gravity(delta)
	velocity.x = move_toward(velocity.x, horse.target_speed(), RIDE_ACCEL * delta)
	if jump_buffer > 0.0 and coyote > 0.0 and horse.can_jump():
		_jump()
		velocity.y = RIDE_JUMP
	elif is_on_floor() and is_on_wall() and horse.can_jump():
		# Un escalón: el caballo lo sube solo, nunca se queda atascado.
		velocity.y = RIDE_JUMP * 0.7
		jump_cut_done = true
	if Input.is_action_just_released("jump") and velocity.y < 0.0 and not jump_cut_done:
		velocity.y *= RIDE_JUMP_CUT
		jump_cut_done = true
	if attack_step == 0:
		sprite.play("saltando")
		sprite.frame = 0
	_mounted_attack(delta)


## Ataque montado, a caballo o en globo: no frena ni cambia de estado.
func _mounted_attack(delta: float) -> void:
	if attack_step == 0:
		if Input.is_action_just_pressed("attack"):
			if _bow_ready():
				_start_shot()
			else:
				_start_ride_attack()
		return
	attack_timer += delta
	if attack_step == SHOT_STEP:
		_tick_shot()
		return
	var data := _mounted_data(attack_step == FLAIL_STEP)
	var active: bool = attack_timer >= data.from and attack_timer <= data.to
	attack_shape.disabled = not active
	if active:
		_check_attack_hits(data)
	if attack_timer >= data.time:
		_end_attack()


func _mounted_data(with_flail: bool) -> Dictionary:
	if with_flail:
		return RIDE_FLAIL
	return FLOAT_ATTACK if state == State.FLOAT else RIDE_ATTACK


func _start_ride_attack() -> void:
	var with_flail := GameManager.weapon == GameManager.Weapon.FLAIL
	var data := _mounted_data(with_flail)
	attack_area.scale.x = facing
	attack_step = FLAIL_STEP if with_flail else 1
	attack_timer = 0.0
	hit_this_swing.clear()
	(attack_shape.shape as RectangleShape2D).size = data.size
	attack_shape.position = data.pos
	sprite.play("peleando")
	sprite.frame = 0
	if with_flail:
		_swing_flail(data)
		return
	_play("swing", 1.1)
	_spawn_slash(1)


# ====== EN GLOBO ======

func board(b: Node2D) -> void:
	release_vine()
	release_zip()
	_end_attack()
	horse = b
	state = State.FLOAT
	auto_walk = 0.0
	velocity = Vector2.ZERO
	jump_buffer = 0.0


## El globo ya no está: sale por los aires.
func leave_balloon(push: Vector2) -> void:
	if state != State.FLOAT:
		return
	_end_attack()
	horse = null
	state = State.NORMAL
	velocity = push
	jump_buffer = 0.0
	jump_cut_done = true
	used_double_jump = false
	air_dash_used = false


## El globo se mueve solo (descent.gd); aquí va pegado a él y pelea.
func _state_float(delta: float) -> void:
	global_position = global_position.move_toward(horse.global_position, BOARD_SPEED * delta)
	if not horse.steerable:
		_hang()
		return
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0 and attack_step == 0:
		facing = 1 if dir > 0.0 else -1
	if attack_step == 0:
		_hang()
	_mounted_attack(delta)


## Colgado de la cuerda, con las piernas recogidas.
func _hang() -> void:
	sprite.play("saltando")
	sprite.frame = 0


# ====== ATAQUE CARGADO ======

func _tick_charge(delta: float) -> void:
	# La onda de luz sale de la espada, no de las otras armas.
	if not GameManager.has_ability("charged_attack") or state == State.DEAD or GameManager.weapon != GameManager.Weapon.SWORD:
		charge = 0.0
		charge_ready = false
		return
	if Input.is_action_pressed("attack") and state in [State.NORMAL, State.ATTACK, State.RIDE, State.FLOAT]:
		charge += delta
		if charge >= CHARGE_TIME and not charge_ready:
			charge_ready = true
			_play("dash", 2.0)
			Fx.puff(get_parent(), global_position, Color(0.7, 0.95, 1.0))
		elif charge > 0.25 and int(charge * 20.0) % 4 == 0:
			Fx.dust(get_parent(), global_position + Vector2(randf_range(-8, 8), randf_range(-10, 4)), 1)
	else:
		if charge_ready and state in [State.NORMAL, State.ATTACK, State.RIDE, State.FLOAT]:
			fire_light_wave()
		charge = 0.0
		charge_ready = false


func fire_light_wave() -> void:
	if state == State.ATTACK:
		_end_attack()
	var w := Area2D.new()
	w.set_script(LIGHT_WAVE)
	w.dir = facing
	w.global_position = global_position + Vector2(facing * 12, -2)
	if state == State.RIDE:
		# Sale a la altura de Sai y más rápido que el galope.
		w.global_position.y += horse.seat().y
		w.speed += velocity.x
	get_parent().add_child(w)
	_play("swing", 0.7)
	_play("dash", 1.2)
	Fx.shake(2.5, 0.15)
	squash = Vector2(1.3, 0.8)
	velocity.x -= facing * 60.0


# ====== ARCO ======

## Las animaciones de siempre con las hojas de otra arma; el golpe dura time.
func _make_weapon_frames(sheets: Dictionary, time: float) -> SpriteFrames:
	var f: SpriteFrames = sword_frames.duplicate()
	for anim in sheets:
		for i in f.get_frame_count(anim):
			var at: AtlasTexture = f.get_frame_texture(anim, i).duplicate()
			at.atlas = sheets[anim]
			f.set_frame(anim, i, at, f.get_frame_duration(anim, i))
	f.set_animation_speed("peleando", 4.0 / time)
	return f


## Cambia de dibujo sin perder la animación que iba sonando.
func _update_weapon_frames() -> void:
	var f: SpriteFrames = [sword_frames, bow_frames, flail_frames][GameManager.weapon]
	if sprite.sprite_frames == f:
		return
	var anim := sprite.animation
	var frame := sprite.frame
	sprite.sprite_frames = f
	sprite.play(anim)
	sprite.frame = frame


func _switch_weapon() -> void:
	# A mitad de un golpe o de un disparo no se cambia.
	if state == State.DEAD or attack_step != 0:
		return
	if GameManager.switch_weapon():
		_play("swing", 1.5)
		squash = Vector2(1.15, 0.9)


## true si toca disparar. Con el arco vacío, Sai vuelve solo a la espada.
func _bow_ready() -> bool:
	if GameManager.weapon != GameManager.Weapon.BOW:
		return false
	if GameManager.arrows > 0:
		return true
	GameManager.equip(GameManager.Weapon.SWORD)
	_notice("¡Sin flechas!")
	return false


func _start_shot() -> void:
	if state not in [State.RIDE, State.FLOAT]:
		state = State.ATTACK
	attack_step = SHOT_STEP
	attack_timer = 0.0
	arrow_shot = false
	combo_queued = false
	sprite.speed_scale = 1.0
	sprite.play("peleando")
	sprite.frame = 0


func _state_shot(delta: float) -> void:
	_apply_gravity(delta)
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * 0.8 * delta)
	else:
		_run(Input.get_axis("move_left", "move_right"), delta)
	_tick_shot()


func _tick_shot() -> void:
	if not arrow_shot and attack_timer >= SHOT.release:
		arrow_shot = true
		_fire_arrow()
	if attack_timer >= SHOT.time:
		_end_attack()


func _fire_arrow() -> void:
	if not GameManager.use_arrow():
		return
	var a := Area2D.new()
	a.set_script(ARROW)
	a.dir = facing
	a.position = global_position + Vector2(facing * 8, 0)
	if state == State.RIDE:
		a.position.y += horse.seat().y
		a.speed += velocity.x
	get_parent().add_child(a)
	_play("bow")
	squash = Vector2(0.9, 1.08)


## Aviso corto que sube desde la cabeza de Sai.
func _notice(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", preload("res://assets/fonts/PixelOperator8-Bold.ttf"))
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color(1.0, 0.75, 0.4))
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.1))
	l.add_theme_constant_override("outline_size", 3)
	l.z_index = 20
	add_child(l)
	l.position = Vector2(-l.get_minimum_size().x / 2.0, -32)
	var t := l.create_tween()
	t.tween_property(l, "position:y", -44.0, 0.9)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.5)
	t.tween_callback(l.queue_free)


# ====== MANGUAL ======

func _swing_flail(data: Dictionary) -> void:
	flail = FLAIL.new()
	flail.facing = facing
	flail.time = data.time
	flail.reach = data.pos.x + data.size.x / 2.0
	if state == State.RIDE:
		flail.position = horse.seat()
	add_child(flail)
	_play("flail")


## El golpe es largo: se corta en la pared, para no dar a lo que hay detrás.
func _fit_flail(data: Dictionary) -> void:
	var reach: float = data.pos.x + data.size.x / 2.0
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(facing * reach, 0), 1, [get_rid()])
	var wall := get_world_2d().direct_space_state.intersect_ray(q)
	if not wall.is_empty():
		# Un poco más allá, para alcanzar los bloques que se rompen.
		reach = minf(reach, absf(wall.position.x - global_position.x) + 5.0)
	(attack_shape.shape as RectangleShape2D).size.x = reach
	attack_shape.position.x = reach / 2.0
	flail.reach = reach


# ====== MOVIMIENTO ======

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, MAX_FALL)


func _run(dir: float, delta: float) -> void:
	var accel := ACCEL if is_on_floor() else AIR_ACCEL
	if dir != 0.0:
		velocity.x = move_toward(velocity.x, dir * RUN_SPEED, accel * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, (FRICTION if is_on_floor() else AIR_ACCEL) * delta)


func _try_jump() -> void:
	if jump_buffer <= 0.0:
		return
	if coyote > 0.0:
		_jump()
	elif wall_slide:
		_wall_jump()
	elif GameManager.has_ability("double_jump") and not used_double_jump:
		used_double_jump = true
		_jump()
		Fx.puff(get_parent(), global_position + Vector2(0, FEET), Color(0.6, 0.95, 1.0))


## Pegado a una pared en el aire y empujando hacia ella: cae despacio.
func _update_wall_slide(dir: float) -> void:
	wall_slide = false
	if not GameManager.has_ability("wall_jump") or is_on_floor() or not is_on_wall():
		return
	var n := get_wall_normal().x
	if n == 0.0 or dir == 0.0 or signf(dir) != -signf(n):
		return
	wall_slide = true
	wall_dir = -signf(n)
	if velocity.y > WALL_SLIDE_SPEED:
		velocity.y = WALL_SLIDE_SPEED
		if Engine.get_physics_frames() % 6 == 0:
			Fx.dust(get_parent(), global_position + Vector2(wall_dir * 6, 2), 1)


func _wall_jump() -> void:
	wall_slide = false
	used_double_jump = false
	air_dash_used = false
	facing = -int(wall_dir)
	velocity.x = -wall_dir * WALL_JUMP_PUSH
	wall_lock = WALL_LOCK_TIME
	_jump()
	Fx.puff(get_parent(), global_position + Vector2(wall_dir * 6, 0), Color(0.85, 0.75, 1.0))


func _jump() -> void:
	# Habilidad del primer fragmento del Cristal del Alba: salto más alto.
	velocity.y = JUMP_VELOCITY * (1.15 if GameManager.has_ability("high_jump") else 1.0)
	jump_buffer = 0.0
	coyote = 0.0
	jump_cut_done = false
	squash = Vector2(0.7, 1.35)
	_play("jump")
	if is_on_floor():
		Fx.dust(get_parent(), global_position + Vector2(0, FEET), 5)


func _try_dash() -> void:
	if dash_cooldown > 0.0:
		return
	if not is_on_floor():
		if air_dash_used:
			return
		air_dash_used = true
	state = State.DASH
	dash_timer = DASH_TIME
	dash_cooldown = DASH_COOLDOWN
	ghost_timer = 0.0
	squash = Vector2(1.4, 0.75)
	sprite.play("caminando")
	sprite.pause()
	_play("dash", 1.6)
	if is_on_floor():
		Fx.dust(get_parent(), global_position + Vector2(-facing * 4, FEET), 6)


func _after_move() -> void:
	var on_floor := is_on_floor()
	if on_floor and not was_on_floor:
		# Aterrizaje: aplastado proporcional a la velocidad de caída.
		var k := clampf(fall_speed / 400.0, 0.15, 1.0)
		squash = Vector2(1.0 + 0.4 * k, 1.0 - 0.35 * k)
		if fall_speed > 120.0:
			Fx.dust(get_parent(), global_position + Vector2(0, FEET), 8)
	if on_floor and absf(velocity.x) > 60.0 and state == State.NORMAL:
		run_dust_timer -= get_physics_process_delta_time()
		if run_dust_timer <= 0.0:
			run_dust_timer = 0.2
			Fx.dust(get_parent(), global_position + Vector2(-facing * 3, FEET), 2)
	fall_speed = velocity.y if not on_floor else 0.0
	was_on_floor = on_floor


# ====== ATAQUE ======

func _start_attack(step: int) -> void:
	state = State.ATTACK
	attack_step = step
	attack_timer = 0.0
	combo_queued = false
	hit_this_swing.clear()
	var data: Dictionary = ATTACKS[step]
	var rect: RectangleShape2D = attack_shape.shape
	rect.size = data.size
	attack_shape.position = data.pos
	attack_shape.disabled = true
	attack_area.scale.x = facing
	if data.lunge > 0.0 and is_on_floor():
		velocity.x = facing * data.lunge
	sprite.speed_scale = 1.0 if step != 2 else 1.3
	sprite.play("peleando")
	sprite.frame = 0
	if step == FLAIL_STEP:
		_swing_flail(data)
		return
	_play("swing", 1.0 + 0.2 * (step - 1))
	_spawn_slash(step)
	if step == 2:
		squash = Vector2(1.25, 0.85)


func _end_attack() -> void:
	if state not in [State.RIDE, State.FLOAT]:
		state = State.NORMAL
	attack_step = 0
	# Diferido: un golpe puede llegar en plena señal de colisión.
	attack_shape.set_deferred("disabled", true)
	if flail:
		flail.queue_free()
		flail = null
	sprite.speed_scale = 1.0
	sprite.rotation = 0.0


func _check_attack_hits(data: Dictionary) -> void:
	var hit_any := false
	for area in attack_area.get_overlapping_areas():
		if area.has_method("cut"):
			area.cut()
	for body in attack_area.get_overlapping_bodies():
		if body in hit_this_swing or not body.has_method("take_damage"):
			continue
		if body.get("dead"):
			continue
		hit_this_swing.append(body)
		# Solo el mangual rompe escudos; ese golpe se gasta en romperlo.
		if not (attack_step == FLAIL_STEP and body.has_method("break_shield") and body.break_shield(global_position)):
			body.take_damage(data.damage, global_position)
		hit_any = true
	if hit_any:
		_play("hit", 1.4)
		var heavy := attack_step in [2, FLAIL_STEP]
		Fx.hitstop(0.08 if heavy else 0.05)
		Fx.shake(3.0 if heavy else 1.5, 0.12)
		if attack_step == 3:
			# Rebote al golpear en el aire.
			velocity.y = -200.0
			used_double_jump = false
			air_dash_used = false


## Arco blanco que dibuja el corte de la espada.
func _spawn_slash(step: int) -> void:
	var arc := Polygon2D.new()
	var pts := PackedVector2Array()
	var r_out := 13.0 if step != 2 else 16.0
	var r_in := r_out - 4.0
	var a0 := -1.3
	var a1 := 1.0
	if step == 2:
		a0 = -0.5
		a1 = 0.6
	elif step == 3:
		a0 = -0.6
		a1 = 1.8
	var n := 8
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		pts.append(Vector2(cos(a), sin(a)) * r_out)
	for i in range(n, -1, -1):
		var a := lerpf(a0, a1, float(i) / n)
		pts.append(Vector2(cos(a), sin(a)) * r_in * (0.6 if i == 0 or i == n else 1.0))
	arc.polygon = pts
	arc.color = Color(1, 1, 1, 0.85) if step != 2 else Color(1, 0.95, 0.7, 0.9)
	arc.position = Vector2(2 * facing, -2)
	arc.scale = Vector2(facing, 1)
	arc.z_index = 6
	if state in [State.RIDE, State.FLOAT]:
		arc.position += horse.seat()
		arc.scale *= 1.7
	add_child(arc)
	var t := arc.create_tween().set_parallel()
	t.tween_property(arc, "scale", arc.scale * 1.25, 0.14)
	t.tween_property(arc, "modulate:a", 0.0, 0.16)
	t.chain().tween_callback(arc.queue_free)


func _spawn_ghost() -> void:
	var g := Sprite2D.new()
	g.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	g.flip_h = sprite.flip_h
	g.global_position = sprite.global_position
	g.scale = sprite.scale
	g.modulate = Color(0.55, 0.85, 1.0, 0.6)
	g.z_index = 4
	get_parent().add_child(g)
	var t := g.create_tween()
	t.tween_property(g, "modulate:a", 0.0, 0.2)
	t.tween_callback(g.queue_free)


# ====== DAÑO ======

func is_attacking_now() -> bool:
	return state == State.ATTACK


func take_hit(amount: int, from_pos: Vector2) -> void:
	if invuln > 0.0 or state == State.DEAD or state == State.DASH:
		return
	if state == State.SWING:
		release_vine()
	release_zip()
	if holder:
		let_go()
	_end_attack()
	var had_shield := GameManager.shield > 0
	var left := GameManager.damage(amount)
	_play("hurt")
	Fx.shake(3.0 if not had_shield else 1.5, 0.2)
	Fx.hitstop(0.08)
	Fx.flash(sprite, Color(0.6, 1.4, 3.0) if had_shield else Color(3, 0.6, 0.6), 0.25)
	if left <= 0:
		die()
		return
	if state in [State.RIDE, State.FLOAT]:
		# No se cae: el caballo se frena y vuelve a coger velocidad; el globo
		# se tambalea.
		invuln = INVULN_TIME
		velocity.x *= 0.55
		horse.stumble()
		return
	state = State.HURT
	hurt_timer = HURT_TIME
	invuln = INVULN_TIME
	var push := signf(global_position.x - from_pos.x)
	if push == 0.0:
		push = -facing
	velocity = Vector2(push * 160.0, -170.0)


## Rebote al pisar un enemigo.
func bounce() -> void:
	velocity.y = -230.0
	used_double_jump = false
	air_dash_used = false
	squash = Vector2(0.75, 1.3)
	Fx.hitstop(0.04)


func die() -> void:
	if state == State.DEAD:
		return
	if vine:
		release_vine()
	release_zip()
	if holder:
		let_go()
	if horse:
		horse.run_away()
		horse = null
	state = State.DEAD
	invuln = 0.0
	velocity = Vector2(0, -220)
	$CollisionShape2D.set_deferred("disabled", true)
	sprite.play("cayendo")
	var t := create_tween()
	t.tween_property(sprite, "rotation", facing * -PI, 0.6)
	await get_tree().create_timer(1.1, false).timeout
	GameManager.lose_life()


## Caer al vacío quita una vida completa.
func fall_death() -> void:
	if state == State.DEAD:
		return
	if vine:
		release_vine()
	release_zip()
	state = State.DEAD
	velocity = Vector2.ZERO
	_play("hurt")
	Fx.shake(2.0, 0.2)
	await get_tree().create_timer(0.6, false).timeout
	GameManager.lose_life()


# ====== VISUALES ======

func _update_animation() -> void:
	if is_on_floor():
		if absf(velocity.x) > 8.0:
			sprite.play("caminando")
			sprite.speed_scale = clampf(absf(velocity.x) / RUN_SPEED, 0.5, 1.2)
		else:
			sprite.play("default")
			sprite.speed_scale = 1.0
	else:
		sprite.speed_scale = 1.0
		if velocity.y < 0.0:
			sprite.play("saltando")
		else:
			sprite.play("cayendo")


func _update_visuals(delta: float) -> void:
	sprite.flip_h = facing < 0
	squash = squash.lerp(Vector2.ONE, minf(1.0, 14.0 * delta))
	sprite.scale = base_scale * squash
	sprite.position = base_pos + Vector2(0, FEET * (1.0 - squash.y))
	if state == State.RIDE:
		sprite.position += horse.seat()
	if state == State.ATTACK and attack_step == 3:
		sprite.rotation = facing * 0.25
	elif state != State.DEAD and state != State.SWING:
		sprite.rotation = 0.0
	# Brillo azul con el ataque cargado listo.
	if charge_ready:
		var k := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 60.0)
		sprite.self_modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.6, 2.0, 2.4), k)
	else:
		sprite.self_modulate = Color.WHITE
	# Parpadeo durante la invencibilidad.
	if invuln > 0.0:
		sprite.modulate.a = 0.35 if int(invuln * 16.0) % 2 == 0 else 1.0
	else:
		sprite.modulate.a = 1.0
