extends CanvasLayer
## Fondo pixel art con parallax para la Pradera de Lumen: cielo degradado,
## sol, nubes, montañas lejanas, colinas y una línea de árboles. Se dibuja en
## espacio de pantalla (píxeles del juego x PIXEL) y sigue a la cámara.

const PIXEL := 4.0  # el juego usa zoom 4
const STRIP_FRAMES := 8
const STRIP_FPS := 8.0
const W := 384  # ancho de un tramo repetible, en píxeles del juego

## "pradera" (colinas y árboles redondos), "bosque" (árboles muertos) o
## "cueva" (paredes de roca, cristales y estalactitas) o "pradera_dorada"
## (trigales, molinos y el castillo del otro reino) o "pueblo" (el
## pueblo del otro reino, destruido y en llamas) o "techos" (la ciudad bajo la
## tormenta, vista desde arriba) o "fabrica" (las naves y chimeneas a las que
## se baja en globo: suben por abajo al acercarse).
@export var style := "pradera"
@export var sky_top := Color("4a8fd4")
@export var sky_bottom := Color("bfe6f5")
## Altura del mundo donde se apoyan las colinas cuando la cámara está ahí.
@export var horizon_world_y := -150.0
## Solo en "pradera_dorada": x de la cámara desde la que el pueblo en llamas del
## nivel 6 entra por la derecha de la pantalla (0 = nunca).
@export var town_from := 0.0

## Horizonte del pueblo: deja sus casas a la altura que tienen en el nivel 6.
const TOWN_HORIZON := -265.0
const TOWN_FAR := preload("res://assets/sprites/town/bg_far.png")
const TOWN_MID := preload("res://assets/sprites/town/bg_mid.png")
const TOWN_NEAR := preload("res://assets/sprites/town/bg_near.png")

var layers: Array = []  # [{node, fx, fy, base_y, town_x}]
var clouds: Node2D
var cloud_x := 0.0
## Dibujos animados del fondo (el pueblo ardiendo) y su reloj.
var strips: Array[Sprite2D] = []
var strip_time := 0.0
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
	if style == "cueva":
		clouds.visible = false
		sun.visible = false
		# Pared del fondo con vetas de cristal, techo con estalactitas y
		# estalagmitas cada vez más cerca y oscuras.
		_add_layer(_make_ridge(Color("3a2550"), Color("5c3a7c"), 60.0, 16.0, [2, 3, 5], 51, false), 0.06, 0.03, 70.0)
		_add_layer(_make_crystals(Color("a070e0"), Color("e2c4ff"), 61, 0.0), 0.1, 0.05, 74.0)
		_add_layer(_make_ceiling(Color("1c1428"), 71, 14, 40), 0.12, 0.06, 6.0)
		_add_layer(_make_spires(Color("2a1d3c"), 81, 18, 46, 10, 22), 0.22, 0.1, 104.0)
		_add_layer(_make_crystals(Color("7e4cc8"), Color("cfa6ff"), 91, 2.0), 0.3, 0.14, 110.0)
		_add_layer(_make_ceiling(Color("120c1b"), 93, 20, 56), 0.35, 0.16, -2.0)
		_add_layer(_make_spires(Color("140e1e"), 101, 28, 64, 18, 34), 0.5, 0.24, 134.0)
		return
	if style == "castillo":
		clouds.modulate = Color(0.45, 0.42, 0.6)
		sun.visible = false
		# Montañas lejanas, el castillo de Morgrath con torres y ventanas
		# encendidas, y murallas cada vez más cerca y oscuras.
		_add_layer(_make_ridge(Color("2c2540"), Color("3e3458"), 40.0, 14.0, [2, 3, 5], 61, false), 0.05, 0.03, 80.0)
		_add_layer(_make_towers(Color("231d33"), Color(1.0, 0.8, 0.35), 11, 40, 90, 50, 110), 0.12, 0.06, 96.0)
		_add_layer(_make_towers(Color("1a1526"), Color(0.6, 1.0, 0.45), 23, 26, 60, 34, 70), 0.25, 0.12, 112.0)
		_add_layer(_make_walls(Color("120e1a"), 31), 0.45, 0.22, 132.0)
		return
	if style == "camino":
		# Montañas al atardecer, el castillo a lo lejos y pinares.
		_add_layer(_make_ridge(Color("6a5a92"), Color("9a80b4"), 44.0, 16.0, [2, 3, 5], 61, false), 0.05, 0.03, 78.0)
		_add_layer(_make_towers(Color("4a3f70"), Color(1.0, 0.8, 0.35), 11, 30, 64, 90, 170), 0.09, 0.05, 92.0)
		_add_layer(_make_pines(Color("3f4a6a"), 17, 14, 26, 6, 13), 0.2, 0.1, 102.0)
		_add_layer(_make_pines(Color("2a3850"), 29, 22, 42, 10, 24), 0.4, 0.2, 124.0)
		return
	if style == "pradera_dorada":
		# Montañas, el castillo del otro reino a lo lejos, trigales y molinos.
		_add_layer(_make_ridge(Color("b9a0c8"), Color("fbeadf"), 34.0, 16.0, [2, 5, 9], 19, true), 0.06, 0.04, 72.0)
		_add_layer(_make_towers(Color("a77f9c"), Color(1.0, 0.86, 0.5), 11, 24, 52, 110, 190), 0.1, 0.06, 88.0)
		_add_layer(_make_ridge(Color("d9a94e"), Color("f3cf73"), 22.0, 8.0, [3, 4, 7], 37, false), 0.2, 0.1, 98.0)
		# El pueblo del final va entre las lomas, más rápido que en su nivel
		# para que llegue a llenar la pantalla. Lo lejano se ve antes.
		if town_from > 0.0:
			_add_layer(_make_strip(TOWN_FAR), 0.3, 0.05, 84.0, town_from - 250.0)
		_add_layer(_make_windmills(Color("a8763c"), 43), 0.32, 0.16, 112.0)
		if town_from > 0.0:
			_add_layer(_make_strip(TOWN_MID), 0.42, 0.09, 98.0, town_from - 200.0)
		_add_layer(_make_trees(Color("c9772c"), Color("8f5a2a")), 0.45, 0.22, 122.0)
		if town_from > 0.0:
			_add_layer(_make_strip(TOWN_NEAR), 0.55, 0.15, 208.0, town_from)
		return
	if style == "pueblo":
		# Montañas, el castillo sobre su loma y el pueblo en llamas en tres distancias.
		_add_layer(_make_ridge(Color("b9a0c8"), Color("fbeadf"), 34.0, 16.0, [2, 5, 9], 19, true), 0.05, 0.03, 66.0)
		_add_layer(_make_strip(TOWN_FAR), 0.1, 0.05, 84.0)
		_add_layer(_make_strip(TOWN_MID), 0.2, 0.09, 98.0)
		_add_layer(_make_strip(TOWN_NEAR), 0.36, 0.15, 208.0)
		return
	if style == "techos":
		# Montañas negras y la ciudad en tres distancias.
		_add_layer(_make_ridge(Color("3a3a62"), Color("565a8a"), 34.0, 16.0, [2, 5, 9], 19, false), 0.05, 0.03, 70.0)
		_add_layer(_make_strip(preload("res://assets/sprites/roofs/bg_far.png")), 0.1, 0.06, 92.0)
		_add_layer(_make_strip(preload("res://assets/sprites/roofs/bg_mid.png")), 0.2, 0.12, 126.0)
		_add_layer(_make_strip(preload("res://assets/sprites/roofs/bg_near.png")), 0.36, 0.2, 206.0)
		return
	if style == "fabrica":
		_add_layer(_make_ridge(Color("5a4668"), Color("8a6078"), 34.0, 16.0, [2, 5, 9], 19, false), 0.05, 0.04, 74.0)
		_add_layer(_make_strip(preload("res://assets/sprites/factory/bg_far.png")), 0.1, 0.06, 100.0)
		_add_layer(_make_strip(preload("res://assets/sprites/factory/bg_mid.png")), 0.2, 0.09, 136.0)
		_add_layer(_make_strip(preload("res://assets/sprites/factory/bg_near.png")), 0.36, 0.14, 196.0)
		return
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


## town_x: si no es 0, la capa no se repite hacia la izquierda; su principio
## entra por la derecha de la pantalla cuando la cámara pasa por esa x.
func _add_layer(node: Node2D, fx: float, fy: float, base_y: float, town_x := 0.0) -> void:
	node.scale = Vector2(PIXEL, PIXEL)
	add_child(node)
	layers.append({"node": node, "fx": fx, "fy": fy, "base_y": base_y, "town_x": town_x})


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	var cpos := Vector2.ZERO
	if cam:
		cpos = cam.get_screen_center_position()
	var view := get_viewport().get_visible_rect().size / PIXEL
	cloud_x += delta * 3.0
	strip_time += delta
	for s in strips:
		s.frame = int(strip_time * STRIP_FPS) % s.vframes
	for l in layers:
		var n: Node2D = l.node
		var sx: float = cpos.x * l.fx + (cloud_x if n == clouds else 0.0)
		var x := -fposmod(sx, W) - W
		var horizon := TOWN_HORIZON if l.town_x else horizon_world_y
		var y: float = l.base_y * (view.y / 162.0) - (cpos.y - horizon) * l.fy
		if l.town_x:
			x = view.x - (cpos.x - l.town_x) * l.fx
			n.visible = x < view.x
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


## Tira dibujada de W píxeles de ancho que se repite, con STRIP_FRAMES cuadros
## uno debajo de otro; debajo sigue el color de
## su última fila.
func _make_strip(tex: Texture2D) -> Node2D:
	var root := Node2D.new()
	var ground := Polygon2D.new()
	ground.polygon = PackedVector2Array([Vector2(0, 0), Vector2(W * 3, 0), Vector2(W * 3, 400), Vector2(0, 400)])
	ground.color = Color("5a4a66")
	root.add_child(ground)
	for copy in 3:
		var s := Sprite2D.new()
		s.texture = tex
		s.vframes = STRIP_FRAMES
		s.centered = false
		s.position = Vector2(copy * W, -tex.get_height() / float(STRIP_FRAMES))
		strips.append(s)
		root.add_child(s)
	return root


## Molinos lejanos sobre una loma baja, en silueta.
func _make_windmills(color: Color, seed_val: int) -> Node2D:
	var root := Node2D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var list := []
	var x := 30.0
	while x < W - 30:
		list.append([x, rng.randi_range(18, 28), rng.randf_range(0.2, 1.3)])
		x += rng.randi_range(90, 150)
	for copy in 3:
		var ground := Polygon2D.new()
		ground.polygon = PackedVector2Array([Vector2(copy * W, 0), Vector2(copy * W + W, 0), Vector2(copy * W + W, 400), Vector2(copy * W, 400)])
		ground.color = color
		root.add_child(ground)
		for m in list:
			var at := Vector2(copy * W + m[0], 0)
			var h: float = m[1]
			var tower := Polygon2D.new()
			tower.polygon = PackedVector2Array([Vector2(-5, 1), Vector2(-3, -h), Vector2(0, -h - 5), Vector2(3, -h), Vector2(5, 1)])
			tower.color = color
			tower.position = at
			root.add_child(tower)
			for k in 4:
				var sail := Polygon2D.new()
				sail.polygon = PackedVector2Array([Vector2(0, -0.5), Vector2(h * 0.6, -0.5), Vector2(h * 0.6, 2.5), Vector2(3, 2.5), Vector2(3, 0.5), Vector2(0, 0.5)])
				sail.color = color
				sail.position = at + Vector2(0, -h)
				sail.rotation = m[2] + k * PI / 2.0
				root.add_child(sail)
	return root


## Pinar: triángulos escalonados sobre suelo oscuro.
func _make_pines(color: Color, seed_val: int, min_h: int, max_h: int, min_gap: int, max_gap: int) -> Node2D:
	var root := Node2D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var list := []
	var x := float(rng.randi_range(6, 6 + min_gap))
	while x < W - 6:
		list.append([x, rng.randi_range(min_h, max_h)])
		x += rng.randi_range(min_gap, max_gap)
	for copy in 3:
		var ground := Polygon2D.new()
		ground.polygon = PackedVector2Array([Vector2(copy * W, 0), Vector2(copy * W + W, 0), Vector2(copy * W + W, 400), Vector2(copy * W, 400)])
		ground.color = color
		root.add_child(ground)
		for t in list:
			var bx: float = copy * W + t[0]
			var h: float = t[1]
			for k in 3:
				var top := -h + h * 0.24 * k
				var w := roundf(h * (0.12 + 0.07 * k))
				var p := Polygon2D.new()
				p.polygon = PackedVector2Array([Vector2(bx, top), Vector2(bx + w, top + h * 0.42), Vector2(bx - w, top + h * 0.42)])
				p.color = color
				root.add_child(p)
			var trunk := Polygon2D.new()
			trunk.polygon = PackedVector2Array([Vector2(bx - 1, -h * 0.2), Vector2(bx + 1, -h * 0.2), Vector2(bx + 1, 1), Vector2(bx - 1, 1)])
			trunk.color = color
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


## Techo de roca con estalactitas colgando (de arriba hacia abajo).
func _make_ceiling(color: Color, seed_val: int, min_h: int, max_h: int) -> Node2D:
	var root := Node2D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var drips := []
	var x := 0.0
	while x < W - 6:
		drips.append([x, rng.randi_range(4, 9), rng.randi_range(min_h / 3, max_h)])
		x += rng.randi_range(6, 16)
	for copy in 3:
		var slab := Polygon2D.new()
		slab.polygon = PackedVector2Array([Vector2(copy * W, -400), Vector2(copy * W + W, -400),
			Vector2(copy * W + W, 0), Vector2(copy * W, 0)])
		slab.color = color
		root.add_child(slab)
		for d in drips:
			var p := Polygon2D.new()
			var w: float = d[1]
			var h: float = d[2]
			var bx: float = copy * W + d[0]
			# Escalonado de 1 px para que parezca pixel art.
			var pts := PackedVector2Array()
			var steps := int(h / 2.0)
			for i in steps + 1:
				var t := float(i) / steps
				pts.append(Vector2(bx + roundf(w * 0.5 * t), roundf(h * t)))
			for i in range(steps, -1, -1):
				var t := float(i) / steps
				pts.append(Vector2(bx + w - roundf(w * 0.5 * t), roundf(h * t)))
			p.polygon = pts
			p.color = color
			root.add_child(p)
	return root


## Estalagmitas: picos de roca que suben desde un suelo oscuro.
func _make_spires(color: Color, seed_val: int, min_h: int, max_h: int, min_gap: int, max_gap: int) -> Node2D:
	var root := Node2D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var list := []
	var x := float(rng.randi_range(0, min_gap))
	while x < W - 8:
		list.append([x, rng.randi_range(6, 14), rng.randi_range(min_h, max_h)])
		x += rng.randi_range(min_gap, max_gap)
	for copy in 3:
		var ground := Polygon2D.new()
		ground.polygon = PackedVector2Array([Vector2(copy * W, 0), Vector2(copy * W + W, 0), Vector2(copy * W + W, 400), Vector2(copy * W, 400)])
		ground.color = color
		root.add_child(ground)
		for s in list:
			var p := Polygon2D.new()
			var bx: float = copy * W + s[0]
			var w: float = s[1]
			var h: float = s[2]
			p.polygon = PackedVector2Array([Vector2(bx - w, 1), Vector2(bx - w * 0.55, -h * 0.45),
				Vector2(bx - 1, -h), Vector2(bx + 1, -h), Vector2(bx + w * 0.5, -h * 0.5), Vector2(bx + w, 1)])
			p.color = color
			root.add_child(p)
	return root


## Racimos de cristales brillantes (sin suelo propio: van sobre otra capa).
func _make_crystals(color: Color, light: Color, seed_val: int, lift: float) -> Node2D:
	var root := Node2D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var list := []
	var x := float(rng.randi_range(10, 40))
	while x < W - 10:
		list.append([x, rng.randi_range(2, 4), rng.randi_range(0, 9999)])
		x += rng.randi_range(40, 90)
	for copy in 3:
		for c in list:
			var r2 := RandomNumberGenerator.new()
			r2.seed = c[2]
			for k in c[1]:
				var h := r2.randi_range(6, 14)
				var w := r2.randi_range(2, 4)
				var lean := r2.randf_range(-0.4, 0.4)
				var bx: float = copy * W + c[0] + (k - c[1] / 2.0) * 4.0
				var p := Polygon2D.new()
				p.polygon = PackedVector2Array([Vector2(bx - w, lift), Vector2(bx - w + lean * h, lift - h * 0.8),
					Vector2(bx + lean * h, lift - h), Vector2(bx + w + lean * h, lift - h * 0.8), Vector2(bx + w, lift)])
				p.color = color
				root.add_child(p)
				var f := Polygon2D.new()
				f.polygon = PackedVector2Array([Vector2(bx - 1, lift - 1), Vector2(bx - 1 + lean * h, lift - h * 0.8),
					Vector2(bx + lean * h, lift - h + 1), Vector2(bx + lean * h * 0.5, lift - 1)])
				f.color = light
				root.add_child(f)
	return root


## Torres de castillo con almenas, tejados en punta y ventanas encendidas.
func _make_towers(color: Color, window: Color, seed_val: int, min_h: int, max_h: int, min_gap: int, max_gap: int) -> Node2D:
	var root := Node2D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var list := []
	var x := float(rng.randi_range(0, min_gap))
	while x < W - 12:
		list.append([x, rng.randi_range(7, 12), rng.randi_range(min_h, max_h), rng.randi() % 3, rng.randi_range(0, 9999)])
		x += rng.randi_range(min_gap, max_gap)
	for copy in 3:
		var ground := Polygon2D.new()
		ground.polygon = PackedVector2Array([Vector2(copy * W, -6), Vector2(copy * W + W, -6), Vector2(copy * W + W, 400), Vector2(copy * W, 400)])
		ground.color = color
		root.add_child(ground)
		for t in list:
			var bx: float = copy * W + t[0]
			var w: float = t[1]
			var h: float = t[2]
			var body := Polygon2D.new()
			body.polygon = PackedVector2Array([Vector2(bx - w, 0), Vector2(bx - w, -h), Vector2(bx + w, -h), Vector2(bx + w, 0)])
			body.color = color
			root.add_child(body)
			if t[3] == 0:
				var roof := Polygon2D.new()
				roof.polygon = PackedVector2Array([Vector2(bx - w - 2, -h), Vector2(bx, -h - w * 1.8), Vector2(bx + w + 2, -h)])
				roof.color = color
				root.add_child(roof)
			else:
				var k := -w
				while k < w:
					var m := Polygon2D.new()
					m.polygon = PackedVector2Array([Vector2(bx + k, -h), Vector2(bx + k, -h - 3), Vector2(bx + k + 2, -h - 3), Vector2(bx + k + 2, -h)])
					m.color = color
					root.add_child(m)
					k += 4
			var r2 := RandomNumberGenerator.new()
			r2.seed = t[4]
			for j in r2.randi_range(1, 3):
				var wy := -h + 6 + j * 9
				if wy > -4:
					break
				var win := Polygon2D.new()
				var wx := bx + r2.randi_range(-int(w) + 2, int(w) - 4)
				win.polygon = PackedVector2Array([Vector2(wx, wy), Vector2(wx + 2, wy), Vector2(wx + 2, wy + 3), Vector2(wx, wy + 3)])
				win.color = window
				root.add_child(win)
	return root


## Muralla cercana con almenas.
func _make_walls(color: Color, seed_val: int) -> Node2D:
	var root := Node2D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for copy in 3:
		var base := Polygon2D.new()
		base.polygon = PackedVector2Array([Vector2(copy * W, -14), Vector2(copy * W + W, -14), Vector2(copy * W + W, 400), Vector2(copy * W, 400)])
		base.color = color
		root.add_child(base)
		var x := 0
		while x < W:
			var m := Polygon2D.new()
			m.polygon = PackedVector2Array([Vector2(copy * W + x, -14), Vector2(copy * W + x, -19), Vector2(copy * W + x + 5, -19), Vector2(copy * W + x + 5, -14)])
			m.color = color
			root.add_child(m)
			x += 9
		for k in 3:
			var tx := copy * W + 40 + k * 128
			var tw := Polygon2D.new()
			tw.polygon = PackedVector2Array([Vector2(tx - 10, -14), Vector2(tx - 10, -44), Vector2(tx + 10, -44), Vector2(tx + 10, -14)])
			tw.color = color
			root.add_child(tw)
			var j := -10
			while j < 10:
				var c := Polygon2D.new()
				c.polygon = PackedVector2Array([Vector2(tx + j, -44), Vector2(tx + j, -48), Vector2(tx + j + 3, -48), Vector2(tx + j + 3, -44)])
				c.color = color
				root.add_child(c)
				j += 5
	return root
