extends SceneTree
## Arregla los sitios del nivel 1 donde no se podía avanzar (los encuentra
## tools/tests/walk_level_test). Ascensores donde hay una pared muy alta y
## techos quitados donde el paso era más bajo que Sai.
##   godot --headless --path . -s res://tools/fix_level_path.gd

const LEVEL := "res://scenes/levels/level_01.tscn"
const PLATFORM := "res://scenes/props/moving_platform.tscn"
## Ascensores: x del centro, suelo de abajo y y de llegada arriba (mundo).
const ELEVATORS := [
	{"x": 1806.0, "bottom": 232.0, "top": -136.0, "clear_left": 26.0, "clear_right": 16.0},
	{"x": 6790.0, "bottom": -150.0, "top": -712.0, "clear_left": 22.0, "clear_right": 9.0},
]
## Techos a quitar: rectángulos en el mundo.
const CEILINGS := [
	Rect2(13440, -300, 140, 60),
]

var mid: TileMapLayer
var origin := Vector2.ZERO


func _initialize() -> void:
	var root: Node2D = load(LEVEL).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var tm: Node2D = root.get_node("TileMap")
	origin = tm.position
	mid = tm.get_node("mid")
	var old := root.get_node_or_null("Ascensores")
	if old:
		old.free()
	var holder := Node2D.new()
	holder.name = "Ascensores"
	root.add_child(holder)
	holder.owner = root
	var scene: PackedScene = load(PLATFORM)
	for i in ELEVATORS.size():
		var e: Dictionary = ELEVATORS[i]
		# Hueco libre para la plataforma y Sai encima.
		_clear(Rect2(e.x - e.clear_left, e.top - 36, e.clear_left + e.clear_right, e.bottom - e.top + 30))
		var p: Node2D = scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		p.name = "Ascensor%d" % (i + 1)
		p.position = Vector2(e.x, e.bottom + 4)
		p.set("travel", Vector2(0, e.top - e.bottom))
		holder.add_child(p)
		p.owner = root
	for r in CEILINGS:
		_clear(r)
	var ps := PackedScene.new()
	ps.pack(root)
	print("guardado: ", ResourceSaver.save(ps, LEVEL))
	root.free()
	quit()


func _clear(r: Rect2) -> void:
	var c0 := Vector2i(floori((r.position.x - origin.x) / 16), floori((r.position.y - origin.y) / 16))
	var c1 := Vector2i(floori((r.end.x - origin.x) / 16), floori((r.end.y - origin.y) / 16))
	var n := 0
	for y in range(c0.y, c1.y + 1):
		for x in range(c0.x, c1.x + 1):
			if mid.get_cell_source_id(Vector2i(x, y)) != -1:
				mid.erase_cell(Vector2i(x, y))
				n += 1
	print("celdas quitadas en ", r, ": ", n)
