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
