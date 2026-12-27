extends EnemyBase
## Robot peleador del pueblo: patrulla y, si ve a Sai, corre hacia él, echa el
## puño atrás (aviso) y da dos puñetazos seguidos. Después descansa un momento:
## es la ocasión para golpearlo. No se tira de los tejados.

const CU := preload("res://scripts/castle/castle_util.gd")
const SND_AIM := "res://assets/sounds/boss/robot_servo.wav"
const SND_PUNCH := "res://assets/sounds/mangual.wav"
const SND_BOOM := "res://assets/sounds/explosion.wav"

enum { PATROL, CHASE, WINDUP, PUNCH_A, PUNCH_B, REST }

@export var windup_time := 0.45
@export var punch_time := 0.2
## Cuántos golpes seguidos da (1 o 2).
@export var combo := 2
## Hasta dónde llega el golpe, desde el centro del robot.
@export var reach := 30.0
## Hasta qué altura llega el golpe: más arriba, Sai lo salta.
@export var reach_up := 34.0
## Se planta a esta distancia, donde la espada de Sai también lo alcanza.
@export var stand_off := 19.0
## Impulso hacia delante con cada golpe.
@export var lunge := 70.0
@export var sight := 130.0
@export var chase_speed := 52.0
@export var rest_time := 0.9
## Cuánto se aleja de su sitio.
@export var leash := 110.0

var mode := PATROL
var t := 0.0
var home_x := 0.0
var _landed := false


func _ready() -> void:
	super._ready()
	home_x = global_position.x


func should_turn() -> bool:
	var away := global_position.x - home_x
	return super.should_turn() or (absf(away) > leash and signf(away) == direction)


func ai(delta: float) -> void:
	t += delta
	var p := get_player()
	var to := p.global_position - global_position if p else Vector2(INF, INF)
	match mode:
		PATROL:
			patrol()
			if absf(to.x) < sight and absf(to.y) < 36.0:
				_go(CHASE)
		CHASE:
			if absf(to.x) > sight * 1.4 or absf(to.y) > 60.0:
				_go(PATROL)
				return
			if absf(to.x) > 6.0:
				face_towards(p.global_position.x)
			if absf(to.x) < stand_off:
				velocity.x = 0.0
				if absf(to.y) < 28.0:
					_go(WINDUP)
					CU.sfx(self, SND_AIM, -10.0, 1.3)
				else:
					play_anim("idle")
				return
			if should_turn():
				velocity.x = 0.0
				play_anim("idle")
			else:
				velocity.x = direction * chase_speed
				play_anim("walk")
		WINDUP:
			_brake(delta)
			play_anim("windup")
			if t >= windup_time:
				_punch(PUNCH_A)
		PUNCH_A, PUNCH_B:
			_brake(delta)
			_hit_sai(p)
			if t >= punch_time:
				if mode == PUNCH_A and combo > 1:
					_punch(PUNCH_B)
				else:
					_go(REST)
		REST:
			_brake(delta)
			play_anim("idle")
			if t >= rest_time:
				_go(CHASE)


func _go(m: int) -> void:
	mode = m
	t = 0.0


func _punch(m: int) -> void:
	_go(m)
	_landed = false
	play_anim("punch_a" if m == PUNCH_A else "punch_b")
	# Un paso adelante con cada golpe, sin salirse del borde.
	velocity.x = 0.0 if should_turn() else direction * lunge
	CU.sfx(self, SND_PUNCH, -8.0, 1.2)


func _hit_sai(p: Node2D) -> void:
	if _landed or p == null:
		return
	var d := p.global_position - global_position
	if d.x * direction > -4.0 and d.x * direction < reach + 6.0 and d.y < 4.0 and d.y > -reach_up:
		_landed = true
		p.take_hit(1, global_position)


func _brake(delta: float) -> void:
	velocity.x = 0.0 if should_turn() else move_toward(velocity.x, 0.0, 400.0 * delta)


func take_damage(amount: int, from_pos: Vector2) -> void:
	# Un golpe le corta el ataque.
	_go(REST)
	t = rest_time * 0.5
	super.take_damage(amount, from_pos)
	if not dead:
		play_anim("hurt")


func die() -> void:
	if dead:
		return
	CU.sfx(self, SND_BOOM, -8.0)
	for k in 3:
		Fx.puff(get_parent(), global_position + Vector2(k * 8 - 8, -8 - k % 2 * 10), Color(1.0, 0.55, 0.25))
	super.die()
