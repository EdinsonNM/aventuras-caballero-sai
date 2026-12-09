extends SceneTree
## Reduce las ilustraciones de historia (generadas con ChatGPT) a 960x540.
## Uso: godot --headless -s tools/import_story_images.gd -- <entrada.png> <salida.png> ...
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in range(0, a.size(), 2):
		var img := Image.load_from_file(a[i])
		img.convert(Image.FORMAT_RGB8)
		# Recorta a 16:9 exacto y reduce en dos pasos.
		var h := int(img.get_width() * 9.0 / 16.0)
		if h < img.get_height():
			img = img.get_region(Rect2i(0, (img.get_height() - h) / 2, img.get_width(), h))
		img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
		img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		img.save_png(a[i + 1])
		print("ok ", a[i + 1])
	quit()
