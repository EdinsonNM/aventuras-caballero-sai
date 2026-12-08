extends Node
## Depuración: captura el nivel alrededor de puntos (x,y), con Sai ahí.
##   godot --path . --resolution 1200x800 res://tools/tests/view_spot.tscn -- /salida x,y x,y ...
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var level: Node2D = load("res://scenes/levels/level_01.tscn").instantiate()
	add_child(level)
	level.get_node("killZone").queue_free()
	var sai: Node2D = level.get_node("sai")
	var cam: Camera2D = sai.get_node("Camera2D")
	cam.zoom = Vector2(1.5, 1.5)
	cam.position_smoothing_enabled = false
	cam.limit_top = -100000
	cam.limit_bottom = 100000
	for i in range(1, a.size()):
		var p := Vector2(float(a[i].split(",")[0]), float(a[i].split(",")[1]))
		sai.global_position = p
		sai.set_physics_process(false)
		cam.reset_smoothing()
		cam.force_update_scroll()
		await get_tree().create_timer(0.3).timeout
		print(p, " -> ", cam.get_screen_center_position())
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], i])
	get_tree().quit()
