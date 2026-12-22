extends Node
## Depuración: captura el nivel con Sai en varios puntos.
##   godot --path . --resolution 1280x720 res://tools/peek_level.tscn -- <nivel.tscn> <salida> x,y x,y ...
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	for i in GameManager.LEVELS.size():
		if GameManager.LEVELS[i].scene == a[0]:
			GameManager.current_level = i
	var level: Node2D = load(a[0]).instantiate()
	add_child(level)
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.queue_free()
	var sai: CharacterBody2D = level.get_node("sai")
	var zf := float(OS.get_environment("ZOOM")) if OS.get_environment("ZOOM") != "" else 1.0
	for c in sai.find_children("*", "Camera2D", true, false):
		c.zoom *= zf
		c.position_smoothing_enabled = false
	for i in range(2, a.size()):
		var p := Vector2(float(a[i].split(",")[0]), float(a[i].split(",")[1]))
		sai.global_position = p
		sai.velocity = Vector2.ZERO
		await get_tree().create_timer(1.2).timeout
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s_%d.png" % [a[1], i - 1])
		print("captura ", i - 1, " sai en ", sai.global_position)
	get_tree().quit()
