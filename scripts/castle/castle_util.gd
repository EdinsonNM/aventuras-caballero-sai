extends RefCounted
## Ayudas de los objetos del castillo: sonido de un solo uso y luz.

const U := preload("res://scripts/props/cave_util.gd")


static func sfx(node: Node, path: String, db := -6.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer2D.new()
	p.stream = load(path)
	p.volume_db = db
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.max_distance = 700.0
	node.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


static func light(color: Color, scale_: float, energy: float) -> PointLight2D:
	return U.light(color, scale_, energy)


static func player(node: Node) -> Node2D:
	return node.get_tree().get_first_node_in_group("jugador") as Node2D


## Globo de diálogo sobre un personaje; lo sigue y se va solo.
static func speech(node: Node, text: String, who: Node2D, offset: Vector2, time := 2.0) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.98, 0.9)
	sb.border_color = Color(0.2, 0.15, 0.1)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(10)
	box.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", preload("res://assets/fonts/PixelOperator8-Bold.ttf"))
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color(0.15, 0.1, 0.05))
	box.add_child(l)
	layer.add_child(box)
	node.add_child(layer)
	var t := layer.create_tween()
	t.tween_method(func(_k: float):
		if is_instance_valid(who):
			var p := who.get_global_transform_with_canvas() * offset
			box.position = p - Vector2(box.size.x * 0.5, box.size.y), 0.0, 1.0, time)
	t.tween_callback(layer.queue_free)
