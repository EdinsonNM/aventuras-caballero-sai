extends Node
## Abre una historia y guarda capturas de sus páginas.
##   godot --path . res://tools/tests/story_preview.tscn -- intro /ruta/salida
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GameManager._story_key = a[0] if a.size() > 0 else "intro"
	GameManager._after_story = "res://scenes/ui/title.tscn"
	var story: Control = load("res://scenes/ui/story.tscn").instantiate()
	add_child(story)
	var out := a[1] if a.size() > 1 else ""
	for i in story.pages.size():
		await get_tree().create_timer(0.2).timeout
		story.tween.kill()
		story._set_image(story.pages[i].get("image", ""))
		story.image_rect.modulate.a = 1.0
		story.text_label.visible_ratio = 1.0
		await get_tree().process_frame
		await get_tree().process_frame
		if out != "":
			get_viewport().get_texture().get_image().save_png("%s_%d.png" % [out, i])
		story.index = i + 1
		if i + 1 < story.pages.size():
			story._show_page()
	get_tree().quit()
