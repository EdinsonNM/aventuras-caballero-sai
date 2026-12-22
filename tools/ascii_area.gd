extends SceneTree
## Depuración: imprime en texto las celdas de "mid" de un nivel.
##   godot --headless --path . -s res://tools/ascii_area.gd -- <nivel.tscn> x0 y0 x1 y1
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var root: Node2D = load(a[0]).instantiate()
	var tm: Node2D = root.get_node("TileMap")
	var mid: TileMapLayer = tm.get_node("mid")
	print("origen ", tm.position)
	var x0 := int(a[1]); var y0 := int(a[2]); var x1 := int(a[3]); var y1 := int(a[4])
	var hdr := "      "
	for x in range(x0, x1 + 1):
		hdr += str(absi(x) % 10)
	print(hdr)
	for y in range(y0, y1 + 1):
		var line := "%5d " % y
		for x in range(x0, x1 + 1):
			var td := mid.get_cell_tile_data(Vector2i(x, y))
			line += "." if td == null else ("#" if td.get_collision_polygons_count(0) > 0 else "~")
		print(line)
	root.free()
	quit()
