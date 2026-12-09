extends Area2D
## Orbe de magia verde (magos esqueleto y Morgrath). Vuela recto, daña a Sai
## y se deshace contra los muros. Un espadazo lo deshace; la onda de luz lo
## DEVUELVE: entonces daña a enemigos y a Morgrath.

@export var speed := 90.0
@export var damage := 1
@export var life := 4.0
@export var color := Color(0.5, 1.0, 0.4)
@export var radius := 4.0

var vel := Vector2.ZERO
var reflected := false
var t := 0.0
var light: PointLight2D


func _ready() -> void:
	add_to_group("orbes")
	collision_layer = 0
	collision_mask = 1 | 2 | 4
	monitorable = true
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = radius
	cs.shape = c
	add_child(cs)
	light = PointLight2D.new()
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 32
	tex.height = 32
	light.texture = tex
	light.color = color
	light.energy = 0.9
	light.texture_scale = 1.2
	add_child(light)
	z_index = 6
	body_entered.connect(_on_body)
	area_entered.connect(_on_area)


func launch(direction: Vector2) -> void:
	vel = direction.normalized() * speed


func _physics_process(delta: float) -> void:
	t += delta
	position += vel * delta
	# La onda de luz no tiene capa de colisión: se busca por distancia.
	if not reflected:
		for w in get_tree().get_nodes_in_group("luz_temporal"):
			if w.get("dir") != null and absf(w.global_position.x - global_position.x) < 12.0 + radius \
					and absf(w.global_position.y - global_position.y) < 14.0 + radius:
				reflect(Vector2(w.dir, 0))
				break
	life -= delta
	if life <= 0.0:
		_pop()
	queue_redraw()


func _draw() -> void:
	var pulse := 1.0 + 0.2 * sin(t * 18.0)
	var col := Color(0.7, 0.95, 1.0) if reflected else color
	draw_circle(Vector2.ZERO, radius * 1.6 * pulse, Color(col, 0.3))
	draw_circle(Vector2.ZERO, radius * pulse, col)
	draw_circle(Vector2(-1, -1), radius * 0.45, Color(1, 1, 1, 0.9))


func _on_body(body: Node) -> void:
	if body is TileMapLayer or body is StaticBody2D:
		_pop()
		return
	if not reflected and body.is_in_group("jugador") and body.has_method("take_hit"):
		body.take_hit(damage, global_position)
		_pop()
	elif reflected and not body.is_in_group("jugador") and body.has_method("take_damage"):
		if body.has_method("take_orb"):
			body.take_orb(damage + 1)
		else:
			body.take_damage(damage + 1, global_position)
		_pop()


func _on_area(area: Area2D) -> void:
	if reflected:
		return
	if area.is_in_group("luz_temporal") and area.get("dir") != null:
		reflect(Vector2(area.dir, 0))
	elif area.name == "AttackArea" and area.get_parent().is_in_group("jugador"):
		var sai := area.get_parent()
		if sai.has_method("is_attacking_now") and sai.is_attacking_now():
			_pop()


## La onda de luz lo devuelve contra quien lo lanzó.
func reflect(dir: Vector2) -> void:
	reflected = true
	vel = Vector2(dir.x * speed * 1.8, -vel.y * 0.3)
	life = 3.0
	collision_mask = 1 | 4
	light.color = Color(0.7, 0.95, 1.0)
	Fx.hit_spark(get_parent(), global_position)


func _pop() -> void:
	if is_queued_for_deletion():
		return
	Fx.puff(get_parent(), global_position, Color(0.7, 0.95, 1.0) if reflected else color)
	queue_free()
