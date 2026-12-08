extends SceneTree
## Convierte la hoja de objetos de ChatGPT (fondo magenta, 5 objetos en fila:
## caja, caja rota, piedra agrietada, barril, barril encendido) en tiras de
## 16 px de ancho por cuadro en assets/sprites/props/.
##   godot --headless --path . -s res://tools/import_props.gd -- <hoja.png>

const W := 16
const H := 24  # alto de celda: sitio para la mecha encendida
const DST := "res://assets/sprites/props/"
const SAI := preload("res://tools/import_sai_sheet.gd")


func _initialize() -> void:
	var img := Image.load_from_file(OS.get_cmdline_user_args()[0])
	img.convert(Image.FORMAT_RGBA8)
	var helper = SAI.new()
	helper._key(img)
	var rows: Array = helper._bands(img)
	var objs: Array = rows[0]
	print("objetos: ", objs.size())
	# Escala común: la caja (objeto 0) mide 16 px de ancho.
	var s := float(W) / (objs[0] as Rect2i).size.x
	var cells := []
	for r: Rect2i in objs:
		var f: Image = helper._shrink(img.get_region(r), minf(s, float(W) / r.size.x))
		var c := Image.create(W, H, false, Image.FORMAT_RGBA8)
		c.blend_rect(f, Rect2i(Vector2i.ZERO, f.get_size()), Vector2i((W - f.get_width()) / 2, H - f.get_height()))
		cells.append(c)
	_save("crate.png", [cells[0], cells[1]])
	_save("stone.png", [cells[2]])
	_save("barrel.png", [cells[3], cells[4]])
	quit()


func _save(file: String, cs: Array) -> void:
	var out := Image.create(W * cs.size(), H, false, Image.FORMAT_RGBA8)
	for i in cs.size():
		out.blend_rect(cs[i], Rect2i(0, 0, W, H), Vector2i(i * W, 0))
	out.save_png(ProjectSettings.globalize_path(DST + file))
	print("ok ", file)
