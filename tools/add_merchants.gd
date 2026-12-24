extends Node
## Pone al comerciante (tools/merchants.gd) en los niveles ya guardados,
## sin regenerarlos. Se puede repetir.
##   godot --headless --path . res://tools/add_merchants.tscn

const Merchants := preload("res://tools/merchants.gd")


func _ready() -> void:
	for path in Merchants.SPOTS:
		var root: Node = load(path).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
		Merchants.build(root, path)
		var ps := PackedScene.new()
		ps.pack(root)
		print("guardado ", path.get_file(), ": ", ResourceSaver.save(ps, path))
		root.free()
	get_tree().quit()
