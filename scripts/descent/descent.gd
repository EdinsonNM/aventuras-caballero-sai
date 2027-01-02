extends Node2D
## Bajada en globo a la fábrica. El globo baja solo en diagonal, hacia la
## derecha, y la cámara va con él; Sai lo lleva a los lados (izquierda/derecha),
## lo frena (mantener saltar), da un empujón con el dash y ataca a los dos
## lados. Lo que toca el
## globo quita un corazón. Justo encima del primer techo un misil lo revienta y
## Sai cae a la fábrica. Si reaparece ya en los techos, no hay globo.
##
## El borde izquierdo de la pantalla depende de la altura: left(y). Los enemigos
## (grupo "aire") usan left(), `seat_y` y drift() para moverse con la pantalla.

const CU := preload("res://scripts/castle/castle_util.gd")
const BALLOON := preload("res://scripts/descent/balloon.gd")
const HINT := preload("res://scripts/ride/ride_hint.gd")
const MISSILE := preload("res://assets/sprites/boss/giant_robot/missile.png")
const CLOUD := preload("res://assets/sprites/factory/cloud.png")
const FALL_SPEED := 52.0
## Frenando casi se para.
const BRAKE_SPEED := 4.0
const FALL_ACCEL := 110.0
const SIDE_SPEED := 105.0
const SIDE_ACCEL := 300.0
const SIDE_DRAG := 130.0
const GUST_SPEED := 230.0
const GUST_DRAG := 420.0
const GUST_WAIT := 0.8
## La cámara enseña más de lo que hay debajo.
const LOOK_DOWN := 16.0
const ZOOM := Vector2(3, 3)
const ZOOM_ROOF := Vector2(4, 4)
## Invencible tras un golpe: da tiempo a pasar una grúa entera.
const SAFE_TIME := 1.8
const MARGIN := 34.0
## Aviso del misil y lo que tarda en llegar: el globo sigue bajando mientras.
const WARN_TIME := 0.7
const MISSILE_TIME := 0.85

@export var width := 384.0
## Lo que avanza a la derecha por cada píxel que baja.
@export var slope := 0.0
## Alturas de Sai: donde empieza, donde revienta el globo y donde se guarda la
## partida a medio camino.
@export var start_y := 0.0
@export var pop_y := 2890.0
@export var halfway_y := 1600.0
## Consejos: altura a la que salen y texto.
@export var hint_y: Array[float] = []
@export var hints: Array[String] = []

enum { FLY, AMBUSH, DONE }
var mode := FLY
var sai: CharacterBody2D
var cam: Camera2D
var balloon: Node2D
var seat_y := 0.0
var fall := FALL_SPEED
var vx := 0.0
## Sitio de Sai en la pantalla, desde su borde izquierdo.
var sx := 0.0
var gust_cd := 0.0
var saved := false
var _hints_shown := 0
var _clouds: Array[Vector3] = []


func _ready() -> void:
	add_to_group("bajada")
	process_physics_priority = -1  # antes que Sai, que va pegado al globo
	z_index = -1
	sai = get_node("../sai")
	cam = sai.get_node("Camera2D")
	seat_y = start_y
	sx = width / 2.0
	var saved_at = GameManager.checkpoint_position
	if saved_at != null:
		if saved_at.y > halfway_y + 300.0:
			mode = DONE
			cam.limit_left = int(left(pop_y))
			set_physics_process(false)
			get_tree().call_group("aire", "queue_free")
			return
		seat_y = saved_at.y
		saved = true
		_hints_shown = hints.size()
	for i in 9:
		_clouds.append(Vector3(randf() * (width + 80.0), randf(), [0.5, 0.75, 1.0].pick_random()))
	balloon = BALLOON.new()
	balloon.name = "Globo"
	balloon.steerable = true
	balloon.position = Vector2(left() + sx, seat_y)
	add_sibling.call_deferred(balloon)
	_start.call_deferred()


func _start() -> void:
	sai.global_position = balloon.position
	sai.board(balloon)
	cam.top_level = true
	cam.zoom = ZOOM
	cam.position_smoothing_enabled = false
	_aim_camera()
	cam.reset_smoothing()


## Borde izquierdo de la pantalla cuando Sai está a esa altura.
func left(y := seat_y) -> float:
	return slope * y


## Lo que se mueve la pantalla por segundo.
func drift(speed := fall) -> Vector2:
	return Vector2(slope * speed, speed)


func _aim_camera() -> void:
	cam.global_position = Vector2(left() + width / 2.0, seat_y + LOOK_DOWN)


func _physics_process(delta: float) -> void:
	if mode == DONE or not balloon.is_inside_tree() or sai.state != sai.State.FLOAT:
		return
	var dir := Input.get_axis("move_left", "move_right")
	# Con el misil en camino ya no se puede frenar.
	var brake := mode == FLY and Input.is_action_pressed("jump")
	if brake and not balloon.braking:
		CU.sfx(balloon, "res://assets/sounds/viento.wav", -12.0, 1.5)
	balloon.braking = brake
	fall = move_toward(fall, BRAKE_SPEED if brake else FALL_SPEED, FALL_ACCEL * delta)
	gust_cd -= delta
	if Input.is_action_just_pressed("dash") and gust_cd <= 0.0:
		gust_cd = GUST_WAIT
		vx = GUST_SPEED * sai.facing
		sai._play("dash", 1.3)
		Fx.dust(get_parent(), balloon.position + Vector2(-sai.facing * 12, 4), 8)
	if absf(vx) > SIDE_SPEED:
		vx = move_toward(vx, signf(vx) * SIDE_SPEED, GUST_DRAG * delta)
	elif dir != 0.0:
		vx = move_toward(vx, dir * SIDE_SPEED, SIDE_ACCEL * delta)
	else:
		vx = move_toward(vx, 0.0, SIDE_DRAG * delta)
	seat_y += fall * delta
	sx += vx * delta
	if sx < MARGIN or sx > width - MARGIN:
		vx = 0.0
		sx = clampf(sx, MARGIN, width - MARGIN)
	balloon.position = Vector2(left() + sx, seat_y)
	# El globo va por delante y Sai se queda un poco atrás.
	balloon.tilt = (vx + slope * fall) / SIDE_SPEED * 0.14
	_aim_camera()
	if mode == FLY:
		_check_hits()
		_milestones()


func _check_hits() -> void:
	var foe: Node2D = balloon.touching()
	if foe == null or sai.invuln > 0.0:
		return
	sai.take_hit(1, foe.global_position)
	if foe.has_method("crash"):
		foe.crash()
	if sai.state != sai.State.FLOAT:
		return
	sai.invuln = SAFE_TIME
	# Las grúas lo echan hacia su hueco; lo demás, hacia el otro lado.
	var away: float = foe.get("side") if foe.is_in_group("gruas") else signf(balloon.position.x - foe.global_position.x)
	vx = (away if away != 0.0 else 1.0) * 190.0


func _milestones() -> void:
	if _hints_shown < hints.size() and seat_y >= hint_y[_hints_shown]:
		var h := Node2D.new()
		h.set_script(HINT)
		h.text = hints[_hints_shown]
		add_child(h)
		h.say()
		_hints_shown += 1
	if not saved and seat_y >= halfway_y:
		saved = true
		GameManager.set_checkpoint(Vector2(left() + width / 2.0, seat_y))
		sai._notice("¡Punto de control!")
		CU.sfx(balloon, "res://assets/sounds/power_up.wav", -8.0)
	if seat_y >= pop_y - FALL_SPEED * (WARN_TIME + MISSILE_TIME):
		_ambush()


## La fábrica lo ve llegar: Sai avisa y un misil revienta el globo, que no deja
## de bajar.
func _ambush() -> void:
	mode = AMBUSH
	get_tree().call_group("aire", "leave")
	get_tree().call_group("orbes", "queue_free")
	CU.sfx(balloon, "res://assets/sounds/boss/robot_alarma.wav", -6.0)
	CU.speech(self, "¡Oh, no!", sai, Vector2(0, -30), 1.1)
	await get_tree().create_timer(WARN_TIME, false).timeout
	var m := Sprite2D.new()
	m.texture = MISSILE
	m.flip_v = true
	m.z_index = 12
	m.position = Vector2(34, 190)
	# Va con el globo: lo alcanza aunque se mueva.
	balloon.add_child(m)
	CU.sfx(m, "res://assets/sounds/boss/robot_misil.wav", -5.0)
	# Sube por un lado de la cuerda y se mete en la tela.
	var t := m.create_tween()
	t.tween_property(m, "position", Vector2(30, -20), MISSILE_TIME - 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(m, "position", balloon.BAG, 0.1)
	await t.finished
	m.queue_free()
	balloon.pop()
	# Sale despedido sin perder lo que avanzaba.
	sai.leave_balloon(Vector2(20.0 + drift().x, -190))
	sai.invuln = 1.5
	mode = DONE
	cam.top_level = false
	cam.limit_left = int(left())
	cam.position = Vector2.ZERO
	cam.position_smoothing_enabled = true
	var z := cam.create_tween().set_trans(Tween.TRANS_SINE)
	z.tween_property(cam, "zoom", ZOOM_ROOF, 1.4)


## Nubes que pasan hacia arriba y hacia atrás: se nota que el globo avanza.
func _process(_delta: float) -> void:
	if not _clouds.is_empty():
		queue_redraw()


func _draw() -> void:
	# Cerca de los techos ya no hay nubes; por el camino se vuelven humo.
	var a := clampf((pop_y - 250.0 - seat_y) / 300.0, 0.0, 1.0)
	if a <= 0.0:
		return
	var tone := Color(1, 0.95, 0.92).lerp(Color(0.5, 0.4, 0.48), clampf(seat_y / halfway_y, 0.0, 1.0))
	for c in _clouds:
		var size := CLOUD.get_size() * c.z
		var y := seat_y - 150.0 + fposmod(c.y * 320.0 - seat_y * (0.4 + c.z * 0.5), 320.0)
		var x := left() - 40.0 + fposmod(c.x - left() * (0.4 + c.z * 0.5), width + 80.0)
		draw_texture_rect(CLOUD, Rect2((Vector2(x, y) - size / 2.0).floor(), size), false, Color(tone, a * (0.35 + 0.45 * c.z)))
