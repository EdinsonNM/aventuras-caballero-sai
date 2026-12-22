extends Node
## Nivel 1 sin doble salto (se gana con el fragmento 3): añade escalones donde
## una subida pedía más de 2 bloques y baja el ascensor 2 hasta donde se
## alcanza con un salto simple.
##   godot --headless --path . res://tools/fix_level_01_single_jump.tscn

const LEVEL := "res://scenes/levels/level_01.tscn"
## [celda nueva, celda vecina cuyo bloque se copia]
const STEPS := [
	# Techo del túnel secreto: escalón flotante entre la repisa y el techo.
	[Vector2i(337, -28), Vector2i(340, -30)],
	[Vector2i(338, -28), Vector2i(340, -30)],
	# Ascensor 2: escalón para subir al muro y de ahí al ascensor.
	[Vector2i(423, -6), Vector2i(424, -6)],
	# Muro de piedra del atardecer: escalera de 1 en 1.
	[Vector2i(805, -32), Vector2i(806, -32)],
	[Vector2i(805, -33), Vector2i(806, -32)],
	[Vector2i(806, -33), Vector2i(806, -32)],
	[Vector2i(806, -34), Vector2i(806, -32)],
	# Noche: escalón junto al muro de la repisa alta.
	[Vector2i(849, -16), Vector2i(850, -16)],
	[Vector2i(849, -17), Vector2i(850, -17)],
]


func _ready() -> void:
	var root: Node2D = load(LEVEL).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var mid: TileMapLayer = root.get_node("TileMap/mid")
	var added := 0
	for s in STEPS:
		var c: Vector2i = s[0]
		if mid.get_cell_source_id(c) != -1:
			continue
		var src: Vector2i = s[1]
		mid.set_cell(c, mid.get_cell_source_id(src), mid.get_cell_atlas_coords(src), mid.get_cell_alternative_tile(src))
		added += 1
	# Ascensor 2: antes esperaba 4,5 bloques sobre el suelo.
	var el: Node2D = root.get_node("Ascensores/Ascensor2")
	if el.position.y < -140.0:
		var top: float = el.position.y + el.travel.y
		el.position.y = -128.0
		el.travel.y = top - el.position.y
	var ps := PackedScene.new()
	ps.pack(root)
	print("guardado: ", ResourceSaver.save(ps, LEVEL), "  bloques nuevos: ", added, "  ascensor2 ", el.position, " ", el.travel)
	get_tree().quit()
