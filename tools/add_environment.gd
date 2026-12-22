extends SceneTree
## Añade el controlador de ambiente (nodo "Ambiente") a level_01.
##   godot --headless --path . -s res://tools/add_environment.gd

const LEVEL := "res://scenes/levels/level_01.tscn"


func _initialize() -> void:
	var root: Node2D = load(LEVEL).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var old := root.get_node_or_null("Ambiente")
	if old:
		old.free()
	var env := Node.new()
	env.name = "Ambiente"
	env.set_script(load("res://scripts/environment_controller.gd"))
	root.add_child(env)
	env.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	print("guardado: ", ResourceSaver.save(ps, LEVEL))
	root.free()
	quit()
