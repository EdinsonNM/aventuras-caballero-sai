extends Node2D
## Bajada en globo a la fábrica. El globo cae solo y la cámara baja con él; Sai
## lo lleva a los lados (izquierda/derecha), lo frena con el quemador (mantener
## saltar), da un empujón con el dash y ataca a los dos lados. Lo que toca el
## globo quita un corazón. Justo encima del primer techo un misil lo revienta y
## Sai cae a la fábrica. Si reaparece ya en los techos, no hay globo.
##
## Los enemigos (grupo "aire") usan `seat_y` y `fall` para moverse con la
## pantalla.

const CU := preload("res://scripts/castle/castle_util.gd")
const BALLOON := preload("res://scripts/descent/balloon.gd")
const HINT := preload("res://scripts/ride/ride_hint.gd")
const MISSILE := preload("res://assets/sprites/boss/giant_robot/missile.png")
const CLOUD := preload("res://assets/sprites/factory/cloud.png")
const FALL_SPEED := 52.0
## Con el quemador encendido sube un poco.
const BURN_SPEED := -12.0
const FALL_ACCEL := 110.0
const SIDE_SPEED := 105.0
const SIDE_ACCEL := 300.0
const SIDE_DRAG := 130.0
const GUST_SPEED := 230.0
const GUST_DRAG := 420.0
const GUST_WAIT := 0.8
## La cámara enseña más de lo que hay debajo.
const LOOK_DOWN := 24.0
const ZOOM := Vector2(3, 3)
const ZOOM_ROOF := Vector2(4, 4)
## Invencible tras un golpe: da tiempo a pasar una grúa entera.
const SAFE_TIME := 1.8
const MARGIN := 34.0

@export var width := 384.0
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
	var saved_at = GameManager.checkpoint_position
	if saved_at != null:
		if saved_at.y > halfway_y + 300.0:
			mode = DONE
			set_physics_process(false)
			get_tree().call_group("aire", "queue_free")
			return
		seat_y = saved_at.y
		saved = true
		_hints_shown = hints.size()
	for i in 9:
		_clouds.append(Vector3(randf() * width, randf(), [0.5, 0.75, 1.0].pick_random()))
	balloon = BALLOON.new()
	balloon.name = "Globo"
	balloon.steerable = true
	balloon.position = Vector2(width / 2.0, seat_y)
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


func _aim_camera() -> void:
	cam.global_position = Vector2(width / 2.0, seat_y + LOOK_DOWN)


func _physics_process(delta: float) -> void:
	if mode != FLY or not balloon.is_inside_tree() or sai.state != sai.State.FLOAT:
		return
	var dir := Input.get_axis("move_left", "move_right")
	var burn := Input.is_action_pressed("jump")
	if burn and not balloon.burning:
		CU.sfx(balloon, "res://assets/sounds/castle/llamarada.wav", -14.0, 0.8)
	balloon.burning = burn
	fall = move_toward(fall, BURN_SPEED if burn else FALL_SPEED, FALL_ACCEL * delta)
	gust_cd -= delta
	if Input.is_action_just_pressed("dash") and gust_cd <= 0.0:
		gust_cd = GUST_WAIT
		vx = GUST_SPEED * sai.facing
		sai._play("dash", 1.3)
		Fx.dust(get_parent(), balloon.position + Vector2(-sai.facing * 20, 8), 8)
	if absf(vx) > SIDE_SPEED:
		vx = move_toward(vx, signf(vx) * SIDE_SPEED, GUST_DRAG * delta)
	elif dir != 0.0:
		vx = move_toward(vx, dir * SIDE_SPEED, SIDE_ACCEL * delta)
	else:
		vx = move_toward(vx, 0.0, SIDE_DRAG * delta)
	seat_y += fall * delta
	var x := balloon.position.x + vx * delta
	if x < MARGIN or x > width - MARGIN:
		vx = 0.0
	balloon.position = Vector2(clampf(x, MARGIN, width - MARGIN), seat_y)
	balloon.tilt = vx / SIDE_SPEED * 0.1
	_aim_camera()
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
		GameManager.set_checkpoint(Vector2(width / 2.0, seat_y))
		sai._notice("¡Punto de control!")
		CU.sfx(balloon, "res://assets/sounds/power_up.wav", -8.0)
	if seat_y >= pop_y:
		_ambush()


## La fábrica lo ve llegar: un misil revienta el globo.
func _ambush() -> void:
	mode = AMBUSH
	fall = 0.0
	balloon.steerable = false
	balloon.burning = false
	balloon.tilt = 0.0
	sai._end_attack()
	get_tree().call_group("aire", "leave")
	get_tree().call_group("orbes", "queue_free")
	CU.sfx(balloon, "res://assets/sounds/boss/robot_alarma.wav", -6.0)
	CU.speech(self, "¡Oh, no!", sai, Vector2(0, -30), 1.0)
	await get_tree().create_timer(0.6, false).timeout
	var m := Sprite2D.new()
	m.texture = MISSILE
	m.flip_v = true
	m.z_index = 12
	m.position = balloon.position + Vector2(0, 190)
	get_parent().add_child(m)
	CU.sfx(m, "res://assets/sounds/boss/robot_misil.wav", -5.0)
	# Sube por un lado de la cesta y se mete en la tela.
	m.position.x += 34.0
	var t := m.create_tween()
	t.tween_property(m, "position", balloon.position + Vector2(30, -20), 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(m, "position", balloon.position + Vector2(6, -52), 0.1)
	await t.finished
	m.queue_free()
	balloon.pop()
	sai.leave_balloon(Vector2(20, -190))
	sai.invuln = 1.5
	mode = DONE
	cam.top_level = false
	cam.position = Vector2.ZERO
	cam.position_smoothing_enabled = true
	var z := cam.create_tween().set_trans(Tween.TRANS_SINE)
	z.tween_property(cam, "zoom", ZOOM_ROOF, 1.4)


## Nubes que pasan hacia arriba: se nota que el globo baja.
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
		draw_texture_rect(CLOUD, Rect2((Vector2(c.x, y) - size / 2.0).floor(), size), false, Color(tone, a * (0.35 + 0.45 * c.z)))
