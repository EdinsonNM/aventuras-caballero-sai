extends SceneTree
## Depuración: dibuja las celdas de "mid" alrededor de puntos (x,y) del mundo
## en un PNG (sólido = gris, punto = rojo, rejilla cada 5 celdas).
##   godot --headless --path . -s res://tools/dump_area.gd -- /salida x,y x,y ...
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var root: Node2D = load("res://scenes/levels/level_01.tscn").instantiate()
	var tm: Node2D = root.get_node("TileMap")
	var mid: TileMapLayer = tm.get_node("mid")
	const R := Vector2i(30, 24)
	const PX := 12
	for i in range(1, a.size()):
		var p := Vector2(float(a[i].split(",")[0]), float(a[i].split(",")[1]))
		var c := Vector2i(floori((p.x - tm.position.x) / 16), floori((p.y - tm.position.y) / 16))
		print(p, " celda ", c, " origen de la imagen ", c - R)
		var img := Image.create(R.x * 2 * PX, R.y * 2 * PX, false, Image.FORMAT_RGB8)
		img.fill(Color(0.85, 0.92, 1))
		for y in R.y * 2:
			for x in R.x * 2:
				var cell := c - R + Vector2i(x, y)
				var td := mid.get_cell_tile_data(cell)
				var col := Color(0.85, 0.92, 1) if (cell.x % 5 and cell.y % 5) else Color(0.75, 0.82, 0.92)
				if td != null:
					col = Color(0.25, 0.25, 0.3) if td.get_collision_polygons_count(0) > 0 else Color(0.5, 0.8, 0.9)
				if cell == c:
					col = Color.RED
				img.fill_rect(Rect2i(x * PX, y * PX, PX - 1, PX - 1), col)
		img.save_png("%s_%d.png" % [a[0], i])
	root.free()
	quit()
