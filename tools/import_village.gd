extends SceneTree
## Convierte la hoja de ChatGPT (fondo magenta; fila 1: casa y casa atacada,
## fila 2: aldeano quieto, caminando A, B y saludando) en
## assets/sprites/village/house.png (2 cuadros) y villager.png (4 cuadros).
##   godot --headless --path . -s res://tools/import_village.gd -- <hoja.png>

const HOUSE_H := 56
const VILLAGER_H := 22
const DST := "res://assets/sprites/village/"
const SAI := preload("res://tools/import_sai_sheet.gd")


func _initialize() -> void:
	var img := Image.load_from_file(OS.get_cmdline_user_args()[0])
	img.convert(Image.FORMAT_RGBA8)
	var h = SAI.new()
	h._key(img)
	var rows: Array = h._bands(img)
	print("filas: ", rows.map(func(r): return r.size()))
	_strip(h, img, rows[0].slice(0, 2), HOUSE_H, "house.png", true)
	_strip(h, img, rows[1].slice(0, 4), VILLAGER_H, "villager.png")
	quit()


## Todos los cuadros a la misma escala (la del más alto), apoyados abajo y
## centrados.
func _strip(h, img: Image, rects: Array, target_h: int, file: String, align_left := false) -> void:
	var max_h := 0
	for r: Rect2i in rects:
		max_h = maxi(max_h, r.size.y)
	var s := float(target_h) / max_h
	var frames := []
	var cw := 0
	for r: Rect2i in rects:
		var f: Image = h._shrink(img.get_region(r), s)
		frames.append(f)
		cw = maxi(cw, f.get_width())
	cw += 2
	var out := Image.create(cw * frames.size(), target_h, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		var f: Image = frames[i]
		out.blend_rect(f, Rect2i(Vector2i.ZERO, f.get_size()), Vector2i(i * cw + (1 if align_left else (cw - f.get_width()) / 2), target_h - f.get_height()))
	out.save_png(ProjectSettings.globalize_path(DST + file))
	print("ok ", file, " celda ", cw, "x", target_h)
