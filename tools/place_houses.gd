extends Node
## Busca en level_01 los sitios posibles para las casas atacadas (suelo plano
## y despejado, lejos de checkpoints, ascensores, el túnel, objetos y
## enemigos) y crea/actualiza el nodo "Casas" con esos puntos.
##   godot --headless --path . res://tools/place_houses.tscn

const LEVEL := "res://scenes/levels/level_01.tscn"
const X_END := 14016.0
const AT := [0.07, 0.17, 0.27, 0.42, 0.52, 0.64, 0.74, 0.84]
const HALF := 60.0  # medio ancho de suelo plano necesario

var space: PhysicsDirectSpaceState2D
var avoid: Array = []  # [x, distancia]


func _ready() -> void:
	var live: Node2D = load(LEVEL).instantiate()
	var old_live := live.get_node_or_null("Casas")
	if old_live:
		old_live.free()
	add_child(live)
	await get_tree().physics_frame
	await get_tree().physics_frame
	space = live.get_world_2d().direct_space_state
	var sai_x: float = live.get_node("sai").global_position.x
	avoid.append([sai_x, 260.0])
	for n in ["Checkpoint1", "Checkpoint2", "Fragment"]:
		avoid.append([(live.get_node(n) as Node2D).global_position.x, 160.0])
	for a in live.get_node("Ascensores").get_children():
		avoid.append([a.global_position.x, 120.0])
	for p in live.get_node("Pociones").get_children():
		avoid.append([p.global_position.x, 70.0])
	for o in live.get_node("Objetos").get_children():
		if o is Node2D:
			avoid.append([o.global_position.x, 70.0])
	for e in get_tree().get_nodes_in_group("enemigos"):
		avoid.append([e.global_position.x, 70.0])
	var t := live.get_node("TunelSecreto")
	var tx0: float = t.col_x(t.entrance_col)
	var tx1: float = t.col_x(t.wall_col)
	avoid.append([(tx0 + tx1) / 2.0, (tx1 - tx0) / 2.0 + 120.0])

	var spots: Array[Vector2] = []
	for f in AT:
		var p := _spot(lerpf(sai_x, X_END, f))
		if p != Vector2.INF:
			spots.append(p)
			avoid.append([p.x, 260.0])
	print("casas posibles: ", spots)
	live.free()

	var root: Node2D = load(LEVEL).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var prev := root.get_node_or_null("Casas")
	if prev:
		prev.free()
	var holder := Node2D.new()
	holder.name = "Casas"
	holder.set_script(load("res://scripts/village_houses.gd"))
	holder.set("spots", spots)
	root.add_child(holder)
	holder.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	print("guardado: ", ResourceSaver.save(ps, LEVEL))
	root.free()
	get_tree().quit()


func _spot(x: float) -> Vector2:
	for i in range(0, 110):
		for sgn in [1, -1]:
			var cx: float = x + sgn * i * 8.0
			if avoid.any(func(a): return absf(a[0] - cx) < a[1]):
				continue
			var y := _top(cx)
			if is_nan(y):
				continue
			var ok := true
			var dx := -HALF
			while dx <= HALF and ok:
				if absf(_top(cx + dx) - y) > 0.5:
					ok = false
				dx += 8.0
			# Sitio libre encima para la casa (4 celdas).
			for ddx in [-24.0, 0.0, 24.0]:
				var q := PhysicsRayQueryParameters2D.create(Vector2(cx + ddx, y - 2), Vector2(cx + ddx, y - 64))
				q.collision_mask = 1
				if not space.intersect_ray(q).is_empty():
					ok = false
			if ok:
				return Vector2(cx, y)
	push_warning("sin sitio cerca de %s" % x)
	return Vector2.INF


func _top(x: float) -> float:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, -1600), Vector2(x, 600))
	q.collision_mask = 1
	var r := space.intersect_ray(q)
	return r.position.y if r else NAN
