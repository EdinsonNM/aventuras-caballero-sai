extends EnemyBase
## Robot de la Pradera Dorada: patrulla cerca de su sitio y, si ve a Sai, se
## planta, carga el cañón (aviso) y dispara dos bolas rojas. Las bolas se
## saltan, se rompen de un espadazo y la onda de luz las devuelve.

const ORB := preload("res://scripts/props/magic_orb.gd")
const SND_CHARGE := preload("res://assets/sounds/robot_carga.wav")
const SND_SHOT := preload("res://assets/sounds/robot_disparo.wav")
const SND_BOOM := preload("res://assets/sounds/explosion.wav")
const BALL_COLOR := Color(1.0, 0.16, 0.14)
const MUZZLE := Vector2(16, -14)
const CHARGE_TIME := 0.6
const BETWEEN := 0.32
## Cuánto puede inclinar el cañón, en radianes.
const MAX_TILT := 0.6

@export var sight := 165.0
@export var shots := 2
@export var rest := 1.9
@export var ball_speed := 105.0
## Cuánto se aleja de su sitio al patrullar.
@export var leash := 48.0

var home_x := 0.0
var cd := 0.6
var charge_t := -1.0
var left := 0
var recoil_t := 0.0


func _ready() -> void:
	super._ready()
	home_x = global_position.x


func should_turn() -> bool:
	var away := global_position.x - home_x
	return super.should_turn() or (absf(away) > leash and signf(away) == direction)


func ai(delta: float) -> void:
	cd = maxf(cd - delta, 0.0)
	recoil_t = maxf(recoil_t - delta, 0.0)
	var p := get_player()
	if charge_t >= 0.0:
		velocity.x = 0.0
		if recoil_t <= 0.0:
			play_anim("charge")
		charge_t -= delta
		if charge_t < 0.0:
			_shoot(p)
			left -= 1
			if left > 0:
				charge_t = BETWEEN
			else:
				cd = rest
		return
	if recoil_t > 0.0:
		velocity.x = 0.0
		return
	if p and _sees(p):
		face_towards(p.global_position.x)
		velocity.x = 0.0
		if cd <= 0.0:
			charge_t = CHARGE_TIME
			left = shots
			_sfx(SND_CHARGE, -8.0)
		else:
			play_anim("idle")
		return
	patrol()


func _sees(p: Node2D) -> bool:
	var d := p.global_position - global_position
	if absf(d.x) > sight or absf(d.y) > 80.0:
		return false
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -14), p.global_position, 1)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _shoot(p: Node2D) -> void:
	var from := global_position + Vector2(direction * MUZZLE.x, MUZZLE.y)
	var tilt := 0.0
	if p:
		var d := p.global_position - from
		tilt = clampf(atan2(d.y, maxf(absf(d.x), 1.0)), -MAX_TILT, MAX_TILT)
	var o := Area2D.new()
	o.set_script(ORB)
	o.color = BALL_COLOR
	o.speed = ball_speed
	o.life = 3.0
	get_parent().add_child(o)
	o.global_position = from
	o.launch(Vector2(cos(tilt) * direction, sin(tilt)))
	recoil_t = 0.16
	play_anim("shoot")
	_sfx(SND_SHOT, -5.0)
	Fx.puff(get_parent(), from, Color(1.0, 0.6, 0.4))


func take_damage(amount: int, from_pos: Vector2) -> void:
	# Un golpe le corta el disparo.
	charge_t = -1.0
	left = 0
	cd = maxf(cd, 0.8)
	super.take_damage(amount, from_pos)
	if not dead:
		play_anim("hurt")


func die() -> void:
	if dead:
		return
	_sfx(SND_BOOM, -8.0)
	for k in 3:
		Fx.puff(get_parent(), global_position + Vector2(k * 7 - 7, -8 - k % 2 * 8), Color(1.0, 0.55, 0.25))
	super.die()


func _sfx(s: AudioStream, db: float) -> void:
	var a := AudioStreamPlayer2D.new()
	a.stream = s
	a.volume_db = db
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)
