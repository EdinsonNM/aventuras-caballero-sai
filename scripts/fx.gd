extends Node
## Efectos visuales compartidos (autoload "Fx"): temblor de cámara, pausa de
## impacto, destellos, polvo y chispas.

var _shake_strength := 0.0
var _shake_time := 0.0
var _hitstop_active := false


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	if _shake_time > 0.0:
		_shake_time -= delta
		cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_strength
		_shake_strength = lerpf(_shake_strength, 0.0, 10.0 * delta)
	elif cam.offset != Vector2.ZERO:
		cam.offset = Vector2.ZERO


func shake(strength := 2.0, duration := 0.15) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_time = maxf(_shake_time, duration)


## Congela el juego un instante para que los golpes se sientan.
func hitstop(duration := 0.05) -> void:
	if _hitstop_active:
		return
	_hitstop_active = true
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hitstop_active = false


## Funde la pantalla de una opacidad de negro a otra; `parent` es la escena que
## lleva el velo (se va con ella).
func fade_black(parent: Node, from: float, to: float, time: float) -> Tween:
	var layer := CanvasLayer.new()
	layer.name = "Fundido"
	layer.layer = 50
	var rect := ColorRect.new()
	rect.color = Color(0, 0, 0, from)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	parent.add_child(layer)
	var t := layer.create_tween()
	t.tween_property(rect, "color:a", to, time)
	if to <= 0.0:
		t.tween_callback(layer.queue_free)
	return t


## Destello blanco sobre un sprite.
func flash(node: CanvasItem, color := Color(4, 4, 4), time := 0.1) -> void:
	if not is_instance_valid(node):
		return
	node.self_modulate = color
	var t := node.create_tween()
	t.tween_property(node, "self_modulate", Color.WHITE, time)


func _particles(parent: Node, pos: Vector2, color: Color, amount: int, speed: float, spread := 180.0, gravity := Vector2(0, 200), size := 1.5, life := 0.4) -> CPUParticles2D:
	if parent == null:
		return null
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = life
	p.explosiveness = 1.0
	p.direction = Vector2.UP
	p.spread = spread
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = gravity
	p.scale_amount_min = size
	p.scale_amount_max = size * 1.6
	p.color = color
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	p.z_index = 6
	p.global_position = pos
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


## Polvo de los pies (correr, saltar, aterrizar).
func dust(parent: Node, pos: Vector2, amount := 6) -> void:
	_particles(parent, pos, Color(0.92, 0.88, 0.78, 0.9), amount, 30.0, 70.0, Vector2(0, -20), 1.2, 0.35)


## Nube al morir un enemigo.
func puff(parent: Node, pos: Vector2, color := Color.WHITE) -> void:
	_particles(parent, pos, color, 14, 60.0, 180.0, Vector2(0, -30), 2.0, 0.45)


## Chispas de impacto.
func hit_spark(parent: Node, pos: Vector2) -> void:
	_particles(parent, pos, Color(1, 0.95, 0.6), 8, 90.0, 180.0, Vector2.ZERO, 1.0, 0.18)


## Trozos que saltan al romper una caja o un bloque.
func debris(parent: Node, pos: Vector2, color: Color) -> void:
	_particles(parent, pos, color, 12, 140.0, 70.0, Vector2(0, 420), 2.5, 0.6)
	_particles(parent, pos, Color(0.9, 0.85, 0.75, 0.8), 8, 40.0, 180.0, Vector2(0, -10), 2.0, 0.4)


## Explosión: destello, fuego, humo y temblor de cámara.
func explosion(parent: Node, pos: Vector2, radius := 40.0, strong := true) -> void:
	if parent == null:
		return
	var ring := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 16:
		pts.append(Vector2.from_angle(TAU * i / 16.0) * radius)
	ring.polygon = pts
	ring.color = Color(1, 0.95, 0.6, 0.85)
	ring.global_position = pos
	ring.scale = Vector2(0.2, 0.2)
	ring.z_index = 7
	parent.add_child(ring)
	var t := ring.create_tween()
	t.tween_property(ring, "scale", Vector2.ONE, 0.12)
	t.parallel().tween_property(ring, "color", Color(1, 0.5, 0.1, 0.0), 0.3)
	t.tween_callback(ring.queue_free)
	_particles(parent, pos, Color(1, 0.6, 0.15), 28, radius * 5.0, 180.0, Vector2(0, 60), 3.0, 0.45)
	_particles(parent, pos, Color(1, 0.95, 0.5), 14, radius * 3.0, 180.0, Vector2.ZERO, 2.0, 0.25)
	_particles(parent, pos + Vector2(0, -6), Color(0.35, 0.32, 0.3, 0.8), 16, 50.0, 180.0, Vector2(0, -40), 4.0, 0.9)
	if strong:
		shake(6.0, 0.35)
		hitstop(0.06)
	else:
		shake(2.5, 0.2)
