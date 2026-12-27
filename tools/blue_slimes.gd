extends RefCounted
## Dónde van los slimes azules gigantes de cada nivel. Lo llaman los scripts
## que generan niveles, y add_blue_slimes.tscn para ponerlos en los niveles ya
## guardados. Se puede repetir: primero quita los que hubiera.

const SLIME := preload("res://scenes/enemies/slime_blue.tscn")
const PREFIX := "slime_blue_"

## Pies de cada slime: suelo plano, a más de 380 px de los sitios donde puede
## salir una casa (las casas quitan a los enemigos de su alrededor) y lejos
## de puertas y palancas.
const SPOTS := {
	"res://scenes/levels/level_01.tscn": [
		Vector2(728, 262), Vector2(4568, -458), Vector2(7688, -632), Vector2(12352, -506), Vector2(13680, -298)],
	"res://scenes/levels/level_02.tscn": [
		Vector2(776, -32), Vector2(2120, 0), Vector2(3520, -48), Vector2(5680, -16), Vector2(6616, -16)],
	"res://scenes/levels/level_03.tscn": [
		Vector2(1400, 0), Vector2(2640, -144), Vector2(3704, -64), Vector2(5768, -64)],
	"res://scenes/levels/level_04.tscn": [
		Vector2(2256, -2), Vector2(2968, -2), Vector2(6136, 30), Vector2(6840, 32)],
	"res://scenes/levels/level_05.tscn": [
		Vector2(872, -64), Vector2(3992, -32), Vector2(5000, -144)],
	"res://scenes/levels/level_06.tscn": [Vector2(1080, 0), Vector2(6328, 0)],
}


static func build(root: Node, level: String) -> void:
	var holder := root.get_node("enemigos")
	for e in holder.get_children():
		if e.name.begins_with(PREFIX):
			holder.remove_child(e)
			e.free()
	for p in SPOTS[level]:
		var e: Node2D = SLIME.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		e.name = PREFIX + str(SPOTS[level].find(p) + 1)
		e.position = p
		holder.add_child(e)
		e.owner = root
