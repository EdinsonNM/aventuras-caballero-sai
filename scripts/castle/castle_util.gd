extends RefCounted
## Ayudas de los objetos del castillo: sonido de un solo uso y luz.

const U := preload("res://scripts/props/cave_util.gd")


static func sfx(node: Node, path: String, db := -6.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer2D.new()
	p.stream = load(path)
	p.volume_db = db
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.max_distance = 700.0
	node.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


static func light(color: Color, scale_: float, energy: float) -> PointLight2D:
	return U.light(color, scale_, energy)


static func player(node: Node) -> Node2D:
	return node.get_tree().get_first_node_in_group("jugador") as Node2D
