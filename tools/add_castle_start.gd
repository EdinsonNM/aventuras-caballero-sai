extends Node
## Inicio del nivel 1: el castillo de Lumen a la izquierda, un foso con agua
## y un puente de troncos. Sai sale por la puerta del castillo.
##   godot --headless --path . res://tools/add_castle_start.tscn

const LEVEL := "res://scenes/levels/level_01.tscn"
const CASTLE_TEX := "res://assets/sprites/castle.png"
const GRASS := Vector2i(0, 0)
const DIRT := Vector2i(0, 1)
const BRIDGE_L := Vector2i(9, 0)
const BRIDGE_M := Vector2i(10, 0)
const BRIDGE_R := Vector2i(11, 0)
const WATER_TOP := Vector2i(4, 9)

## Celdas (x) del terreno nuevo. El suelo original empieza en x = -4.
const CASTLE_X0 := -36
const CASTLE_X1 := -13
const BRIDGE_X0 := -12
const BRIDGE_X1 := -5
const GROUND_Y := 2


func _ready() -> void:
	var root: Node2D = load(LEVEL).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var tilemap: Node2D = root.get_node("TileMap")
	var mid: TileMapLayer = tilemap.get_node("mid")
	var origin := tilemap.position

	# Explanada del castillo (limpia bloques sueltos encima).
	for x in range(CASTLE_X0, BRIDGE_X1 + 1):
		for y in range(GROUND_Y - 12, GROUND_Y):
			mid.erase_cell(Vector2i(x, y))
	for x in range(CASTLE_X0, CASTLE_X1 + 1):
		mid.set_cell(Vector2i(x, GROUND_Y), 0, GRASS)
		for y in range(GROUND_Y + 1, GROUND_Y + 5):
			mid.set_cell(Vector2i(x, y), 0, DIRT)
	# Foso: fondo de tierra poco profundo (se puede salir saltando) y agua.
	for x in range(BRIDGE_X0, BRIDGE_X1 + 1):
		mid.set_cell(Vector2i(x, GROUND_Y + 2), 0, GRASS)
		mid.set_cell(Vector2i(x, GROUND_Y + 3), 0, DIRT)
		mid.set_cell(Vector2i(x, GROUND_Y + 4), 0, DIRT)
		mid.set_cell(Vector2i(x, GROUND_Y + 1), 0, WATER_TOP)
		mid.erase_cell(Vector2i(x, GROUND_Y))
	# Orilla derecha.
	for y in range(GROUND_Y + 3, GROUND_Y + 5):
		mid.set_cell(Vector2i(BRIDGE_X1 + 1, y), 0, DIRT)
	# Puente de troncos.
	for x in range(BRIDGE_X0, BRIDGE_X1 + 1):
		var a := BRIDGE_M
		if x == BRIDGE_X0:
			a = BRIDGE_L
		elif x == BRIDGE_X1:
			a = BRIDGE_R
		mid.set_cell(Vector2i(x, GROUND_Y), 0, a)

	var ground_top := origin.y + GROUND_Y * 16 + 2.0
	var castle_left := origin.x + CASTLE_X0 * 16
	var castle_cx := origin.x + (CASTLE_X0 + 9) * 16

	# Castillo (sprite generado con ChatGPT) detrás de Sai.
	var old := root.get_node_or_null("Castillo")
	if old:
		old.free()
	var castle := Sprite2D.new()
	castle.name = "Castillo"
	castle.texture = load(CASTLE_TEX)
	castle.centered = true
	castle.offset = Vector2(0, -castle.texture.get_height() / 2.0)
	castle.position = Vector2(castle_cx, ground_top + 1)
	castle.z_index = -1
	root.add_child(castle)
	castle.owner = root
	root.move_child(castle, root.get_node("TileMap").get_index())

	# Muro invisible detrás del castillo.
	var wall := root.get_node_or_null("MuroCastillo")
	if wall:
		wall.free()
	var body := StaticBody2D.new()
	body.name = "MuroCastillo"
	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var seg := SegmentShape2D.new()
	seg.a = Vector2(castle_left + 8, ground_top - 400)
	seg.b = Vector2(castle_left + 8, ground_top + 40)
	cs.shape = seg
	body.add_child(cs)
	root.add_child(body)
	body.owner = root
	cs.owner = root

	# Sai sale por la puerta del castillo.
	(root.get_node("sai") as Node2D).position = Vector2(castle_cx, ground_top - 8)
	var cam: Camera2D = root.get_node("sai/Camera2D")
	cam.limit_left = int(castle_left)

	# La música ahora es global (GameManager): fuera el reproductor del nivel.
	var music := root.get_node_or_null("Music")
	if music:
		music.free()

	var ps := PackedScene.new()
	ps.pack(root)
	print("guardado: ", ResourceSaver.save(ps, LEVEL))
	root.free()
	get_tree().quit()
