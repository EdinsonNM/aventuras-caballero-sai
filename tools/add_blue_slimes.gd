extends Node
## Pone los slimes azules (tools/blue_slimes.gd) en los niveles ya guardados,
## sin regenerarlos. Se puede repetir.
##   godot --headless --path . res://tools/add_blue_slimes.tscn

const Slimes := preload("res://tools/blue_slimes.gd")


func _ready() -> void:
	for path in Slimes.SPOTS:
		var root: Node = load(path).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
		Slimes.build(root, path)
		var ps := PackedScene.new()
		ps.pack(root)
		print("guardado ", path.get_file(), ": ", ResourceSaver.save(ps, path))
		root.free()
	get_tree().quit()
