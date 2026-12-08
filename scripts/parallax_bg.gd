extends CanvasLayer
## Fondo pixel art con parallax para la Pradera de Lumen: cielo degradado,
## sol, nubes, montañas lejanas, colinas y una línea de árboles. Se dibuja en
## espacio de pantalla (píxeles del juego x PIXEL) y sigue a la cámara.

const PIXEL := 4.0  # el juego usa zoom 4
const W := 384  # ancho de un tramo repetible, en píxeles del juego

## "pradera" (colinas y árboles redondos) o "bosque" (árboles muertos).
@export var style := "pradera"
@export var sky_top := Color("4a8fd4")
@export var sky_bottom := Color("bfe6f5")
## Altura del mundo donde se apoyan las colinas cuando la cámara está ahí.
@export var horizon_world_y := -150.0

var layers: Array = []  # [{node, fx, fy, base_y}]
var clouds: Node2D
var cloud_x := 0.0
var sky_gradient: Gradient
var sun: Node2D


func _ready() -> void:
	layer = -10
	var sky := TextureRect.new()
	var grad := Gradient.new()
	sky_gradient = grad
	grad.set_color(0, sky_top)
	grad.set_color(1, sky_bottom)
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	sky.texture = gt
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)

	_add_sun()
	clouds = _make_clouds()
	_add_layer(clouds, 0.04, 0.02, 18.0)
	if style == "bosque":
		_add_layer(_make_ridge(Color("4a3f5e"), Color("6b5a7e"), 30.0, 12.0, [2, 3, 7], 41, false), 0.08, 0.04, 78.0)
		_add_layer(_make_dead_trees(Color("3a3550"), 5, 26, 44, 9, 16), 0.18, 0.09, 96.0)
		_add_layer(_make_dead_trees(Color("2a2a38"), 9, 34, 60, 14, 26), 0.32, 0.15, 112.0)
		_add_layer(_make_dead_trees(Color("17161f"), 13, 50, 80, 22, 40), 0.5, 0.24, 132.0)
		return
	_add_layer(_make_ridge(Color("9fbfe0"), Color("e8f2fb"), 34.0, 16.0, [2, 5, 9], 11, true), 0.1, 0.05, 70.0)
	_add_layer(_make_ridge(Color("79b37a"), Color("8fc78a"), 22.0, 8.0, [3, 4, 7], 23, false), 0.25, 0.12, 92.0)
	_add_layer(_make_trees(Color("3f7f4e"), Color("2f6a40")), 0.45, 0.22, 112.0)


## Cambia los colores del fondo (lo usa el controlador de ambiente).
## bg tiñe montañas, colinas y árboles; clouds tiñe las nubes; sun_y es la
## altura del sol en píxeles del juego.
func set_palette(top: Color, bottom: Color, bg: Color, cloud_tint: Color, sun_color: Color, sun_y: float) -> void:
	sky_gradient.set_color(0, top)
	sky_gradient.set_color(1, bottom)
	for l in layers:
		(l.node as Node2D).modulate = cloud_tint if l.node == clouds else bg
	sun.modulate = sun_color
	sun.position.y = sun_y * PIXEL


func _add_layer(node: Node2D, fx: float, fy: float, base_y: float) -> void:
	node.scale = Vector2(PIXEL, PIXEL)
	add_child(node)
	layers.append({"node": node, "fx": fx, "fy": fy, "base_y": base_y})


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	var cpos := Vector2.ZERO
	if cam:
		cpos = cam.get_screen_center_position()
	var view := get_viewport().get_visible_rect().size / PIXEL
	cloud_x += delta * 3.0
	for l in layers:
		var n: Node2D = l.node
		var sx: float = cpos.x * l.fx + (cloud_x if n == clouds else 0.0)
		var x := -fposmod(sx, W) - W
		var y: float = l.base_y * (view.y / 162.0) - (cpos.y - horizon_world_y) * l.fy
		n.position = Vector2(x, y) * PIXEL


func _add_sun() -> void:
	sun = Node2D.new()
	sun.scale = Vector2(PIXEL, PIXEL)
	sun.position = Vector2(220, 18) * PIXEL
	var glow := _circle(14, Color(1, 0.97, 0.8, 0.35))
	var core := _circle(9, Color("fff3b0"))
	sun.add_child(glow)
	sun.add_child(core)
	add_child(sun)


func _circle(r: int, color: Color) -> Polygon2D:
	# Círculo "pixelado": filas de altura 1 con ancho redondeado.
	var p := Polygon2D.new()
	var pts := PackedVector2Array()
	for y in range(-r, r + 1):
		var hw := floorf(sqrt(r * r - y * y))
		pts.append(Vector2(hw, y))
		pts.append(Vector2(hw, y + 1))
	for y in range(r, -r - 1, -1):
		var hw := floorf(sqrt(r * r - y * y))
		pts.append(Vector2(-hw, y + 1))
		pts.append(Vector2(-hw, y))
	p.polygon = pts
	p.color = color
	return p


## Cordillera repetible cada W píxeles, con escalones de 1 px (look pixel art).
func _make_ridge(color: Color, top_color: Color, height: float, rough: float, freqs: Array, seed_val: int, snow: bool) -> Node2D:
	var root := Node2D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var phases := []
	for f in freqs:
		phases.append(rng.randf() * TAU)
	var heights := PackedFloat32Array()
	for x in W:
		var h := 0.0
		for i in freqs.size():
			h += sin(TAU * freqs[i] * x / W + phases[i]) / float(i + 1)
		heights.append(roundf(-height * 0.5 - h * rough))
	for copy in 3:
		var body := Polygon2D.new()
		var pts := PackedVector2Array()
		for x in W:
			pts.append(Vector2(copy * W + x, heights[x]))
			pts.append(Vector2(copy * W + x + 1, heights[x]))
		pts.append(Vector2(copy * W + W, 400))
		pts.append(Vector2(copy * W, 400))
		body.polygon = pts
		body.color = color
		root.add_child(body)
		# Borde claro de 2 px (nieve o luz del sol en la cima).
		var rim := Polygon2D.new()
		var rp := PackedVector2Array()
		var limit := -height * 0.5 - rough * 0.6
		for x in W:
			var top := heights[x]
			rp.append(Vector2(copy * W + x, top))
			rp.append(Vector2(copy * W + x + 1, top))
		for x in range(W - 1, -1, -1):
			var top := heights[x]
			var t := 3.0 if (snow and top < limit) else 1.0
			rp.append(Vector2(copy * W + x + 1, top + t))
			rp.append(Vector2(copy * W + x, top + t))
		rim.polygon = rp
		rim.color = top_color
		root.add_child(rim)
	return root


## Línea de árboles redondeados sobre una colina baja.
func _make_trees(color: Color, dark: Color) -> Node2D:
	var root := Node2D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var trees := []
	var x := 0.0
	while x < W:
		trees.append([x, rng.randi_range(5, 9)])
		x += rng.randi_range(7, 14)
	for copy in 3:
		var ground := Polygon2D.new()
		ground.polygon = PackedVector2Array([Vector2(copy * W, 0), Vector2(copy * W + W, 0), Vector2(copy * W + W, 400), Vector2(copy * W, 400)])
		ground.color = dark
		root.add_child(ground)
		for t in trees:
			var c := _circle(t[1], color)
			c.position = Vector2(copy * W + t[0], -t[1] * 0.4)
			root.add_child(c)
			var trunk := Polygon2D.new()
			trunk.polygon = PackedVector2Array([Vector2(-1, 0), Vector2(1, 0), Vector2(1, 4), Vector2(-1, 4)])
			trunk.color = Color("5a3d2b")
			trunk.position = Vector2(copy * W + t[0], -1)
			root.add_child(trunk)
	return root


## Árboles muertos: troncos torcidos con ramas secas, sobre suelo oscuro.
func _make_dead_trees(color: Color, seed_val: int, min_h: int, max_h: int, min_gap: int, max_gap: int) -> Node2D:
	var root := Node2D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var trees := []
	var x := float(rng.randi_range(0, min_gap))
	while x < W - 4:
		trees.append({"x": x, "h": rng.randi_range(min_h, max_h), "w": rng.randi_range(2, 4),
			"lean": rng.randf_range(-0.25, 0.25), "seed": rng.randi()})
		x += rng.randi_range(min_gap, max_gap)
	for copy in 3:
		var ground := Polygon2D.new()
		ground.polygon = PackedVector2Array([Vector2(copy * W, 0), Vector2(copy * W + W, 0), Vector2(copy * W + W, 400), Vector2(copy * W, 400)])
		ground.color = color
		root.add_child(ground)
		for t in trees:
			var tree := Node2D.new()
			tree.position = Vector2(copy * W + t.x, 1)
			_dead_tree(tree, t, color)
			root.add_child(tree)
	return root


func _dead_tree(tree: Node2D, t: Dictionary, color: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = t.seed
	var h: int = t.h
	var w: int = t.w
	var lean: float = t.lean
	# Tronco: se afina hacia arriba y se inclina un poco.
	var pts := PackedVector2Array()
	pts.append(Vector2(-w - 1, 0))
	pts.append(Vector2(-w, -h * 0.3))
	pts.append(Vector2(-1 + lean * h, -h))
	pts.append(Vector2(1 + lean * h, -h))
	pts.append(Vector2(w, -h * 0.3))
	pts.append(Vector2(w + 1, 0))
	var trunk := Polygon2D.new()
	trunk.polygon = pts
	trunk.color = color
	tree.add_child(trunk)
	# Ramas secas en zigzag.
	var n := rng.randi_range(2, 4)
	for i in n:
		var y0 := -h * rng.randf_range(0.45, 0.9)
		var x0 := lean * -y0
		var side := -1.0 if i % 2 == 0 else 1.0
		var len := rng.randf_range(h * 0.18, h * 0.38)
		var mid := Vector2(x0 + side * len * 0.55, y0 - len * 0.35)
		var tip := Vector2(x0 + side * len, y0 - len * rng.randf_range(0.5, 0.9))
		var br := Polygon2D.new()
		br.polygon = PackedVector2Array([Vector2(x0, y0 + 1.5), Vector2(x0, y0 - 0.5), mid + Vector2(0, -0.5), tip, mid + Vector2(0, 1)])
		br.color = color
		tree.add_child(br)
		# Ramita.
		var tw := Polygon2D.new()
		var tw_tip := mid + Vector2(side * len * 0.15, -len * 0.45)
		tw.polygon = PackedVector2Array([mid + Vector2(-0.5, 0), mid + Vector2(0.5, 0), tw_tip])
		tw.color = color
		tree.add_child(tw)


func _make_clouds() -> Node2D:
	var root := Node2D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var list := []
	for i in 6:
		list.append([rng.randf_range(0, W), rng.randf_range(-10, 20), rng.randi_range(4, 7)])
	for copy in 3:
		for c in list:
			var cloud := Node2D.new()
			cloud.position = Vector2(copy * W + c[0], c[1])
			var r: int = c[2]
			for k in [[-r, 1, r - 1], [0, 0, r], [r, 1, r - 1], [r / 2, -r / 2, r - 2]]:
				var b := _circle(maxi(2, k[2]), Color(1, 1, 1, 0.9))
				b.position = Vector2(k[0], k[1])
				cloud.add_child(b)
			root.add_child(cloud)
	return root
