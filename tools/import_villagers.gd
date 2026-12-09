extends SceneTree
## Convierte la hoja de aldeanos de ChatGPT (fondo magenta, 5 filas de 4
## cuadros: quieto, paso A, paso B, saludando) en una tira por tipo en
## assets/sprites/village/villager_<tipo>.png. Todos a la misma escala: el
## padre mide ADULT_H píxeles (Sai mide 25).
##   godot --headless --path . -s res://tools/import_villagers.gd -- <hoja.png>

const ADULT_H := 27
const KINDS := ["man", "woman", "girl", "lady", "oldman"]
const DST := "res://assets/sprites/village/"
const SAI := preload("res://tools/import_sai_sheet.gd")


func _initialize() -> void:
	var img := Image.load_from_file(OS.get_cmdline_user_args()[0])
	img.convert(Image.FORMAT_RGBA8)
	var h = SAI.new()
	h._key(img)
	var rows: Array = h._bands(img)
	print("filas: ", rows.map(func(r): return r.size()))
	var max_h := 0
	for r: Rect2i in rows[0]:
		max_h = maxi(max_h, r.size.y)
	var s := float(ADULT_H) / max_h
	for k in KINDS.size():
		var frames := []
		var cw := 0
		var ch := 0
		for r: Rect2i in rows[k].slice(0, 4):
			var f: Image = h._shrink(img.get_region(r), s)
			frames.append(f)
			cw = maxi(cw, f.get_width())
			ch = maxi(ch, f.get_height())
		cw += 2
		var out := Image.create(cw * 4, ch, false, Image.FORMAT_RGBA8)
		for i in frames.size():
			var f: Image = frames[i]
			out.blend_rect(f, Rect2i(Vector2i.ZERO, f.get_size()), Vector2i(i * cw + (cw - f.get_width()) / 2, ch - f.get_height()))
		out.save_png(ProjectSettings.globalize_path(DST + "villager_%s.png" % KINDS[k]))
		print("ok ", KINDS[k], " ", cw, "x", ch)
	quit()
