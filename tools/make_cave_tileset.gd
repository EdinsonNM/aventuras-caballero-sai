extends SceneTree
## Crea el tileset de las Cuevas Púrpura a partir del de la Pradera: mismo
## atlas (mismas colisiones), roca azul-gris, musgo de cristal violeta y el
## agua convertida en ácido púrpura brillante.
##   godot --headless --path . -s res://tools/make_cave_tileset.gd

const SRC := "res://assets/sprites/world_tileset.png"
const DST := "res://assets/sprites/cave/cave_tileset.png"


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
	print("tileset de la cueva: ", DST)
	quit()


## Tiles nuevos en columnas libres del atlas:
##   (12,0) y (13,0) roca oscura sin bordes (relleno bajo el suelo),
##   (12,1) superficie del ácido púrpura, (13,1) ácido púrpura.
func _paint_custom(img: Image) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var earth := [Color("1f1d33"), Color("25223b"), Color("2b2742"), Color("1b1a2d")]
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
			img.set_pixel(ox + px, py, Color("3c3760"))
			img.set_pixel(ox + px + 1, py, Color("8a5cc8"))
			img.set_pixel(ox + px, py + 1, Color("161427"))
		if t == 1:
			# Vetas de cristal.
			for k in 4:
				img.set_pixel(ox + 4 + k, 9 - k, Color("b07ef0"))
	# Ácido púrpura: violeta oscuro con brillo rosa arriba y burbujas.
	for y in 16:
		for x in 16:
			var deep := Color("5a1e6e").lerp(Color("2e0f44"), y / 15.0)
			img.set_pixel(13 * 16 + x, 16 + y, deep)
			var top := deep
			var wave := 3 + int(sin(x * 0.8) * 1.5)
			if y < wave:
				top = Color(0, 0, 0, 0)
			elif y == wave:
				top = Color("ffb0ff")
			elif y == wave + 1:
				top = Color("e060f0")
			else:
				top = Color("9a2fb0").lerp(Color("5a1e6e"), (y - wave) / 12.0)
			img.set_pixel(12 * 16 + x, 16 + y, top)
	for b in [[3, 9], [10, 12], [7, 5]]:
		img.set_pixel(13 * 16 + b[0], 16 + b[1], Color("f08cff"))
		img.set_pixel(12 * 16 + b[0], 16 + b[1] + 2, Color("f08cff"))


func _grade(c: Color) -> Color:
	var h := c.h
	var s := c.s
	var v := c.v
	if s > 0.25 and h > 0.5 and h < 0.7:
		# Agua azul -> ácido púrpura.
		return Color.from_hsv(0.83 + (h - 0.55) * 0.2, minf(1.0, s * 1.1), minf(1.0, v * 0.95), c.a)
	if s > 0.2 and h > 0.17 and h < 0.48:
		# Pasto -> musgo de cristal violeta.
		return Color.from_hsv(0.76, minf(1.0, s * 0.75), v * 0.8, c.a)
	if h < 0.14 or h > 0.9:
		# Tierra, madera y piedra cálida -> roca azul-gris de cueva.
		return Color.from_hsv(0.69, s * 0.35, v * 0.55, c.a).lerp(Color(0.18, 0.17, 0.3, c.a), 0.2)
	return Color.from_hsv(0.7, s * 0.4, v * 0.6, c.a).lerp(Color(0.2, 0.19, 0.32, c.a), 0.15)
