extends RefCounted
## Dónde está el comerciante en cada nivel. Lo llaman los scripts que generan
## niveles, y add_merchants.tscn para ponerlo en los niveles ya guardados. Se
## puede repetir: primero quita el que hubiera.

const MERCHANT := preload("res://scenes/merchant.tscn")
const NAME := "Comerciante"

## Pies del comerciante: suelo plano y sin enemigos al lado. El nivel 1 es muy
## largo y tiene varios caminos, así que tiene tres puestos: junto al castillo
## (se ve al empezar), tras las monedas del camino alto y en el checkpoint 1,
## donde se juntan los caminos.
const SPOTS := {
	"res://scenes/levels/level_01.tscn": [Vector2(-312, 42), Vector2(1264, -168), Vector2(3300, -520)],
	"res://scenes/levels/level_02.tscn": [Vector2(2480, 2)],
	"res://scenes/levels/level_03.tscn": [Vector2(1148, 2)],
	"res://scenes/levels/level_04.tscn": [Vector2(1104, -94)],
	"res://scenes/levels/level_05.tscn": [Vector2(1896, 0)],
	"res://scenes/levels/level_06.tscn": [Vector2(3720, 0)],
	"res://scenes/levels/level_07.tscn": [Vector2(1688, -70)],
}


static func build(root: Node, level: String) -> void:
	for c in root.get_children():
		if c.name.begins_with(NAME):
			root.remove_child(c)
			c.free()
	for i in SPOTS[level].size():
		var m: Node2D = MERCHANT.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		m.name = NAME + str(i + 1)
		m.position = SPOTS[level][i]
		root.add_child(m)
		m.owner = root
