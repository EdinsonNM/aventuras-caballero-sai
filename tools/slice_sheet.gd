extends SceneTree
## Convierte una imagen generada (fondo magenta, frames en fila) en una tira
## de sprites pixel art del tamaño del juego.
## Uso: godot --headless -s tools/slice_sheet.gd -- <entrada.png> <salida.png> <alto_px> [frames_esperados]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	img.convert(Image.FORMAT_RGBA8)
	var target_h := int(a[2])
	_key_background(img)
	var frames := _split_columns(img)
	if a.size() > 3 and frames.size() != int(a[3]):
		push_warning("Se esperaban %s frames y se encontraron %d" % [a[3], frames.size()])
	# Tamaño común: el mayor alto define la escala.
	var max_h := 0
	var max_w := 0
	for r in frames:
		max_h = max(max_h, r.size.y)
		max_w = max(max_w, r.size.x)
	var s := float(target_h) / max_h
	var cell := Vector2i(int(ceil(max_w * s)) + 2, target_h + 2)
	var out := Image.create(cell.x * frames.size(), cell.y, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		var r: Rect2i = frames[i]
		var f := img.get_region(r)
		var w := maxi(1, int(round(r.size.x * s)))
		var h := maxi(1, int(round(r.size.y * s)))
		f.resize(w, h, Image.INTERPOLATE_NEAREST)
		_harden_alpha(f)
		# Centrado en x, apoyado abajo.
		var dst := Vector2i(i * cell.x + (cell.x - w) / 2, cell.y - 1 - h)
		out.blend_rect(f, Rect2i(Vector2i.ZERO, f.get_size()), dst)
	out.save_png(a[1])
	print("frames=%d celda=%s" % [frames.size(), cell])
	quit()


func _key_background(img: Image) -> void:
	var bg := img.get_pixel(2, 2)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var d := absf(c.r - bg.r) + absf(c.g - bg.g) + absf(c.b - bg.b)
			var magenta := c.r > 0.6 and c.b > 0.6 and c.g < 0.45
			if d < 0.35 or magenta or c.a < 0.5:
				img.set_pixel(x, y, Color(0, 0, 0, 0))


func _harden_alpha(img: Image) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			c.a = 1.0 if c.a >= 0.5 else 0.0
			img.set_pixel(x, y, c)


## Separa frames por columnas vacías; ignora manchas pequeñas.
func _split_columns(img: Image) -> Array:
	var w := img.get_width()
	var h := img.get_height()
	var col_used := PackedByteArray()
	col_used.resize(w)
	for x in w:
		var n := 0
		for y in h:
			if img.get_pixel(x, y).a > 0.5:
				n += 1
		col_used[x] = 1 if n > 2 else 0
	var rects := []
	var x := 0
	while x < w:
		if col_used[x] == 1:
			var x0 := x
			while x < w and col_used[x] == 1:
				x += 1
			var sub := img.get_region(Rect2i(x0, 0, x - x0, h))
			var used := sub.get_used_rect()
			if used.size.x > w / 40 and used.size.y > h / 20:
				rects.append(Rect2i(x0 + used.position.x, used.position.y, used.size.x, used.size.y))
		else:
			x += 1
	return rects
