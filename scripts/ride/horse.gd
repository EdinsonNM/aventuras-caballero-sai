extends Area2D
## Lucero, el caballo de Sai (tramo "Camino al Castillo"). Espera quieto y,
## cuando Sai lo toca, este se monta y el caballo galopa solo hacia la
## derecha. Al llegar a goal_x frena, Sai se baja y empieza el nivel 4.
## Si Sai reaparece en un checkpoint, Lucero lo espera ahí al lado.

const CU := preload("res://scripts/castle/castle_util.gd")
const FRAME := Vector2i(56, 44)
const FEET := 42.0  # fila del dibujo donde pisa
const FRAMES := 12
## Asiento de Sai en cada cuadro, desde los pies del caballo (los imprime
## tools/art/draw_horse.py).
const SEATS := [Vector2(-4, -23.5), Vector2(-4, -23.2), Vector2(-4.4, -24.3), Vector2(-4.4, -25),
	Vector2(-4.2, -24.8), Vector2(-3.9, -23.8), Vector2(-3.6, -22.7), Vector2(-3.6, -22),
	Vector2(-3.8, -22.2), Vector2(-4.1, -23.2), Vector2(-5.2, -25.1), Vector2(-3.4, -25.6)]
const GALLOP := 2  # primer cuadro del galope
const JUMP_UP := 10
const JUMP_DOWN := 11
## De los pies de Sai a pie a los pies del caballo (origen de Sai -> suelo).
const SAI_FEET := 7.0
const ZOOM_RIDE := Vector2(3, 3)
## La cámara enseña más camino por delante.
const LOOK_AHEAD := Vector2(95, -30)

## Velocidad del galope y hasta dónde sube al final del camino.
@export var speed := 150.0
@export var top_speed := 180.0
@export var goal_x := 7000.0

enum { WAIT, RIDING, ARRIVING, DONE, LOOSE }
var mode := WAIT
var rider: CharacterBody2D
var start_x := 0.0
var frame_pos := 0.0
var loose_speed := 0.0
var body: Sprite2D
var front: Sprite2D
var hoofs: AudioStreamPlayer
var _shapes: Array = []


func _ready() -> void:
	add_to_group("caballos")
	collision_layer = 0
	collision_mask = 2
	z_index = 4
	start_x = global_position.x
	if GameManager.checkpoint_position != null:
		global_position = GameManager.checkpoint_position + Vector2(44, 0)
	body = _sprite("res://assets/sprites/ride/horse.png", 0)
	front = _sprite("res://assets/sprites/ride/horse_front.png", 2)
	front.vframes = 2  # arriba solo la manta; abajo, con la pierna de Sai
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(24, 30)
	cs.shape = r
	cs.position = Vector2(0, -15)
	add_child(cs)
	hoofs = AudioStreamPlayer.new()
	hoofs.stream = load("res://assets/sounds/ride/galope.wav")
	hoofs.volume_db = -9.0
	add_child(hoofs)
	hoofs.finished.connect(func():
		if mode in [RIDING, ARRIVING]:
			hoofs.play())
	body_entered.connect(_on_body_entered)


func _sprite(path: String, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.hframes = FRAMES
	s.centered = false
	s.offset = Vector2(-FRAME.x / 2.0, -FEET)
	s.z_index = z
	add_child(s)
	return s


func _on_body_entered(b: Node) -> void:
	if mode != WAIT or not b.is_in_group("jugador") or b.state == b.State.DEAD:
		return
	_mount.call_deferred(b)


func _mount(b: CharacterBody2D) -> void:
	if mode != WAIT:
		return
	mode = RIDING
	rider = b
	# El caballo pasa a ser hijo de Sai: así se mueven juntos sin temblar.
	var x := global_position.x
	b.global_position.x = x
	b.velocity.x = 0.0
	reparent(b)
	position = Vector2(0, SAI_FEET)
	z_index = -1  # el cuerpo detrás de Sai; la manta y la pierna, delante
	front.z_index = 2
	# El cuerpo del caballo ocupa sitio: forma ancha abajo y Sai arriba.
	var foot: CollisionShape2D = b.get_node("CollisionShape2D")
	foot.set_deferred("disabled", true)
	_shapes = [_shape(Vector2(26, 22), -11.0), _shape(Vector2(12, 18), -30.0)]
	b.mount(self)
	neigh()
	hoofs.play()
	Fx.dust(b.get_parent(), global_position, 8)
	_camera(ZOOM_RIDE, LOOK_AHEAD, 0.9)


func _shape(size: Vector2, y: float) -> CollisionShape2D:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = Vector2(0, SAI_FEET + y)
	rider.add_child(cs)
	return cs


func _camera(zoom: Vector2, shift: Vector2, time: float) -> void:
	var cam: Camera2D = rider.get_node_or_null("Camera2D")
	if cam == null:
		return
	var t := cam.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(cam, "zoom", zoom, time)
	t.tween_property(cam, "position", shift, time)


## Velocidad a la que quiere ir ahora (la pide Sai en cada paso de física).
func target_speed() -> float:
	if mode != RIDING:
		return 0.0
	var k := clampf((rider.global_position.x - start_x) / maxf(goal_x - start_x, 1.0), 0.0, 1.0)
	return lerpf(speed, top_speed, k)


func can_jump() -> bool:
	return mode == RIDING


## Dónde va sentado Sai, respecto a su sitio normal de pie.
func seat() -> Vector2:
	# Sus pies quedan un poco por debajo del asiento, tapados por la manta.
	return SEATS[body.frame] + Vector2(0, 5.5)


func stumble() -> void:
	neigh(1.15)
	Fx.dust(rider.get_parent(), global_position, 10)


func neigh(pitch := 1.0) -> void:
	CU.sfx(self, "res://assets/sounds/ride/relincho.wav", -6.0, pitch)


## Sai ha caído: el caballo sigue solo y se pierde de vista.
func run_away() -> void:
	loose_speed = maxf(rider.velocity.x, 120.0)
	mode = LOOSE
	hoofs.stop()
	reparent.call_deferred(rider.get_parent())
	z_index = 4


func _physics_process(delta: float) -> void:
	match mode:
		WAIT, DONE:
			frame_pos += delta
			_show(1 if fmod(frame_pos, 3.2) > 2.4 else 0)
		LOOSE:
			position.x += loose_speed * delta
			_gallop(loose_speed, delta)
		_:
			_ride(delta)


func _ride(delta: float) -> void:
	if not rider.is_riding():
		hoofs.stream_paused = true
		return
	var v := rider.velocity
	if not rider.is_on_floor():
		_show(JUMP_UP if v.y < 40.0 else JUMP_DOWN)
	elif v.x > 12.0:
		_gallop(v.x, delta)
	else:
		_show(0)
	hoofs.stream_paused = not rider.is_on_floor() or v.x < 30.0
	hoofs.pitch_scale = clampf(v.x / 165.0, 0.6, 1.2)
	if mode == RIDING and rider.global_position.x >= goal_x:
		mode = ARRIVING
	elif mode == ARRIVING and absf(v.x) < 2.0 and rider.is_on_floor():
		_arrive()


func _gallop(v: float, delta: float) -> void:
	frame_pos = fmod(frame_pos + v * delta / 11.0, 8.0)
	_show(GALLOP + int(frame_pos))


func _show(f: int) -> void:
	body.frame = f
	front.frame = f + (FRAMES if mode in [RIDING, ARRIVING] else 0)


## En las puertas del castillo: Sai se baja, se despide y sigue la aventura.
func _arrive() -> void:
	mode = DONE
	hoofs.stop()
	neigh(0.95)
	var sai := rider
	for s in _shapes:
		s.queue_free()
	sai.get_node("CollisionShape2D").set_deferred("disabled", false)
	reparent.call_deferred(sai.get_parent())
	z_index = 4
	sai.dismount()
	_camera(Vector2(4, 4), Vector2.ZERO, 0.8)
	await get_tree().create_timer(0.7, false).timeout
	CU.speech(self, "¡Gracias, Lucero!", sai, Vector2(0, -26))
	await get_tree().create_timer(2.2, false).timeout
	if sai.state != sai.State.DEAD:
		GameManager.complete_level()
