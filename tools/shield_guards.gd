extends RefCounted
## Dónde van los guardias con escudo de cada nivel. Lo llaman los scripts que
## generan niveles, y add_shield_guards.tscn para ponerlos en los niveles ya
## guardados. Se puede repetir: primero quita los que hubiera.

const GUARD := preload("res://scenes/enemies/shield_guard.tscn")
const PREFIX := "shield_guard_"

## Pies de cada guardia: suelo plano y con techo libre, para poder saltarlo o
## cruzarlo con dash, y lejos de donde puede salir una casa (las casas quitan a
## los enemigos de su alrededor).
const SPOTS := {
	"res://scenes/levels/level_01.tscn": [Vector2(208, 248), Vector2(5896, -472), Vector2(9568, -456)],
	"res://scenes/levels/level_02.tscn": [Vector2(440, 1), Vector2(3120, -46), Vector2(7096, -14)],
	"res://scenes/levels/level_03.tscn": [Vector2(6304, -62), Vector2(7688, -62)],
	"res://scenes/levels/level_04.tscn": [Vector2(2568, 0), Vector2(4424, 32), Vector2(6696, 33)],
	"res://scenes/levels/level_05.tscn": [Vector2(1384, 0), Vector2(4680, -144)],
	"res://scenes/levels/level_06.tscn": [Vector2(4008, 0), Vector2(6200, 0)],
	"res://scenes/levels/level_07.tscn": [Vector2(2680, -70), Vector2(4834, -60)],
}


static func build(root: Node, level: String) -> void:
	var holder := root.get_node("enemigos")
	for e in holder.get_children():
		if e.name.begins_with(PREFIX):
			holder.remove_child(e)
			e.free()
	for i in SPOTS[level].size():
		var e: Node2D = GUARD.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		e.name = PREFIX + str(i + 1)
		e.position = SPOTS[level][i]
		holder.add_child(e)
		e.owner = root
