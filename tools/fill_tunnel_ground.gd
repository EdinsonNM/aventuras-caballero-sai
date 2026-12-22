extends Node
## Rellena con tierra el hueco bajo el túnel secreto de level_01 para que se
## vea subterráneo (antes se veían las colinas del fondo bajo el piso).
##   godot --headless --path . res://tools/fill_tunnel_ground.tscn

const LEVEL := "res://scenes/levels/level_01.tscn"
const DIRT := Vector2i(0, 1)
const DEPTH := 6


func _ready() -> void:
	var root: Node2D = load(LEVEL).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var mid: TileMapLayer = root.get_node("TileMap/mid")
	var t := root.get_node("TunelSecreto")
	var x0: int = t.get("entrance_col") - 3
	var x1: int = t.get("wall_col") + 3
	var g: int = t.get("ground_row")
	var n := 0
	for x in range(x0, x1 + 1):
		# Bajo el suelo de cada columna (puede estar una fila más arriba o abajo).
		var top := g
		for y in range(g - 2, g + 3):
			if mid.get_cell_source_id(Vector2i(x, y)) != -1:
				top = y
				break
		# Bordes en escalera para que no quede un bloque cuadrado colgando.
		var edge := mini(x - x0, x1 - x)
		var depth := mini(DEPTH, 2 + edge)
		for y in range(top + 1, top + 1 + depth):
			if mid.get_cell_source_id(Vector2i(x, y)) == -1:
				mid.set_cell(Vector2i(x, y), 0, DIRT)
				n += 1
	print("celdas de tierra: ", n)
	var ps := PackedScene.new()
	ps.pack(root)
	print("guardado: ", ResourceSaver.save(ps, LEVEL))
	root.free()
	get_tree().quit()
