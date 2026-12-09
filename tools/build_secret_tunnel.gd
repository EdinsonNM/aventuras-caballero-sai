extends Node
## Construye en level_01 la colina de piedra con el túnel secreto (zona del
## atardecer): entrada de piedra agrietada, monedas y poción dentro, palanca
## al fondo y el nodo "TunelSecreto" que controla el derrumbe. Lo que había
## en ese tramo de suelo (enemigos, monedas, cajas) sube al techo de la colina.
##   godot --headless --path . res://tools/build_secret_tunnel.tscn

const LEVEL := "res://scenes/levels/level_01.tscn"
const X0 := 340  # columna de la entrada
const X1 := 373  # pared del fondo
const G := -26  # fila del suelo
const TOP := Vector2i(8, 0)
const ROCK := Vector2i(8, 1)
const STONE := preload("res://scenes/props/stone_block.tscn")
const LEVER := preload("res://scenes/props/lever.tscn")
const COIN := preload("res://scenes/coin.tscn")
const POTION := preload("res://scenes/health_potion.tscn")


func _ready() -> void:
	var root: Node2D = load(LEVEL).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var tm: Node2D = root.get_node("TileMap")
	var mid: TileMapLayer = tm.get_node("mid")
	var o := tm.position
	var floor_y := o.y + G * 16 + 2.0
	var roof_top := o.y + (G - 4) * 16
	var left := o.x + X0 * 16
	var right := o.x + (X1 + 1) * 16

	# Colina: techo de 1 fila, hueco de 3 filas, pared al fondo.
	for x in range(X0, X1 + 1):
		for y in range(G - 8, G):
			mid.erase_cell(Vector2i(x, y))
		mid.set_cell(Vector2i(x, G - 4), 0, TOP)
	for y in range(G - 3, G):
		mid.set_cell(Vector2i(X1, y), 0, ROCK)

	# Lo que estaba en ese tramo sube al techo.
	var moved := 0
	for holder in ["enemigos", "coins", "Objetos", "Pociones"]:
		var h := root.get_node_or_null(holder)
		if h == null:
			continue
		for n in h.get_children():
			if n is Node2D and n.position.x > left - 12 and n.position.x < right + 12 \
					and n.position.y > roof_top - 24 and n.position.y < floor_y + 24:
				n.position.y -= floor_y - roof_top
				moved += 1
	print("movidos al techo: ", moved)

	var old := root.get_node_or_null("TunelSecreto")
	if old:
		old.free()
	var t := Node2D.new()
	t.name = "TunelSecreto"
	t.set_script(load("res://scripts/props/secret_tunnel.gd"))
	t.set("entrance_col", X0)
	t.set("wall_col", X1)
	t.set("ground_row", G)
	root.add_child(t)
	t.owner = root
	root.move_child(t, root.get_node("TileMap").get_index())

	# Fondo oscuro de la cueva.
	var bg := Polygon2D.new()
	bg.name = "Fondo"
	var top_y := o.y + (G - 3) * 16
	bg.polygon = PackedVector2Array([Vector2(left, top_y), Vector2(right - 16, top_y), Vector2(right - 16, floor_y + 6), Vector2(left, floor_y + 6)])
	bg.color = Color(0.16, 0.12, 0.13)
	bg.z_index = -1
	t.add_child(bg)
	bg.owner = root

	var entrance := Node2D.new()
	entrance.name = "Entrada"
	t.add_child(entrance)
	entrance.owner = root
	for i in 3:
		var s: Node2D = STONE.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		s.name = "Piedra%d" % (i + 1)
		s.position = Vector2(left + 8, floor_y - i * 16)
		s.set("drop", "coin" if i == 0 else "")
		entrance.add_child(s)
		s.owner = root

	var content := Node2D.new()
	content.name = "Contenido"
	t.add_child(content)
	content.owner = root
	var k := 0
	for x in range(X0 + 3, X1 - 3, 3):
		var c: Node2D = COIN.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		k += 1
		c.name = "Moneda%d" % k
		c.position = Vector2(o.x + x * 16 + 8, floor_y - 10 - (8 if k % 2 == 0 else 0))
		content.add_child(c)
		c.owner = root
	var p: Node2D = POTION.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	p.name = "Pocion"
	p.position = Vector2(o.x + ((X0 + X1) / 2) * 16 + 16, floor_y)
	content.add_child(p)
	p.owner = root
	var lever: Node2D = LEVER.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	lever.name = "Palanca"
	lever.position = Vector2(o.x + (X1 - 2) * 16 + 8, floor_y)
	content.add_child(lever)
	lever.owner = root

	var ps := PackedScene.new()
	ps.pack(root)
	print("guardado: ", ResourceSaver.save(ps, LEVEL), "  túnel x ", left, "..", right, " suelo ", floor_y)
	root.free()
	get_tree().quit()
