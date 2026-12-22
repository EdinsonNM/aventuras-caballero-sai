extends SceneTree
## Crea el tileset del Castillo de Morgrath a partir del de la Pradera: mismo
## atlas (mismas colisiones), piedra gris fría de castillo, musgo oscuro
## rojizo y el agua convertida en lava.
##   godot --headless --path . -s res://tools/make_castle_tileset.gd

const SRC := "res://assets/sprites/world_tileset.png"
const DST := "res://assets/sprites/castle/castle_tileset.png"


func _init() -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(SRC))
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.01:
				continue
			img.set_pixel(x, y, _grade(c))
	_paint_custom(img)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DST).get_base_dir())
	img.save_png(ProjectSettings.globalize_path(DST))
	print("tileset del castillo: ", DST)
	quit()


## Tiles nuevos en columnas libres del atlas:
##   (12,0) y (13,0) muro de ladrillos del castillo (relleno),
##   (12,1) superficie de lava, (13,1) lava.
func _paint_custom(img: Image) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var bricks := [Color("3a3846"), Color("423f4f"), Color("36333f"), Color("46424f")]
	var mortar := Color("1d1b24")
	for t in 2:
		var ox := (12 + t) * 16
		for y in 16:
			for x in 16:
				var row := y / 8
				var off := 4 if (row + t) % 2 == 0 else 12
				var edge_y := y % 8 == 7
				var edge_x := (x + off) % 16 == 0 or (x + off) % 16 == 15
				var c: Color = bricks[(row * 3 + int((x + off) / 16) + t) % 4]
				if (x + y * 3 + t) % 11 == 0:
					c = c.lightened(0.08)
				if edge_y or edge_x:
					c = mortar
				elif y % 8 == 0:
					c = c.lightened(0.12)
				img.set_pixel(ox + x, y, c)
		if t == 1:
			# Grieta.
			for k in 4:
				img.set_pixel(ox + 5 + k, 3 + k, mortar)
	# Lava: naranja brillante arriba, rojo oscuro abajo.
	for y in 16:
		for x in 16:
			var deep := Color("c0300c").lerp(Color("6a1206"), y / 15.0)
			img.set_pixel(13 * 16 + x, 16 + y, deep)
			var top := deep
			var wave := 3 + int(sin(x * 0.8) * 1.5)
			if y < wave:
				top = Color(0, 0, 0, 0)
			elif y == wave:
				top = Color("fff0a0")
			elif y == wave + 1:
				top = Color("ffb020")
			else:
				top = Color("ff7010").lerp(Color("c0300c"), (y - wave) / 12.0)
			img.set_pixel(12 * 16 + x, 16 + y, top)
	for b in [[3, 9], [10, 12], [7, 5]]:
		img.set_pixel(13 * 16 + b[0], 16 + b[1], Color("ffc040"))
		img.set_pixel(12 * 16 + b[0], 16 + b[1] + 2, Color("ffc040"))


func _grade(c: Color) -> Color:
	var h := c.h
	var s := c.s
	var v := c.v
	if s > 0.25 and h > 0.5 and h < 0.7:
		# Agua -> lava.
		return Color.from_hsv(0.04 + (h - 0.55) * 0.1, minf(1.0, s * 1.2), minf(1.0, v * 1.1), c.a)
	if s > 0.2 and h > 0.17 and h < 0.48:
		# Pasto -> musgo oscuro rojizo / alfombra.
		return Color.from_hsv(0.97, minf(1.0, s * 0.7), v * 0.6, c.a)
	if h < 0.14 or h > 0.9:
		# Tierra y piedra cálida -> piedra gris fría de castillo.
		return Color.from_hsv(0.7, s * 0.18, v * 0.62, c.a).lerp(Color(0.24, 0.23, 0.28, c.a), 0.2)
	return Color.from_hsv(0.7, s * 0.2, v * 0.66, c.a).lerp(Color(0.25, 0.24, 0.3, c.a), 0.15)
