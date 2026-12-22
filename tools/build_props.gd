extends SceneTree
## Genera las escenas de objetos rompibles y explosivos en scenes/props/.
##   godot --headless --path . -s res://tools/build_props.gd

const DIR := "res://scenes/props/"


func _initialize() -> void:
	_save("crate", _build("res://scripts/props/breakable.gd", "res://assets/sprites/props/crate.png", 2,
		Vector2(16, 16), {"hp": 1, "stompable": true, "debris_color": Color(0.62, 0.38, 0.18)}))
	_save("stone_block", _build("res://scripts/props/breakable.gd", "res://assets/sprites/props/stone.png", 1,
		Vector2(16, 16), {"hp": 3, "stompable": false, "debris_color": Color(0.55, 0.55, 0.58)}))
	_save("barrel", _build("res://scripts/props/barrel.gd", "res://assets/sprites/props/barrel.png", 2,
		Vector2(14, 18), {}))
	quit()


func _build(script: String, tex: String, frames: int, size: Vector2, props: Dictionary) -> StaticBody2D:
	var root := StaticBody2D.new()
	root.set_script(load(script))
	for k in props:
		root.set(k, props[k])
	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	spr.texture = load(tex)
	spr.hframes = frames
	spr.offset = Vector2(0, -12)
	root.add_child(spr)
	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = Vector2(0, -size.y / 2)
	root.add_child(cs)
	spr.owner = root
	cs.owner = root
	return root


func _save(file: String, root: Node) -> void:
	root.name = file
	var ps := PackedScene.new()
	ps.pack(root)
	print(file, ": ", ResourceSaver.save(ps, DIR + file + ".tscn"))
	root.free()
