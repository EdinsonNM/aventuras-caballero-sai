extends Node
## Pone a los guardias con escudo (tools/shield_guards.gd) en los niveles ya guardados,
## sin regenerarlos. Se puede repetir.
##   godot --headless --path . res://tools/add_shield_guards.tscn

const Guards := preload("res://tools/shield_guards.gd")


func _ready() -> void:
	for path in Guards.SPOTS:
		var root: Node = load(path).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
		Guards.build(root, path)
		var ps := PackedScene.new()
		ps.pack(root)
		print("guardado ", path.get_file(), ": ", ResourceSaver.save(ps, path))
		root.free()
	get_tree().quit()
