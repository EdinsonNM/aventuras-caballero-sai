extends Area2D
## Onda de luz del ataque cargado (habilidad del segundo fragmento): avanza
## en línea recta, atraviesa enemigos y rompe cajas.

@export var speed := 260.0
@export var damage := 3
@export var life := 0.8

var dir := 1
var hit := []


func _ready() -> void:
	add_to_group("luz_temporal")
	collision_layer = 0
	collision_mask = 4
	monitoring = true
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(14, 22)
	cs.shape = r
	add_child(cs)
	# Media luna brillante.
	for k in [[Color(0.6, 0.9, 1.0, 0.45), 1.35], [Color(0.85, 0.97, 1.0, 0.95), 1.0]]:
		var p := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in 9:
			var a := lerpf(-1.2, 1.2, i / 8.0)
			pts.append(Vector2(cos(a) * 9.0, sin(a) * 12.0) * k[1])
		for i in range(8, -1, -1):
			var a := lerpf(-1.2, 1.2, i / 8.0)
			pts.append(Vector2(cos(a) * 4.0, sin(a) * 9.0) * k[1])
		p.polygon = pts
		p.color = k[0]
		p.scale.x = dir
		add_child(p)
	var light := PointLight2D.new()
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	light.texture = tex
	light.color = Color(0.6, 0.9, 1.0)
	light.energy = 1.2
	light.texture_scale = 2.5
	add_child(light)
	z_index = 5


func _physics_process(delta: float) -> void:
	position.x += dir * speed * delta
	life -= delta
	if life < 0.2:
		modulate.a = maxf(0.0, life / 0.2)
	if life <= 0.0:
		_leave_glow()
		queue_free()
		return
	if int(life * 30.0) % 2 == 0:
		Fx.dust(get_parent(), global_position + Vector2(-dir * 6, randf_range(-6, 6)), 1)
	for body in get_overlapping_bodies():
		if body in hit or not body.has_method("take_damage"):
			continue
		if body.get("dead"):
			continue
		hit.append(body)
		# Algunos objetos solo reaccionan a la luz (gólems, interruptores).
		if body.has_method("take_light"):
			body.take_light(damage, global_position - Vector2(dir * 10, 0))
		else:
			body.take_damage(damage, global_position - Vector2(dir * 10, 0))
		Fx.hitstop(0.04)
		Fx.shake(2.0, 0.1)


## Deja un resplandor que se apaga poco a poco: en las zonas oscuras de la
## cueva la onda ilumina el camino unos segundos.
func _leave_glow() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var l := PointLight2D.new()
	for c in get_children():
		if c is PointLight2D:
			l.texture = c.texture
	l.color = Color(0.6, 0.9, 1.0)
	l.texture_scale = 4.0
	l.energy = 1.1
	l.position = position
	l.add_to_group("luz_temporal")
	parent.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "energy", 0.0, 2.5).set_ease(Tween.EASE_IN)
	t.tween_callback(l.queue_free)
