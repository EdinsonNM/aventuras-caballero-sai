extends SceneTree
## Añade a Sai el penacho (colita azul del casco) y la capa en cada cuadro
## de sus hojas de sprites. Lee los originales de assets/source_art/sai_original
## y escribe en assets/sprites.
##   godot --headless -s res://tools/add_plume_cape.gd --path .

const SRC := "res://assets/source_art/sai_original/"
const DST := "res://assets/sprites/"
const SHEETS := ["sai caminando.png", "jugador-sai- saltando  con armadura-Sheet.png", "sai descansando.png", "sai-peleando.png"]
const CELL := 32
const COLORS := {
	"K": Color8(0, 0, 0),
	"B": Color8(64, 112, 224),
	"L": Color8(150, 192, 255),
	"D": Color8(36, 66, 150),
	"C": Color8(44, 74, 168),
	"S": Color8(28, 48, 112),
}
## Penacho relativo a la esquina izquierda del borde superior del casco.
const PLUME := [
	[-3, 1, "KKKKK"],
	[-2, 0, "KLLBBBK"],
	[-1, -2, "KKBBBBBBK"],
	[0, -3, "KBBB"],
	[1, -4, "KBBD"],
	[2, -5, "KBDD"],
	[3, -6, "KDDK"],
	[4, -6, "KDK"],
	[5, -6, "KK"],
]


func _initialize() -> void:
	for f in SHEETS:
		var img := Image.load_from_file(ProjectSettings.globalize_path(SRC + f))
		img.convert(Image.FORMAT_RGBA8)
		for i in img.get_width() / CELL:
			_frame(img, i * CELL, i)
		img.save_png(ProjectSettings.globalize_path(DST + f))
		print("ok ", f)
	quit()


func _opaque(img: Image, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and img.get_pixel(x, y).a > 0.5


func _put(img: Image, x0: int, x: int, y: int, ch: String) -> void:
	if ch == "." or x < x0 or x >= x0 + CELL or y < 0 or y >= CELL:
		return
	if not _opaque(img, x, y):
		img.set_pixel(x, y, COLORS[ch])


func _frame(img: Image, x0: int, index: int) -> void:
	# Borde superior del casco: primera fila con 6+ píxeles opacos seguidos.
	var top := -1
	var left := -1
	var right := -1
	for y in CELL:
		var run := 0
		for x in range(x0, x0 + CELL):
			run = run + 1 if _opaque(img, x, y) else 0
			if run >= 6:
				top = y
				right = x
				while _opaque(img, right + 1, y):
					right += 1
				left = right
				while _opaque(img, left - 1, y):
					left -= 1
				break
		if top >= 0:
			break
	if top < 0:
		return
	# Hombros: primera fila bajo la cara donde el ancho se estrecha (cuello).
	var neck := top + 12
	var feet := top
	for y in range(top, CELL):
		for x in range(x0, x0 + CELL):
			if _opaque(img, x, y):
				feet = y
	_cape(img, x0, left, neck, feet, index)
	for row in PLUME:
		var s: String = row[2]
		for k in s.length():
			_put(img, x0, left + row[1] + k, top + row[0], s[k])


## Capa detrás del cuerpo (a la izquierda, Sai mira a la derecha).
func _cape(img: Image, x0: int, left: int, neck: int, feet: int, index: int) -> void:
	var bottom := feet - 2
	var wave := index % 2
	var last_edge := 99999
	for y in range(neck, bottom + 1):
		# Borde izquierdo del cuerpo; la capa cae recta (no se mete hacia dentro).
		var edge := -1
		for x in range(left - 2, left + 8):
			if _opaque(img, x, y):
				edge = x
				break
		if edge < 0:
			continue
		edge = mini(edge, last_edge)
		last_edge = edge
		var t := float(y - neck) / maxf(1.0, bottom - neck)
		var w := 1 + int(t * 3.0) + (wave if y > neck + 4 else 0)
		_put(img, x0, edge - w - 1, y, "K")
		for k in w:
			var ch := "K" if y == bottom else ("S" if k == 0 else "C")
			_put(img, x0, edge - 1 - k, y, ch)
