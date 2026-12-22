extends Node
## Pone los cuartos secretos (tools/secret_rooms.gd) en los niveles ya
## guardados, sin regenerarlos. Se puede repetir.
##   godot --headless --path . res://tools/add_secret_rooms.tscn

const Rooms := preload("res://tools/secret_rooms.gd")


func _ready() -> void:
	for path in Rooms.ROOMS:
		var root: Node2D = load(path).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
		Rooms.build(root, path)
		var ps := PackedScene.new()
		ps.pack(root)
		print("guardado ", path.get_file(), ": ", ResourceSaver.save(ps, path))
		root.free()
	get_tree().quit()
