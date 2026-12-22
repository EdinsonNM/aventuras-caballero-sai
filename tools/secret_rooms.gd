extends RefCounted
## Excava los cuartos secretos (dos por nivel desde el 2) en el terreno ya
## pintado. Lo llaman los build_level_* al generar un nivel, y
## add_secret_rooms.tscn para ponerlos en los niveles ya guardados. Se puede
## repetir: primero devuelve el terreno a como estaba.

const COIN := preload("res://scenes/coin.tscn")
const POTION := preload("res://scenes/health_potion.tscn")
const SHIELD := preload("res://scenes/shield_potion.tscn")
const FLOOR := Vector2i(0, 0)
const STEP := Vector2i(8, 0)

## Celdas en rectángulos [x0, y0, x1, y1], ambos extremos incluidos.
## "entry": bloques rompibles. "open": hueco. "step": escalón para salir.
## "coins": [x0, x1, fila]. "potions"/"shields": celdas [x, fila].
const ROOMS := {
	"res://scenes/levels/level_02.tscn": [
		# Corazón del bosque: en la pared del escalón, tras el Checkpoint1.
		{"name": "CuartoBosque", "entry": [191, -2, 191, -1], "open": [[192, -2, 193, -1], [194, -2, 204, 1]],
			"coins": [195, 202, 1], "potions": [[203, 1]], "shields": [], "debris": Color("4a3a44")},
		# Final del pantano: bajo el suelo, pasado el Checkpoint3.
		{"name": "CuartoPantano", "entry": [441, -1, 442, -1], "in_floor": true,
			"open": [[441, 0, 442, 0], [431, 1, 442, 3]], "step": [442, 2, 442, 3],
			"coins": [433, 440, 3], "potions": [], "shields": [[432, 3]], "debris": Color("4a4a34")},
	],
	"res://scenes/levels/level_03.tscn": [
		# Galerías: en la base de la pared alta, junto al primer géiser.
		{"name": "CuartoGeiser", "entry": [161, -4, 161, -3], "open": [[162, -4, 163, -3], [164, -5, 175, -3]],
			"coins": [165, 173, -3], "potions": [], "shields": [[174, -3]], "debris": Color("5a4470")},
		# Caverna oscura: bajo el suelo, pasada la Puerta2.
		{"name": "CuartoCaverna", "entry": [401, -4, 402, -4], "in_floor": true,
			"open": [[401, -3, 402, -3], [401, -2, 409, 0]], "step": [401, -1, 401, 0],
			"coins": [403, 407, 0], "potions": [[408, 0], [409, 0]], "shields": [], "debris": Color("5a4470")},
	],
	"res://scenes/levels/level_04.tscn": [
		# Murallas: en el segundo escalón, antes del adarve.
		{"name": "CuartoMuralla", "entry": [64, -5, 64, -4], "open": [[65, -5, 66, -4], [67, -5, 77, -2]],
			"coins": [68, 75, -2], "potions": [[76, -2]], "shields": [], "debris": Color("4c4858")},
		# Torre: a media subida, en la pared derecha del pozo.
		{"name": "CuartoTorre", "entry": [223, -15, 223, -14], "open": [[224, -15, 225, -14], [226, -16, 235, -14]],
			"coins": [226, 232, -14], "potions": [[233, -14]], "shields": [[234, -14]], "hp": 1, "debris": Color("4c4858")},
	],
}


static func build(root: Node2D, level: String) -> void:
	var mid: TileMapLayer = root.get_node("TileMap/mid")
	var deco: TileMapLayer = root.get_node("TileMap/deco")
	var old := root.get_node_or_null("CuartosSecretos")
	if old:
		_restore(old, mid)
		root.remove_child(old)
		old.free()
	var holder := Node2D.new()
	holder.name = "CuartosSecretos"
	_add(root, root, holder)
	for r in ROOMS.get(level, []):
		_room(root, holder, mid, deco, r)


static func _cells(rects: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r in rects:
		for y in range(r[1], r[3] + 1):
			for x in range(r[0], r[2] + 1):
				if not out.has(Vector2i(x, y)):
					out.append(Vector2i(x, y))
	return out


static func _restore(old: Node, mid: TileMapLayer) -> void:
	for room in old.get_children():
		var cover: TileMapLayer = room.get_node("Tapa")
		for c in cover.get_used_cells():
			mid.set_cell(c, 0, cover.get_cell_atlas_coords(c))
		for b in room.get_node("Entrada").get_children():
			mid.set_cell(mid.local_to_map(b.position + Vector2(0, -8)), 0, b.tile)


static func _layer(ts: TileSet, node_name: String, z: int) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = node_name
	l.tile_set = ts
	l.collision_enabled = false
	l.z_index = z
	return l


static func _room(root: Node, holder: Node, mid: TileMapLayer, deco: TileMapLayer, r: Dictionary) -> void:
	var room := Node2D.new()
	room.name = r.name
	room.set_script(load("res://scripts/props/secret_room.gd"))
	_add(root, holder, room)
	var back := _layer(mid.tile_set, "Fondo", 0)
	back.modulate = Color(0.36, 0.32, 0.4)
	_add(root, room, back)
	var entrance := Node2D.new()
	entrance.name = "Entrada"
	_add(root, room, entrance)
	var content := Node2D.new()
	content.name = "Contenido"
	_add(root, room, content)
	var cover := _layer(mid.tile_set, "Tapa", 4)
	_add(root, room, cover)

	var entry := _cells([r.entry])
	var step := _cells([r.step]) if r.has("step") else ([] as Array[Vector2i])
	var hollow := _cells(r.open)
	var changed := hollow.duplicate()
	# Suelo del cuarto: la fila maciza justo debajo del hueco.
	for c in hollow + entry:
		var below: Vector2i = c + Vector2i.DOWN
		if not hollow.has(below) and not entry.has(below) and not changed.has(below):
			changed.append(below)
	for c in changed + entry:
		assert(mid.get_cell_source_id(c) == 0, "%s: %s no es terreno" % [r.name, c])
	for c in changed:
		cover.set_cell(c, 0, mid.get_cell_atlas_coords(c))
	var atlas: Texture2D = (mid.tile_set.get_source(0) as TileSetAtlasSource).texture
	var in_floor: bool = r.get("in_floor", false)
	for c in entry:
		var tile := mid.get_cell_atlas_coords(c)
		var b := StaticBody2D.new()
		b.name = "Bloque%d" % (entrance.get_child_count() + 1)
		b.set_script(load("res://scripts/props/secret_block.gd"))
		b.position = Vector2(c.x * 16.0 + 8.0, (c.y + 1) * 16.0)
		b.set("atlas", atlas)
		b.set("tile", tile)
		b.set("top_inset", 2.0 if tile == FLOOR else 0.0)
		b.set("in_floor", in_floor)
		b.set("hp", r.get("hp", 2))
		b.set("stompable", false)
		b.set("debris_color", r.debris)
		_add(root, entrance, b)
		if in_floor:
			deco.erase_cell(c + Vector2i.UP)
	for c in hollow + entry:
		back.set_cell(c, 0, Vector2i(12, 0) if (c.x * 3 + c.y * 5) % 7 else Vector2i(13, 0))
		mid.erase_cell(c)
	for c in changed:
		if not hollow.has(c):
			mid.set_cell(c, 0, FLOOR)
	for c in step:
		mid.set_cell(c, 0, STEP if not step.has(c + Vector2i.UP) else Vector2i(8, 1))

	for x in range(r.coins[0], r.coins[1] + 1):
		for k in 2:
			if k == 1 and x % 2:
				continue
			_item(root, content, COIN, "Moneda", Vector2(x * 16.0 + 8.0, (r.coins[2] + 1) * 16.0 - 8.0 - k * 14.0))
	for p in r.potions:
		_item(root, content, POTION, "Pocion", Vector2(p[0] * 16.0 + 8.0, (p[1] + 1) * 16.0 + 2.0))
	for p in r.shields:
		_item(root, content, SHIELD, "Escudo", Vector2(p[0] * 16.0 + 8.0, (p[1] + 1) * 16.0 + 2.0))


static func _item(root: Node, parent: Node, scene: PackedScene, prefix: String, pos: Vector2) -> void:
	var n: Node2D = scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	n.name = "%s%d" % [prefix, parent.get_child_count() + 1]
	n.position = pos
	_add(root, parent, n)


static func _add(root: Node, parent: Node, n: Node) -> void:
	parent.add_child(n)
	n.owner = root
