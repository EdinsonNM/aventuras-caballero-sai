extends Area2D
## Bala de cañón que rueda por el suelo. Daña a Sai; se rompe contra muros,
## con la onda de luz o al llegar a su alcance.

var dir := -1
var speed := 95.0
var reach := 360.0
var travelled := 0.0
var spin := 0.0


func _ready() -> void:
	add_to_group("balas")
	collision_layer = 4  # la onda de luz la encuentra
	collision_mask = 2
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 5.0
	cs.shape = c
	add_child(cs)
	z_index = 3
	body_entered.connect(func(b):
		if b.is_in_group("jugador") and b.has_method("take_hit"):
			# Diferido: el golpe apaga la espada y eso no se puede en plena señal.
			b.take_hit.call_deferred(1, global_position))


func _physics_process(delta: float) -> void:
	var step := dir * speed * delta
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(signf(step) * 7.0, 0))
	q.collision_mask = 1
	if space.intersect_ray(q):
		_pop()
		return
	# Sigue el suelo (baja escalones).
	var down := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 40))
	down.collision_mask = 1
	var hit := space.intersect_ray(down)
	if hit:
		global_position.y = move_toward(global_position.y, hit.position.y - 5.0, 300.0 * delta)
	else:
		global_position.y += 200.0 * delta
	global_position.x += step
	travelled += absf(step)
	spin += step * 0.3
	if travelled > reach:
		_pop()
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 5.0, Color("1e1e26"))
	draw_circle(Vector2(-1.5, -1.5), 1.8, Color("6a6a7a"))
	draw_line(Vector2(cos(spin), sin(spin)) * -4.0, Vector2(cos(spin), sin(spin)) * 4.0, Color("33333f"), 1.0)


## La onda de luz y la espada la rompen.
func take_damage(_a: int, _f: Vector2) -> void:
	_pop()


func _pop() -> void:
	if is_queued_for_deletion():
		return
	Fx.debris(get_parent(), global_position, Color("3a3a44"))
	queue_free()
