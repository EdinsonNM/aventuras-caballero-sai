extends SceneTree
## Convierte la hoja de Sai generada con ChatGPT (fondo magenta, 4 filas:
## quieto 4, caminar 6, salto 1+1, ataque 4) en las hojas de 48x32 que usa
## scenes/sai.tscn, con los mismos nombres de archivo y número de cuadros.
##   godot --headless --path . -s res://tools/import_sai_sheet.gd -- <hoja.png>

const CELL := 32  # alto del cuadro
const CELL_W := 48  # ancho: deja sitio a la espada y la capa
const FEET_Y := 26  # fila de los pies dentro del cuadro (igual que antes)
const HEAD_X := 24  # la cabeza queda centrada en x
const BODY_H := 25  # alto de Sai quieto, en píxeles del juego
const DST := "res://assets/sprites/"


func _initialize() -> void:
	var img := Image.load_from_file(OS.get_cmdline_user_args()[0])
	img.convert(Image.FORMAT_RGBA8)
	_key(img)
	var rows := _bands(img)
	print("filas: ", rows.size(), " cuadros: ", rows.map(func(r): return r.size()))
	var idle: Array = rows[0]
	var max_h := 0
	for r in idle:
		max_h = maxi(max_h, r.size.y)
	var s := float(BODY_H) / max_h
	var f := func(r: Rect2i) -> Image: return _cell(_shrink(img.get_region(r), s))
	var walk: Array = rows[1]
	var jump: Array = rows[2]
	var atk: Array = rows[3]
	_save("sai descansando.png", idle.slice(0, 4).map(f))
	var wsel := [walk[0], walk[1], walk[3], walk[4]] if walk.size() >= 6 else walk.slice(0, 4)
	_save("sai caminando.png", wsel.map(f))
	var up: Image = f.call(jump[0])
	var down: Image = f.call(jump[jump.size() - 1])
	_save("jugador-sai- saltando  con armadura-Sheet.png", [up, up, up, down, down])
	_save("sai-peleando.png", atk.slice(0, 4).map(f))
	quit()


func _save(file: String, cells: Array) -> void:
	var out := Image.create(CELL_W * cells.size(), CELL, false, Image.FORMAT_RGBA8)
	for i in cells.size():
		out.blend_rect(cells[i], Rect2i(0, 0, CELL_W, CELL), Vector2i(i * CELL_W, 0))
	out.save_png(ProjectSettings.globalize_path(DST + file))
	print("ok ", file)


## Fondo magenta (o el color de la esquina) a transparente.
func _key(img: Image) -> void:
	var bg := img.get_pixel(2, 2)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var d := absf(c.r - bg.r) + absf(c.g - bg.g) + absf(c.b - bg.b)
			if d < 0.35 or (c.r > 0.6 and c.b > 0.6 and c.g < 0.45):
				img.set_pixel(x, y, Color(0, 0, 0, 0))


func _used(img: Image, horizontal: bool) -> PackedByteArray:
	var n := img.get_height() if horizontal else img.get_width()
	var m := img.get_width() if horizontal else img.get_height()
	var out := PackedByteArray()
	out.resize(n)
	for i in n:
		var k := 0
		for j in m:
			var a := img.get_pixel(j, i).a if horizontal else img.get_pixel(i, j).a
			if a > 0.5:
				k += 1
		out[i] = 1 if k > 2 else 0
	return out


func _runs(used: PackedByteArray, min_len: int) -> Array:
	var out := []
	var i := 0
	while i < used.size():
		if used[i] == 1:
			var a := i
			while i < used.size() and used[i] == 1:
				i += 1
			if i - a >= min_len:
				out.append(Vector2i(a, i))
		else:
			i += 1
	return out


## Filas de personajes y, en cada una, sus cuadros (rects ajustados).
func _bands(img: Image) -> Array:
	var rows := []
	for rr in _runs(_used(img, true), img.get_height() / 30):
		var band := img.get_region(Rect2i(0, rr.x, img.get_width(), rr.y - rr.x))
		var frames := []
		for cc in _runs(_used(band, false), img.get_width() / 60):
			var sub := band.get_region(Rect2i(cc.x, 0, cc.y - cc.x, band.get_height()))
			var u := sub.get_used_rect()
			frames.append(Rect2i(cc.x + u.position.x, rr.x + u.position.y, u.size.x, u.size.y))
		rows.append(frames)
	return rows


## Reduce eligiendo en cada bloque el color más frecuente (pixel art limpio).
func _shrink(src: Image, s: float) -> Image:
	var w := maxi(1, roundi(src.get_width() * s))
	var h := maxi(1, roundi(src.get_height() * s))
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var counts := {}
			var best := Color(0, 0, 0, 0)
			var best_n := 0
			var x0 := int(x / s)
			var y0 := int(y / s)
			var x1 := maxi(x0 + 1, int((x + 1) / s))
			var y1 := maxi(y0 + 1, int((y + 1) / s))
			for sy in range(y0, mini(y1, src.get_height())):
				for sx in range(x0, mini(x1, src.get_width())):
					var c := src.get_pixel(sx, sy)
					var key := 0 if c.a < 0.5 else (1 + (int(c.r * 15) << 8) + (int(c.g * 15) << 4) + int(c.b * 15))
					var n: int = counts.get(key, [0, c])[0] + 1
					counts[key] = [n, c]
					if n > best_n:
						best_n = n
						best = c
			best.a = 1.0 if best.a >= 0.5 else 0.0
			out.set_pixel(x, y, best)
	return out


## Coloca el cuadro en 48x32: pies en FEET_Y y cabeza centrada.
func _cell(f: Image) -> Image:
	var head_rows := maxi(1, int(f.get_height() * 0.4))
	var sum := 0.0
	var n := 0
	for y in head_rows:
		for x in f.get_width():
			if f.get_pixel(x, y).a > 0.5:
				sum += x
				n += 1
	var hx := roundi(sum / maxi(1, n))
	var out := Image.create(CELL_W, CELL, false, Image.FORMAT_RGBA8)
	var dst := Vector2i(HEAD_X - hx, FEET_Y + 1 - f.get_height())
	out.blend_rect(f, Rect2i(Vector2i.ZERO, f.get_size()), dst)
	return out
