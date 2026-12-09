extends Node
## Captura una escena tras un momento.
##   godot --path . --resolution 3000x1800 res://tools/tests/screenshot.tscn -- res://escena.tscn /ruta/salida.png
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	add_child(load(a[0]).instantiate())
	await get_tree().create_timer(1.5).timeout
	get_viewport().get_texture().get_image().save_png(a[1])
	get_tree().quit()
