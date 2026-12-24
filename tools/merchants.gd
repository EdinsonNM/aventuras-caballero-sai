extends RefCounted
## Dónde está el comerciante en cada nivel. Lo llaman los scripts que generan
## niveles, y add_merchants.tscn para ponerlo en los niveles ya guardados. Se
## puede repetir: primero quita el que hubiera.

const MERCHANT := preload("res://scenes/merchant.tscn")
const NAME := "Comerciante"

## Pies del comerciante: suelo plano, sin enemigos al lado y después de las
## primeras monedas del nivel.
const SPOTS := {
	"res://scenes/levels/level_01.tscn": Vector2(1264, -168),
	"res://scenes/levels/level_02.tscn": Vector2(2480, 2),
	"res://scenes/levels/level_03.tscn": Vector2(1148, 2),
	"res://scenes/levels/level_04.tscn": Vector2(1104, -94),
}


static func build(root: Node, level: String) -> void:
	var old := root.get_node_or_null(NAME)
	if old:
		root.remove_child(old)
		old.free()
	var m: Node2D = MERCHANT.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	m.name = NAME
	m.position = SPOTS[level]
	root.add_child(m)
	m.owner = root
