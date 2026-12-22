extends SceneTree
## Dibuja el slime azul: slime_blue.png (gigante, celdas de 44x36) y
## slime_blue_small.png (cría, celdas de 22x18). Seis cuadros por fila:
## 0-3 reposo, 4 salto, 5 aplastado. Mira a la derecha y pisa el borde de abajo.
##   godot --headless --path . -s res://tools/make_blue_slime.gd

const DIR := "res://assets/sprites/enemies/"
const OUTLINE := Color("14264f")
const BODY := [Color("2459a8"), Color("2f7fd6"), Color("4aa8f0"), Color("86d4ff")]
## [medio ancho, alto] de cada cuadro, en fracción de la celda.
const POSES := [[0.42, 0.74], [0.44, 0.69], [0.46, 0.64], [0.44, 0.69], [0.36, 0.92], [0.49, 0.42]]


func _init() -> void:
	_sheet("slime_blue", Vector2i(44, 36))
	_sheet("slime_blue_small", Vector2i(22, 18))
	quit()


func _sheet(file: String, cell: Vector2i) -> void:
	var img := Image.create(cell.x * POSES.size(), cell.y, false, Image.FORMAT_RGBA8)
	for i in POSES.size():
		_slime(img, i * cell.x, cell, POSES[i][0] * cell.x, POSES[i][1] * cell.y)
	print(file, ": ", img.save_png(ProjectSettings.globalize_path(DIR + file + ".png")))


func _slime(img: Image, ox: int, cell: Vector2i, w: float, h: float) -> void:
	for y in cell.y:
		for x in cell.x:
			if not _inside(x, y, cell, w, h):
				continue
			var edge := false
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not _inside(x + d.x, y + d.y, cell, w, h):
					edge = true
			img.set_pixel(ox + x, y, OUTLINE if edge else _shade(x, y, cell, w, h))
	var u := cell.x / 22  # 2 en el gigante, 1 en la cría
	var cx := ox + cell.x / 2
	var eye_y := cell.y - int(h * 0.6)
	# Brillo arriba a la izquierda.
	img.fill_rect(Rect2i(cx - int(w * 0.5), cell.y - int(h * 0.8), 2 * u, u), Color.WHITE)
	# Ojos (con brillo) y boca, corridos hacia la derecha: ahí mira.
	for ex in [cx, cx + 4 * u]:
		img.fill_rect(Rect2i(ex, eye_y, 2 * u, 3 * u), OUTLINE)
		img.fill_rect(Rect2i(ex, eye_y, u, u), Color.WHITE)
	img.fill_rect(Rect2i(cx + 2 * u, eye_y + 3 * u, 2 * u, u), OUTLINE)


func _inside(x: int, y: int, cell: Vector2i, w: float, h: float) -> bool:
	if y >= cell.y:
		return false
	var nx := absf(x + 0.5 - cell.x * 0.5) / w
	var ny := (cell.y - y - 0.5) / h
	return pow(nx, 2.6) + pow(ny, 2.2) <= 1.0


func _shade(x: int, y: int, cell: Vector2i, w: float, h: float) -> Color:
	var nx := (x + 0.5 - cell.x * 0.5) / w
	var ny := (cell.y - y - 0.5) / h
	var light := ny * 0.75 - nx * 0.25 + 0.12
	return BODY[clampi(int(light * 4.0), 0, 3)]
