extends SceneTree
## Corta una hoja de sprites de ChatGPT (fondo magenta, una fila por
## personaje) en tiras: un PNG por fila, cuadros del mismo tamaño, pies
## alineados abajo y centrados. Cada fila se escala a la altura pedida
## (la del cuadro más alto de la fila).
##   godot --headless --path . -s res://tools/import_sheet.gd -- <hoja.png> <carpeta res://> nombre:alto[:cuadros[:r]] ...
## Ejemplo:
##   ... -- hoja.png res://assets/sprites/enemies/ wolf:18 spider:20 wisp:14

const SAI := preload("res://tools/import_sai_sheet.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var img := Image.load_from_file(args[0])
	img.convert(Image.FORMAT_RGBA8)
	_key(img)
	var h = SAI.new()
	var rows: Array = h._bands(img)
	print("filas: ", rows.map(func(r): return r.size()))
	var dst: String = args[1]
	for i in range(2, args.size()):
		var spec: PackedStringArray = args[i].split(":")
		var row: Array = rows[i - 2]
		if spec.size() > 2 and spec[2] != "":
			row = row.slice(0, int(spec[2]))
		# 4º campo "r": alinea los cuadros por la derecha (personajes que
		# miran a la izquierda y estiran los brazos hacia ese lado).
		var align_right := spec.size() > 3 and spec[3] == "r"
		var max_h := 0
		for r: Rect2i in row:
			max_h = maxi(max_h, r.size.y)
		var s := float(spec[1]) / max_h
		var frames := []
		var cw := 0
		var ch := 0
		for r: Rect2i in row:
			var f: Image = h._shrink(img.get_region(r), s)
			frames.append(f)
			cw = maxi(cw, f.get_width())
			ch = maxi(ch, f.get_height())
		cw += 2
		var out := Image.create(cw * frames.size(), ch, false, Image.FORMAT_RGBA8)
		for k in frames.size():
			var f: Image = frames[k]
			var x0 := k * cw + ((cw - f.get_width() - 1) if align_right else (cw - f.get_width()) / 2)
			out.blend_rect(f, Rect2i(Vector2i.ZERO, f.get_size()), Vector2i(x0, ch - f.get_height()))
		out.save_png(ProjectSettings.globalize_path(dst + spec[0] + ".png"))
		print("ok %s: %d cuadros de %dx%d" % [spec[0], frames.size(), cw, ch])
	quit()


## Quita solo el magenta del fondo (las marcas moradas de los dibujos se quedan).
func _key(img: Image) -> void:
	var bg := img.get_pixel(2, 2)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var d := absf(c.r - bg.r) + absf(c.g - bg.g) + absf(c.b - bg.b)
			# KEY_SOFT=1: solo el color del fondo (para dibujos con mucho violeta).
			var strong := c.r > 0.85 and c.b > 0.8 and c.g < 0.3 and not OS.has_environment("KEY_SOFT")
			if d < (0.22 if OS.has_environment("KEY_SOFT") else 0.3) or strong:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
