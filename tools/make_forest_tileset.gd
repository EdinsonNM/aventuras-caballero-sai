extends SceneTree
## Crea el tileset del Bosque Marchito a partir del de la Pradera: mismo
## atlas (mismas colisiones), con colores apagados de bosque muerto y el agua
## azul convertida en agua venenosa verde.
##   godot --headless --path . -s res://tools/make_forest_tileset.gd

const SRC := "res://assets/sprites/world_tileset.png"
const DST := "res://assets/sprites/forest/forest_tileset.png"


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
	img.save_png(ProjectSettings.globalize_path(DST))
	print("tileset del bosque: ", DST)
	quit()


## Tiles nuevos en columnas libres del atlas:
##   (12,0) y (13,0) tierra oscura sin bordes (relleno bajo el suelo),
##   (12,1) superficie del agua venenosa, (13,1) agua venenosa.
func _paint_custom(img: Image) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var earth := [Color("2e2330"), Color("342834"), Color("3a2c36"), Color("2a2030")]
	for t in 2:
		var ox := (12 + t) * 16
		for y in 16:
			for x in 16:
				# Ruido suave que se repite sin costuras (cuadro de 16 px).
				var n := sin((x + t * 5) * 0.9) * 0.5 + sin(y * 1.3 + x * 0.4) * 0.5
				var c: Color = earth[clampi(int((n + 1.0) * 1.6 + rng.randf() * 0.8), 0, 3)]
				img.set_pixel(ox + x, y, c)
		# Piedritas y una raíz fina.
		for k in 3:
			var px := rng.randi_range(1, 13)
			var py := rng.randi_range(1, 13)
			img.set_pixel(ox + px, py, Color("4a3a46"))
			img.set_pixel(ox + px + 1, py, Color("564452"))
			img.set_pixel(ox + px, py + 1, Color("241a26"))
		if t == 1:
			for x in 16:
				var y := 6 + int(sin(x * 0.7) * 2.0)
				img.set_pixel(ox + x, y, Color("4b3528"))
	# Agua venenosa: verde oscuro con brillo arriba y burbujas.
	for y in 16:
		for x in 16:
			var deep := Color("2f5a1e").lerp(Color("1c3a14"), y / 15.0)
			img.set_pixel(13 * 16 + x, 16 + y, deep)
			var top := deep
			var wave := 3 + int(sin(x * 0.8) * 1.5)
			if y < wave:
				top = Color(0, 0, 0, 0)
			elif y == wave:
				top = Color("b6f04a")
			elif y == wave + 1:
				top = Color("7cc23a")
			else:
				top = Color("3d7326").lerp(Color("2f5a1e"), (y - wave) / 12.0)
			img.set_pixel(12 * 16 + x, 16 + y, top)
	for b in [[3, 9], [10, 12], [7, 5]]:
		img.set_pixel(13 * 16 + b[0], 16 + b[1], Color("6aa83a"))
		img.set_pixel(12 * 16 + b[0], 16 + b[1] + 2, Color("6aa83a"))


func _grade(c: Color) -> Color:
	var h := c.h
	var s := c.s
	var v := c.v
	if s > 0.25 and h > 0.5 and h < 0.7:
		# Agua azul -> veneno verde ácido.
		return Color.from_hsv(0.27 + (h - 0.55) * 0.2, minf(1.0, s * 1.05), v * 0.85, c.a)
	if s > 0.2 and h > 0.17 and h < 0.48:
		# Pasto y hojas: musgo oscuro azulado.
		return Color.from_hsv(0.36, s * 0.55, v * 0.62, c.a)
	if h < 0.14 or h > 0.9:
		# Tierra, madera y piedra cálida: marrón grisáceo con toque morado.
		var hh := fposmod(h - 0.04, 1.0) if h < 0.14 else h
		return Color.from_hsv(hh, s * 0.6, v * 0.62, c.a).lerp(Color(0.32, 0.26, 0.36, c.a), 0.18)
	return Color.from_hsv(h, s * 0.6, v * 0.65, c.a).lerp(Color(0.3, 0.28, 0.36, c.a), 0.15)
