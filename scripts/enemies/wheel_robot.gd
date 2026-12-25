extends EnemyBase
## Robot de una rueda (solo en la Pradera Dorada). Rueda rápido hacia Sai, se
## para a media distancia, echa los brazos atrás (aviso) y los estira uno
## detrás del otro como resortes. Se esquiva saltando, alejándose o con el
## dash; mientras los recoge queda indefenso. Un golpe le corta el ataque.

const GLOVE := preload("res://assets/sprites/enemies/wheel_robot_glove.png")
const SPRING := preload("res://assets/sprites/enemies/wheel_robot_spring.png")
const SND_WIND := preload("res://assets/sounds/robot_resorte.wav")
const SND_PUNCH := preload("res://assets/sounds/robot_estira.wav")
const SND_BOOM := preload("res://assets/sounds/explosion.wav")
const SHOULDER := Vector2(3, -23)
const LINKS := 16
const WINDUP := 0.55
## Un puñetazo: sale, aguanta y vuelve. El segundo brazo sale LATER después.
const OUT := 0.16
const HOLD := 0.1
const BACK := 0.34
const LATER := 0.24
## Cuánto puede inclinar los brazos, en radianes.
const MAX_TILT := 0.5

@export var sight := 175.0
## Distancia a la que se para a golpear, y hasta dónde llegan los puños.
@export var stop_at := 66.0
@export var reach := 88.0
@export var chase_speed := 72.0
@export var rest := 1.25

var cd := 0.4
var wind_t := -1.0
var punch_t := -1.0
var tilt := 0.0
var length := 0.0
var arms: Array = []


func _ready() -> void:
	super._ready()
	# El brazo de detrás va más oscuro y por debajo del cuerpo.
	for k in 2:
		var arm := Node2D.new()
		arm.z_index = 1 if k == 0 else -1
		arm.modulate = Color.WHITE if k == 0 else Color(0.66, 0.64, 0.78)
		for i in LINKS:
			arm.add_child(_piece(SPRING))
		arm.add_child(_piece(GLOVE))
		add_child(arm)
		arms.append(arm)


func _piece(tex: Texture2D) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	return s


func ai(delta: float) -> void:
	cd = maxf(cd - delta, 0.0)
	if wind_t >= 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		play_anim("windup")
		wind_t -= delta
		if wind_t < 0.0:
			_punch()
		return
	if punch_t >= 0.0:
		velocity.x = 0.0
		play_anim("punch")
		_hit_player()
		punch_t += delta
		if punch_t > LATER + OUT + HOLD + BACK:
			punch_t = -1.0
			cd = rest
		return
	var p := get_player()
	if p == null or not _sees(p):
		patrol()
		return
	face_towards(p.global_position.x)
	var gap := absf(p.global_position.x - global_position.x)
	var want := 0.0
	if gap > stop_at + 4.0:
		want = chase_speed
	elif cd > 0.0 and gap < stop_at - 14.0:
		want = -speed  # se aparta rodando mientras descansa
	# Nunca se cae por un borde ni empuja una pared.
	if want > 0.0 and should_turn() or want < 0.0 and not _floor_behind():
		want = 0.0
	velocity.x = move_toward(velocity.x, want * direction, 260.0 * delta)
	play_anim("walk" if absf(velocity.x) > 4.0 else "idle")
	if cd <= 0.0 and gap < stop_at + 8.0 and is_on_floor():
		wind_t = WINDUP
		_sfx(SND_WIND, -8.0)


func _sees(p: Node2D) -> bool:
	var d := p.global_position - global_position
	return absf(d.x) < sight and absf(d.y) < 70.0 and _free_line(global_position + Vector2(0, -20), p.global_position) >= 1.0


## Parte del camino (0 a 1) que queda libre de paredes entre dos puntos.
func _free_line(a: Vector2, b: Vector2) -> float:
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(a, b, 1))
	return 1.0 if hit.is_empty() else a.distance_to(hit.position) / a.distance_to(b)


func _floor_behind() -> bool:
	var a := global_position + Vector2(-direction * 14.0, -4)
	return _free_line(a, a + Vector2(0, 14)) < 1.0


func _punch() -> void:
	punch_t = 0.0
	tilt = 0.0
	var p := get_player()
	var from := _shoulder()
	if p:
		var d := p.global_position - from
		tilt = clampf(atan2(d.y, maxf(absf(d.x), 1.0)), -MAX_TILT, MAX_TILT)
	# Los brazos no atraviesan paredes ni el suelo.
	var tip := from + _aim() * reach
	length = maxf(reach * _free_line(from, tip) - 5.0, 8.0)
	_sfx(SND_PUNCH, -4.0)
	get_tree().create_timer(LATER, false).timeout.connect(func():
		if punch_t >= 0.0:
			_sfx(SND_PUNCH, -5.0, 1.15))


func _shoulder() -> Vector2:
	return global_position + Vector2(SHOULDER.x * direction, SHOULDER.y)


func _aim() -> Vector2:
	return Vector2(cos(tilt) * direction, sin(tilt))


## Cuánto está estirado cada brazo ahora, de 0 a 1.
func stretch(k: int) -> float:
	var t := punch_t - LATER * k
	if punch_t < 0.0 or t <= 0.0:
		return 0.0
	if t < OUT:
		return sin(t / OUT * PI / 2.0)
	if t < OUT + HOLD:
		return 1.0
	return clampf(1.0 - (t - OUT - HOLD) / BACK, 0.0, 1.0)


func _hit_player() -> void:
	var p := get_player()
	if p == null:
		return
	for k in 2:
		var t := punch_t - LATER * k
		# Al recogerlos ya no hacen daño.
		if t < 0.0 or t > OUT + HOLD:
			continue
		var from := _shoulder()
		var fist := from + _aim() * length * stretch(k)
		var near := Geometry2D.get_closest_point_to_segment(p.global_position, from, fist)
		var d := p.global_position - near
		if absf(d.x) < 11.0 and absf(d.y) < 13.0:
			p.take_hit(contact_damage, global_position)


func _process(_delta: float) -> void:
	for k in 2:
		_place_arm(k)


func _place_arm(k: int) -> void:
	var arm: Node2D = arms[k]
	arm.visible = not dead
	var s := stretch(k)
	var from := Vector2((SHOULDER.x - k * 4.0) * direction, SHOULDER.y + sprite.frame % 2)
	# En reposo cuelgan delante; al tomar impulso se van hacia atrás.
	var hand := from + Vector2(8.0 * direction, 7)
	var angle := 0.0
	if wind_t >= 0.0:
		hand = from + Vector2(-11.0 * direction + randf_range(-0.6, 0.6), 1)
	elif s > 0.0:
		hand = from + _aim() * maxf(length * s, 9.0)
		angle = tilt * direction
	var span := from.distance_to(hand)
	var shown := clampi(int(span / 4.0), 2, LINKS)
	for i in LINKS:
		var link: Sprite2D = arm.get_child(i)
		link.visible = i < shown
		link.position = from.lerp(hand, float(i) / shown)
		link.rotation = (hand - from).angle()
	var glove: Sprite2D = arm.get_child(LINKS)
	glove.position = hand
	glove.flip_h = direction < 0
	glove.rotation = angle


func take_damage(amount: int, from_pos: Vector2) -> void:
	wind_t = -1.0
	punch_t = -1.0
	cd = maxf(cd, 0.7)
	super.take_damage(amount, from_pos)
	if not dead:
		play_anim("hurt")


func die() -> void:
	if dead:
		return
	_sfx(SND_BOOM, -8.0)
	for arm in arms:
		Fx.debris(get_parent(), position + arm.get_child(LINKS).position, Color(0.6, 0.64, 0.75))
	for k in 3:
		Fx.puff(get_parent(), position + Vector2(k * 7 - 7, -10 - k % 2 * 10), Color(1.0, 0.55, 0.25))
	super.die()


func _sfx(s: AudioStream, db: float, pitch := 1.0) -> void:
	var a := AudioStreamPlayer2D.new()
	a.stream = s
	a.volume_db = db
	a.pitch_scale = pitch
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)
